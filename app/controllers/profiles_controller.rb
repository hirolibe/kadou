class ProfilesController < ApplicationController
  def show
    @user = current_user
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
  end

  def edit
    @user = current_user
  end

  def update
    @user = current_user

    if @user.update(user_params)
      redirect_to profile_path, notice: "プロフィールを更新しました"
    else
      render :edit, status: :unprocessable_entity
    end
  end

  private

  def user_params
    params.require(:user).permit(:name)
  end
end
