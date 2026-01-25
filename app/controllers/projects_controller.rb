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

    # 今月の稼働状況（メンバー別）
    current_year_month = Date.today.strftime("%Y-%m")
    current_month_start = Date.today.beginning_of_month
    current_month_end = Date.today.end_of_month

    @member_workloads = @members.map do |member|
      planned = member.work_plans.find_by(project: @project, year_month: current_year_month)&.planned_hours || 0
      actual = member.work_records.where(project: @project, date: current_month_start..current_month_end).sum(:actual_hours)
      rate = planned > 0 ? (actual.to_f / planned * 100).round(1) : 0
      {
        member: member,
        planned: planned,
        actual: actual,
        rate: rate
      }
    end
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
