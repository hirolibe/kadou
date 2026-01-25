class DashboardController < ApplicationController
  def index
    @user = current_user
    current_year_month = Date.today.strftime("%Y-%m")
    current_month_start = Date.today.beginning_of_month
    current_month_end = Date.today.end_of_month

    # アサインされているプロジェクトごとの今月の稼働状況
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

    # フィルター用プロジェクト一覧
    @available_projects = @user.projects

    # 実績履歴（ページネーション）
    records_scope = @user.work_records.includes(:project).order(date: :desc, created_at: :desc)
    if params[:filter_year_month].present?
      year, month = params[:filter_year_month].split("-").map(&:to_i)
      records_scope = records_scope.where(date: Date.new(year, month, 1)..Date.new(year, month, -1))
    end
    if params[:filter_project_id].present?
      records_scope = records_scope.where(project_id: params[:filter_project_id])
    end
    @pagy, @history_records = pagy(records_scope, items: 10)
  end
end
