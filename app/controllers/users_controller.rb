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
    @months = (0..5).map { |i| Date.today.beginning_of_month + i.months }

    @workload_data = @months.map do |month|
      year_month = month.strftime("%Y-%m")
      {
        month: month,
        planned: @user.work_plans.where(year_month: year_month).sum(:planned_hours),
        actual: @user.actual_hours_for_month(month.year, month.month),
        available: @user.available_hours(year_month)
      }
    end

    @current_projects = @user.projects.active
    @past_projects = @user.past_projects.completed.limit(5)
  end

  def profile
    @user = current_user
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
end
