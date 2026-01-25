class TeamMembersController < ApplicationController
  before_action :ensure_team_leader!
  before_action :set_team

  def index
    @members = @team.users.includes(work_plans: :project, work_records: :project).order(:name)
    @current_month = Date.today.beginning_of_month

    # 今月から5ヶ月後までの6ヶ月分
    @months = (0..5).map { |i| @current_month + i.months }
    @year_months = @months.map { |m| m.strftime("%Y-%m") }

    # メンバーごとのプロジェクト別工数データを構築
    @member_project_data = @members.map do |member|
      # このメンバーの全プロジェクト（計画または実績があるもの）
      project_ids = (member.work_plans.where(year_month: @year_months).pluck(:project_id) +
                    member.work_records.where(date: @current_month..@months.last.end_of_month).pluck(:project_id)).uniq

      projects_data = Project.where(id: project_ids).order(:name).map do |project|
        # 各月の計画時間
        monthly_plans = @year_months.map do |ym|
          member.work_plans.find { |wp| wp.project_id == project.id && wp.year_month == ym }&.planned_hours || 0
        end

        # 今月の実績時間
        current_month_actual = member.work_records
          .select { |wr| wr.project_id == project.id && wr.date >= @current_month && wr.date <= @current_month.end_of_month }
          .sum(&:actual_hours)

        # 今月の計画時間
        current_month_planned = monthly_plans.first

        # 進捗率（計画に対する実績）
        progress_rate = current_month_planned > 0 ? (current_month_actual / current_month_planned.to_f * 100).round(1) : 0

        {
          project: project,
          monthly_plans: monthly_plans,
          current_actual: current_month_actual,
          current_planned: current_month_planned,
          progress_rate: progress_rate
        }
      end

      # メンバーの月別合計
      monthly_totals = @year_months.each_with_index.map do |ym, idx|
        projects_data.sum { |pd| pd[:monthly_plans][idx] }
      end

      # 今月の実績合計
      current_actual_total = projects_data.sum { |pd| pd[:current_actual] }
      current_planned_total = monthly_totals.first
      total_progress_rate = current_planned_total > 0 ? (current_actual_total / current_planned_total.to_f * 100).round(1) : 0

      {
        member: member,
        projects: projects_data,
        monthly_totals: monthly_totals,
        current_actual_total: current_actual_total,
        current_planned_total: current_planned_total,
        total_progress_rate: total_progress_rate
      }
    end
  end

  def new
    @available_users = User.left_joins(:team)
                           .where(teams: { id: nil })
                           .or(User.where.not(team_id: @team.id))
                           .order(:name)
  end

  def create
    @user = User.find(params[:user_id])

    if @user.update(team: @team, department: @team.department)
      redirect_to team_members_path, notice: "#{@user.name || @user.email}をチームに追加しました"
    else
      redirect_to team_members_path, alert: "メンバーの追加に失敗しました"
    end
  end

  def destroy
    @user = @team.users.find(params[:id])

    if @user == @team.leader
      redirect_to team_members_path, alert: "チームリーダーは削除できません"
      return
    end

    if @user.update(team: nil)
      redirect_to team_members_path, notice: "#{@user.name || @user.email}をチームから削除しました"
    else
      redirect_to team_members_path, alert: "メンバーの削除に失敗しました"
    end
  end

  # プロジェクト割当管理
  def assignments
    @member = @team.users.find(params[:id])
    @all_projects = Project.active.order(:name)

    # 今月から12ヶ月分の稼働計画を取得（フォームで12ヶ月先まで選択可能）
    @months = (0..11).map { |i| (Date.today.beginning_of_month + i.months).strftime("%Y-%m") }
    @work_plans = @member.work_plans
                         .includes(:project)
                         .where(year_month: @months)
                         .order(:year_month, "projects.name")

    # プロジェクト別・月別にグループ化
    @plans_by_project = @work_plans.group_by(&:project)
  end

  # 稼働計画追加
  def assign_project
    @member = @team.users.find(params[:id])
    @project = Project.find(params[:project_id])
    year_month = params[:year_month]
    planned_hours = params[:planned_hours].to_i

    # WorkPlanを作成または更新
    @work_plan = WorkPlan.find_or_initialize_by(
      user: @member,
      project: @project,
      year_month: year_month
    )
    @work_plan.planned_hours = planned_hours

    redirect_path = params[:redirect_to].presence || assignments_team_member_path(@member)

    if @work_plan.save
      # ProjectMemberも作成（まだなければ）
      ProjectMember.find_or_create_by!(user: @member, project: @project) do |pm|
        pm.allocated_hours = 0
      end
      redirect_to redirect_path, notice: "#{@project.name}をアサインしました"
    else
      redirect_to redirect_path, alert: @work_plan.errors.full_messages.join(", ")
    end
  end

  # 稼働計画変更
  def update_assignment
    @member = @team.users.find(params[:id])
    @work_plan = @member.work_plans.find(params[:work_plan_id])

    if @work_plan.update(planned_hours: params[:planned_hours].to_i)
      redirect_to assignments_team_member_path(@member), notice: "稼働時間を更新しました"
    else
      redirect_to assignments_team_member_path(@member), alert: @work_plan.errors.full_messages.join(", ")
    end
  end

  # 稼働計画削除
  def remove_assignment
    @member = @team.users.find(params[:id])
    @work_plan = @member.work_plans.find(params[:work_plan_id])
    project_name = @work_plan.project.name
    year_month = @work_plan.year_month

    @work_plan.destroy
    redirect_to assignments_team_member_path(@member), notice: "#{project_name}の#{year_month}の割当を削除しました"
  end

  private

  def set_team
    @team = current_user.team
  end

  def ensure_team_leader!
    unless current_user.team_leader? || current_user.pm?
      redirect_to root_path, alert: "この機能はチームリーダーのみ利用できます"
    end

    if current_user.team.nil?
      redirect_to root_path, alert: "チームに所属していません"
    end
  end
end
