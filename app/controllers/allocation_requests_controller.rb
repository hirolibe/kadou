class AllocationRequestsController < ApplicationController
  before_action :set_allocation_request, only: [ :show, :edit, :update, :destroy, :assign, :approve, :reject ]
  before_action :authorize_access, only: [ :index ]

  def index
    @view_mode = params[:view] || "requests"

    if @view_mode == "approvals"
      # TL向け: 承認待ちの申請
      @pending_requests = pending_requests_for_approval
                            .includes(:requester, :project, :target_user, :target_team)
      @processed_requests = processed_requests_for_approval
                            .includes(:requester, :project, :target_user, :target_team)
    else
      # PM向け: 自分の申請
      @my_requests = current_user.allocation_requests
                                 .includes(:project, :target_user, :target_team)
                                 .order(created_at: :desc)
    end
  end

  def show
    authorize! :read, @allocation_request

    @chat_messages = @allocation_request.chat_messages.includes(:sender).chronological
    @new_message = ChatMessage.new
    @recommendations = @allocation_request.recommendations.includes(:recommended_user, :recommender)
  end

  def new
    authorize! :create, AllocationRequest
    @allocation_request = AllocationRequest.new
    @projects = available_projects
    @teams = Team.includes(:department).order("departments.name, teams.name")
    @users = User.includes(:team).order(:name)
  end

  def create
    authorize! :create, AllocationRequest

    @allocation_request = current_user.allocation_requests.build(allocation_request_params)

    if @allocation_request.save
      redirect_to allocation_requests_path, notice: "アサイン申請を作成しました"
    else
      @projects = available_projects
      @teams = Team.includes(:department).order("departments.name, teams.name")
      @users = User.includes(:team).order(:name)
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    authorize! :update, @allocation_request
    @projects = available_projects
    @teams = Team.includes(:department).order("departments.name, teams.name")
    @users = User.includes(:team).order(:name)
  end

  def update
    authorize! :update, @allocation_request

    if @allocation_request.update(allocation_request_params)
      redirect_to @allocation_request, notice: "アサイン申請を更新しました"
    else
      @projects = available_projects
      @teams = Team.includes(:department).order("departments.name, teams.name")
      @users = User.includes(:team).order(:name)
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    authorize! :destroy, @allocation_request
    @allocation_request.destroy
    redirect_to allocation_requests_path, notice: "アサイン申請を削除しました"
  end

  def assign
    authorize! :assign, @allocation_request

    unless @allocation_request.pending?
      redirect_to @allocation_request, alert: "この申請は既に処理済みです"
      return
    end

    @team = current_user.team
    return redirect_to @allocation_request, alert: "チームが設定されていません" unless @team

    @target_month = @allocation_request.target_month || Date.today.strftime("%Y-%m")
    @members = @team.users.where.not(id: current_user.id).includes(:work_plans).order(:name)

    # メンバーごとの稼働データを準備
    @member_data = @members.map do |member|
      plans = member.work_plans.where(year_month: @target_month)
      total_planned = plans.sum(:planned_hours)
      available = 160 - total_planned

      # 既存の同プロジェクト計画
      existing_plan = plans.find { |p| p.project_id == @allocation_request.project_id }

      {
        member: member,
        total_planned: total_planned,
        available: available,
        existing_hours: existing_plan&.planned_hours || 0,
        plans: plans.includes(:project)
      }
    end
  end

  def approve
    authorize! :approve, @allocation_request

    if @allocation_request.decided_by?(current_user)
      redirect_to allocation_requests_path(view: "approvals"), alert: "既に判断済みです"
      return
    end

    assigned_user_id = params[:assigned_user_id]
    if assigned_user_id.blank?
      redirect_to @allocation_request, alert: "アサインするメンバーを選択してください"
      return
    end

    assigned_user = User.find(assigned_user_id)

    # アサインしたユーザーを記録
    @allocation_request.update!(assigned_user: assigned_user)

    # 稼働計画を作成
    if @allocation_request.target_month.present?
      work_plan = WorkPlan.find_or_initialize_by(
        user_id: assigned_user.id,
        project_id: @allocation_request.project_id,
        year_month: @allocation_request.target_month
      )
      work_plan.planned_hours = (work_plan.planned_hours || 0) + @allocation_request.required_hours
      work_plan.save!
    end

    @allocation_request.record_decision!(current_user, :approved)

    if @allocation_request.approved?
      SlackNotifier.request_approved(@allocation_request)
    end

    redirect_to user_path(assigned_user), notice: "#{assigned_user.name}さんをアサインしました"
  end

  def reject
    authorize! :reject, @allocation_request

    if @allocation_request.decided_by?(current_user)
      redirect_to allocation_requests_path(view: "approvals"), alert: "既に判断済みです"
      return
    end

    @allocation_request.record_decision!(current_user, :rejected)

    if @allocation_request.rejected?
      SlackNotifier.request_rejected(@allocation_request)
    end

    redirect_to allocation_requests_path(view: "approvals"), notice: "対応不可にしました"
  end

  private

  def set_allocation_request
    @allocation_request = AllocationRequest.find(params[:id])
  end

  def allocation_request_params
    params.require(:allocation_request).permit(
      :project_id, :request_type, :target_team_id, :target_user_id,
      :required_hours, :notes, :target_month
    )
  end

  def authorize_access
    unless current_user.admin? || current_user.pm? || current_user.team_leader?
      redirect_to root_path, alert: "この機能にアクセスする権限がありません"
    end
  end

  def available_projects
    if current_user.pm?
      current_user.managed_projects
    else
      Project.active
    end
  end

  def pending_requests_for_user
    requests = AllocationRequest.pending

    if current_user.team_leader? && !current_user.pm?
      requests = requests.where(
        "target_team_id = ? OR target_user_id IN (?)",
        current_user.team_id,
        current_user.team&.users&.pluck(:id) || []
      )
    end

    requests
  end

  def pending_requests_for_approval
    return AllocationRequest.none unless current_user.team_leader?

    team_member_ids = current_user.team&.users&.pluck(:id) || []

    # 自分が判断済みの申請IDを取得
    decided_request_ids = current_user.approval_decisions.pluck(:allocation_request_id)

    AllocationRequest.pending.where(
      "target_team_id = ? OR target_user_id IN (?) OR request_type = ?",
      current_user.team_id,
      team_member_ids,
      AllocationRequest.request_types[:open]
    ).where.not(id: decided_request_ids)
  end

  def processed_requests_for_approval
    return AllocationRequest.none unless current_user.team_leader?

    # 自分が判断済みの申請を表示
    decided_request_ids = current_user.approval_decisions.pluck(:allocation_request_id)

    AllocationRequest.where(id: decided_request_ids)
                     .includes(:requester, :project, :target_user, :target_team, :approval_decisions)
                     .order(updated_at: :desc)
  end
end
