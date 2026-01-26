class UsersController < ApplicationController
  before_action :set_user, only: [ :show, :edit, :update, :destroy, :profile ]

  def index
    @users = User.includes(:department, :team).order(:name)

    if params[:department_id].present?
      @users = @users.where(department_id: params[:department_id])
    end

    if params[:team_id].present?
      @users = @users.where(team_id: params[:team_id])
    end

    if params[:query].present?
      @users = @users.where("name ILIKE ?", "%#{params[:query]}%")
    end

    @pagy, @users = pagy(@users)

    @departments = Department.all
    @teams = Team.all
  end

  def show
    load_project_workloads
    if can_view_work_plan?
      load_work_plan_data
      load_work_history_data
    end
  end

  def profile
    @user = current_user
    load_project_workloads
    render :show
  end

  def new
    authorize! :create, User
    @user = User.new
    @teams = Team.includes(:department).order("departments.name, teams.name")
    @departments = Department.order(:name)
  end

  def create
    authorize! :create, User
    @user = User.new(new_user_params)

    if @user.save
      redirect_to admin_path(tab: "users"), notice: "エンジニアを追加しました"
    else
      @teams = Team.includes(:department).order("departments.name, teams.name")
      @departments = Department.order(:name)
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    authorize! :update, @user
  end

  def update
    authorize! :update, @user

    if @user.update(user_params)
      redirect_path = params[:from] == "admin" ? admin_path(tab: "users") : @user
      redirect_to redirect_path, notice: "エンジニア情報を更新しました"
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    authorize! :destroy, @user

    if @user == current_user
      redirect_to admin_path(tab: "users"), alert: "自分自身は削除できません"
      return
    end

    name = @user.name || @user.email
    @user.destroy
    redirect_to admin_path(tab: "users"), notice: "#{name}を削除しました"
  end

  private

  def set_user
    @user = User.find(params[:id])
  end

  def user_params
    if current_user.is_admin && current_user != @user
      params.require(:user).permit(:name, :department_id, :team_id, :is_admin, :is_team_leader, :is_pm)
    else
      params.require(:user).permit(:name)
    end
  end

  def new_user_params
    params.require(:user).permit(:name, :email, :password, :password_confirmation, :department_id, :team_id, :is_admin, :is_team_leader, :is_pm)
  end

  def load_project_workloads
    current_year_month = Date.today.strftime("%Y-%m")
    current_month_start = Date.today.beginning_of_month
    current_month_end = Date.today.end_of_month

    @project_workloads = @user.projects.includes(:work_records).map do |project|
      planned = @user.work_plans.find_by(project: project, year_month: current_year_month)&.planned_hours || 0
      actual = @user.work_records.where(project: project, date: current_month_start..current_month_end).sum(:actual_hours)
      rate = planned > 0 ? (actual.to_f / planned * 100).round(1) : 0
      {
        project: project,
        planned: planned,
        actual: actual,
        rate: rate
      }
    end
  end

  def can_view_work_plan?
    # 本人、管理者、または自分のチームメンバー（TL）なら表示可能
    current_user == @user ||
      current_user.is_admin ||
      (current_user.team_leader? && current_user.team_id == @user.team_id)
  end

  def load_work_plan_data
    @months = (0..5).map { |i| Date.today.beginning_of_month + i.months }
    @year_months = @months.map { |m| m.strftime("%Y-%m") }

    @can_manage_work_plan = current_user == @user ||
      current_user.is_admin ||
      (current_user.team_leader? && current_user.team_id == @user.team_id)

    # アサイン可能なプロジェクト
    @available_projects = Project.active.order(:name) if @can_manage_work_plan

    # プロジェクト別の稼働計画データ
    project_ids = @user.work_plans.where(year_month: @year_months).pluck(:project_id).uniq
    @work_plan_projects = Project.where(id: project_ids).order(:name).map do |project|
      monthly_plans = @year_months.map do |ym|
        @user.work_plans.find_by(project_id: project.id, year_month: ym)&.planned_hours || 0
      end
      { project: project, monthly_plans: monthly_plans }
    end

    # 月別合計
    @monthly_totals = @year_months.map do |ym|
      @user.work_plans.where(year_month: ym).sum(:planned_hours)
    end
  end

  def load_work_history_data
    # 先月以前の6ヶ月
    @history_months = (6.downto(1)).map { |i| Date.today.beginning_of_month - i.months }

    # 過去6ヶ月間にwork_recordsがあるプロジェクトを取得
    start_date = @history_months.first.beginning_of_month
    end_date = @history_months.last.end_of_month

    project_ids = @user.work_records.where(date: start_date..end_date).pluck(:project_id).uniq
    @work_history_projects = Project.where(id: project_ids).order(:name).map do |project|
      monthly_actuals = @history_months.map do |month|
        @user.work_records
             .where(project: project, date: month.beginning_of_month..month.end_of_month)
             .sum(:actual_hours)
      end
      { project: project, monthly_actuals: monthly_actuals }
    end

    # 月別合計
    @history_monthly_totals = @history_months.map do |month|
      @user.work_records
           .where(date: month.beginning_of_month..month.end_of_month)
           .sum(:actual_hours)
    end
  end
end
