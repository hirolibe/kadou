class AdminController < ApplicationController
  before_action :require_admin

  def index
    @tab = params[:tab] || "projects"

    case @tab
    when "projects"
      @pagy, @projects = pagy(Project.includes(:pm).order(created_at: :desc))
    when "users"
      @pagy, @users = pagy(User.includes(:team).order(:name))
      @teams = Team.all
      @departments = Department.all
    when "teams"
      @teams = Team.includes(:department, :leader).order(:name)
      @departments = Department.all
      @users = User.all
    end
  end

  private

  def require_admin
    unless current_user.is_admin
      redirect_to root_path, alert: "管理者権限が必要です"
    end
  end
end
