class TeamsController < ApplicationController
  before_action :ensure_admin!, except: [ :index, :show ]
  before_action :set_team, only: [ :show, :edit, :update, :destroy ]

  def index
    @departments = Department.includes(teams: [ :leader, :users ]).order(:name)
  end

  def show
    @months = (0..5).map { |i| Date.today.beginning_of_month + i.months }
    @year_months = @months.map { |m| m.strftime("%Y-%m") }

    @members = @team.users.includes(work_plans: :project, work_records: :project).order(:name)

    # 権限チェック
    @is_my_team = current_user.team == @team
    @can_manage_members = @is_my_team && (current_user.team_leader? || current_user.pm?)

    # インラインアサイン用のプロジェクト一覧
    @available_projects = Project.active.order(:name) if @can_manage_members

    # メンバーごとのプロジェクト別工数データ（全チーム閲覧可能）
    if @members.any?
      @member_project_data = @members.map do |member|
        project_ids = (member.work_plans.where(year_month: @year_months).pluck(:project_id) +
                      member.work_records.where(date: @months.first..@months.last.end_of_month).pluck(:project_id)).uniq

        projects_data = Project.where(id: project_ids).order(:name).map do |project|
          monthly_plans = @year_months.map do |ym|
            member.work_plans.find { |wp| wp.project_id == project.id && wp.year_month == ym }&.planned_hours || 0
          end

          current_month_actual = member.work_records
            .select { |wr| wr.project_id == project.id && wr.date >= @months.first && wr.date <= @months.first.end_of_month }
            .sum(&:actual_hours)

          current_month_planned = monthly_plans.first
          progress_rate = current_month_planned > 0 ? (current_month_actual / current_month_planned.to_f * 100).round(1) : 0

          {
            project: project,
            monthly_plans: monthly_plans,
            current_actual: current_month_actual,
            current_planned: current_month_planned,
            progress_rate: progress_rate
          }
        end

        monthly_totals = @year_months.each_with_index.map do |ym, idx|
          projects_data.sum { |pd| pd[:monthly_plans][idx] }
        end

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
  end

  def new
    @team = Team.new
    @departments = Department.order(:name)
    @available_leaders = User.where("is_team_leader = ? OR is_pm = ? OR is_admin = ?", true, true, true).order(:name)
  end

  def create
    @team = Team.new(team_params)

    if @team.save
      # リーダーをチームに所属させる
      if @team.leader.present?
        @team.leader.update(team: @team, department: @team.department)
      end
      redirect_path = params[:from] == "admin" ? admin_path(tab: "teams") : @team
      redirect_to redirect_path, notice: "#{@team.name}を作成しました"
    else
      @departments = Department.order(:name)
      @available_leaders = User.where("is_team_leader = ? OR is_pm = ? OR is_admin = ?", true, true, true).order(:name)
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    @departments = Department.order(:name)
    @available_leaders = User.where("is_team_leader = ? OR is_pm = ? OR is_admin = ?", true, true, true).order(:name)
  end

  def update
    if @team.update(team_params)
      # リーダーをチームに所属させる
      if @team.leader.present? && @team.leader.team != @team
        @team.leader.update(team: @team, department: @team.department)
      end
      redirect_path = params[:from] == "admin" ? admin_path(tab: "teams") : @team
      redirect_to redirect_path, notice: "#{@team.name}を更新しました"
    else
      @departments = Department.order(:name)
      @available_leaders = User.where("is_team_leader = ? OR is_pm = ? OR is_admin = ?", true, true, true).order(:name)
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    name = @team.name
    # メンバーのチーム所属を解除
    @team.users.update_all(team_id: nil)
    @team.destroy
    redirect_to admin_path(tab: "teams"), notice: "#{name}を削除しました"
  end

  private

  def set_team
    @team = Team.includes(:department, :leader, :users).find(params[:id])
  end

  def team_params
    params.require(:team).permit(:name, :department_id, :leader_id)
  end

  def ensure_admin!
    unless current_user.admin?
      redirect_to teams_path, alert: "この操作は管理者のみ実行できます"
    end
  end
end
