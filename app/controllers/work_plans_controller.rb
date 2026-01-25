class WorkPlansController < ApplicationController
  def index
    @months = (0..5).map { |i| Date.today.beginning_of_month + i.months }
    @projects = current_user.projects

    @work_plans = current_user.work_plans
                              .includes(:project)
                              .where(year_month: @months.map { |m| m.strftime("%Y-%m") })
                              .index_by { |wp| [ wp.project_id, wp.year_month ] }
  end

  def upsert
    @user = User.find(params[:user_id])
    authorize_team_management!(@user)

    planned_hours = params[:planned_hours].to_i

    if planned_hours > 0
      @work_plan = WorkPlan.find_or_initialize_by(
        user_id: @user.id,
        project_id: params[:project_id],
        year_month: params[:year_month]
      )
      @work_plan.planned_hours = planned_hours

      begin
        @work_plan.save!
        respond_to do |format|
          format.turbo_stream { render turbo_stream: turbo_stream_updates(planned_hours) }
          format.html { redirect_back fallback_location: team_path(@user.team), notice: "計画を更新しました" }
        end
      rescue ActiveRecord::RecordNotUnique
        @work_plan = WorkPlan.find_by!(
          user_id: @user.id,
          project_id: params[:project_id],
          year_month: params[:year_month]
        )
        @work_plan.update!(planned_hours: planned_hours)
        respond_to do |format|
          format.turbo_stream { render turbo_stream: turbo_stream_updates(planned_hours) }
          format.html { redirect_back fallback_location: team_path(@user.team), notice: "計画を更新しました" }
        end
      rescue ActiveRecord::RecordInvalid
        respond_to do |format|
          format.turbo_stream { render turbo_stream: turbo_stream.replace(dom_id_for_cell, partial: "work_plans/cell", locals: { hours: @work_plan.planned_hours_was || 0, user: @user, project_id: params[:project_id], year_month: params[:year_month], editable: true, error: true, autofocus: true }) }
          format.html { redirect_back fallback_location: team_path(@user.team), alert: @work_plan.errors.full_messages.join(", ") }
        end
      end
    else
      @work_plan = WorkPlan.find_by(
        user_id: @user.id,
        project_id: params[:project_id],
        year_month: params[:year_month]
      )
      @work_plan&.destroy
      respond_to do |format|
        format.turbo_stream { render turbo_stream: turbo_stream_updates(0) }
        format.html { redirect_back fallback_location: team_path(@user.team), notice: "計画を削除しました" }
      end
    end
  end

  def create
    @work_plan = current_user.work_plans.build(work_plan_params)

    if @work_plan.save
      respond_to do |format|
        format.html { redirect_to work_plans_path, notice: "計画を登録しました" }
        format.turbo_stream
      end
    else
      respond_to do |format|
        format.html { redirect_to work_plans_path, alert: @work_plan.errors.full_messages.join(", ") }
        format.turbo_stream { render :error }
      end
    end
  end

  def update
    @work_plan = current_user.work_plans.find(params[:id])

    if @work_plan.update(work_plan_params)
      respond_to do |format|
        format.html { redirect_to work_plans_path, notice: "計画を更新しました" }
        format.turbo_stream
      end
    else
      respond_to do |format|
        format.html { redirect_to work_plans_path, alert: @work_plan.errors.full_messages.join(", ") }
        format.turbo_stream { render :error }
      end
    end
  end

  private

  def work_plan_params
    params.require(:work_plan).permit(:project_id, :year_month, :planned_hours)
  end

  def authorize_team_management!(user)
    unless current_user.is_admin || (current_user.team_leader? && current_user.team_id == user.team_id)
      raise CanCan::AccessDenied
    end
  end

  def dom_id_for_cell
    "work_plan_cell_#{params[:user_id]}_#{params[:project_id]}_#{params[:year_month].gsub('-', '_')}"
  end

  def turbo_stream_updates(hours)
    total_hours = @user.work_plans.where(year_month: params[:year_month]).sum(:planned_hours)
    available = 160 - total_hours

    [
      turbo_stream.replace(dom_id_for_cell, partial: "work_plans/cell", locals: { hours: hours, user: @user, project_id: params[:project_id], year_month: params[:year_month], editable: true, autofocus: true }),
      turbo_stream.replace("member_summary_#{@user.id}_#{params[:year_month].gsub('-', '_')}", partial: "work_plans/member_summary", locals: { user: @user, year_month: params[:year_month], total_hours: total_hours, available: available })
    ]
  end
end
