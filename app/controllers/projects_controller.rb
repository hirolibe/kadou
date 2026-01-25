class ProjectsController < ApplicationController
  before_action :set_project, only: [ :show, :edit, :update, :destroy ]
  load_and_authorize_resource except: [ :index, :show ]

  def index
    @projects = Project.includes(:pm, :members).order(start_date: :desc)

    if params[:status].present?
      case params[:status]
      when "active"
        @projects = @projects.active
      when "completed"
        @projects = @projects.completed
      end
    end

    if params[:pm_id].present?
      @projects = @projects.where(pm_id: params[:pm_id])
    end

    if params[:query].present?
      @projects = @projects.where("name ILIKE ? OR client_name ILIKE ?", "%#{params[:query]}%", "%#{params[:query]}%")
    end

    @pagy, @projects = pagy(@projects)
  end

  def show
    @members = @project.members.includes(:team)
    @work_records = @project.work_records.includes(:user).order(date: :desc).limit(20)

    # 月別の実績サマリー
    @monthly_summary = @project.work_records
      .group("DATE_TRUNC('month', date)")
      .sum(:actual_hours)
      .transform_keys { |k| k.strftime("%Y年%m月") }
  end

  def new
    @project = Project.new
    @users = User.where("is_team_leader = ? OR is_pm = ? OR is_admin = ?", true, true, true).order(:name)
  end

  def create
    @project = Project.new(project_params)
    @project.pm = current_user if @project.pm_id.nil? && current_user.pm?

    if @project.save
      redirect_path = params[:from] == "admin" ? admin_path(tab: "projects") : @project
      redirect_to redirect_path, notice: "プロジェクトを作成しました"
    else
      @users = User.where("is_team_leader = ? OR is_pm = ? OR is_admin = ?", true, true, true).order(:name)
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    @users = User.where("is_team_leader = ? OR is_pm = ? OR is_admin = ?", true, true, true).order(:name)
  end

  def update
    if @project.update(project_params)
      redirect_path = params[:from] == "admin" ? admin_path(tab: "projects") : @project
      redirect_to redirect_path, notice: "プロジェクトを更新しました"
    else
      @users = User.where("is_team_leader = ? OR is_pm = ? OR is_admin = ?", true, true, true).order(:name)
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @project.destroy
    redirect_to admin_path(tab: "projects"), notice: "プロジェクトを削除しました"
  end

  private

  def set_project
    @project = Project.find(params[:id])
  end

  def project_params
    params.require(:project).permit(:name, :client_name, :start_date, :end_date, :total_hours, :pm_id)
  end
end
