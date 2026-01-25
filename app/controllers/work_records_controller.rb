class WorkRecordsController < ApplicationController
  def index
    @selected_date = params[:date].present? ? Date.parse(params[:date]) : Date.today
    @projects = current_user.projects

    # 選択日の実績
    @work_records = current_user.work_records
                                .includes(:project)
                                .where(date: @selected_date)
                                .order(created_at: :desc)

    # 今月のサマリー
    month_start = Date.today.beginning_of_month
    month_end = Date.today.end_of_month
    monthly_records = current_user.work_records
                                  .includes(:project)
                                  .where(date: month_start..month_end)

    @monthly_total = monthly_records.sum(:actual_hours)
    @working_days = monthly_records.select(:date).distinct.count
    @project_count = monthly_records.select(:project_id).distinct.count

    # プロジェクト別サマリー
    @project_summary = monthly_records
                        .group(:project_id)
                        .sum(:actual_hours)
                        .map do |project_id, hours|
                          project = Project.find(project_id)
                          percentage = @monthly_total > 0 ? (hours / @monthly_total * 100).round : 0
                          { project: project, hours: hours, percentage: percentage }
                        end
                        .sort_by { |s| -s[:hours] }
  end

  def create
    @work_record = current_user.work_records.build(work_record_params)

    if @work_record.save
      redirect_back fallback_location: dashboard_path, notice: "実績を登録しました"
    else
      redirect_back fallback_location: dashboard_path, alert: @work_record.errors.full_messages.join(", ")
    end
  end

  def update
    @work_record = current_user.work_records.find(params[:id])

    if @work_record.update(work_record_params)
      redirect_back fallback_location: dashboard_path, notice: "実績を更新しました"
    else
      redirect_back fallback_location: dashboard_path, alert: @work_record.errors.full_messages.join(", ")
    end
  end

  def destroy
    @work_record = current_user.work_records.find(params[:id])
    @work_record.destroy

    redirect_back fallback_location: dashboard_path, notice: "実績を削除しました"
  end

  def history
    work_records = current_user.work_records
                               .includes(:project)
                               .order(date: :desc)

    # フィルター
    if params[:year_month].present?
      year, month = params[:year_month].split("-").map(&:to_i)
      start_date = Date.new(year, month, 1)
      end_date = start_date.end_of_month
      work_records = work_records.where(date: start_date..end_date)
    end

    if params[:project_id].present?
      work_records = work_records.where(project_id: params[:project_id])
    end

    @pagy, @work_records = pagy(work_records)
    @projects = current_user.projects
  end

  private

  def work_record_params
    params.require(:work_record).permit(:project_id, :date, :actual_hours, :note)
  end
end
