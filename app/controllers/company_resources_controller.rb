class CompanyResourcesController < ApplicationController
  def index
    @departments = Department.includes(teams: [ :leader, :users ]).order(:name)
    @months = (0..5).map { |i| Date.today.beginning_of_month + i.months }

    @resource_matrix = @departments.flat_map do |department|
      department.teams.map do |team|
        {
          department: department,
          team: team,
          resources: @months.map do |month|
            year_month = month.strftime("%Y-%m")
            {
              available: team.total_available_hours(year_month),
              utilization: team.utilization_rate(year_month)
            }
          end
        }
      end
    end

    # 全社サマリー
    @company_summary = @months.map do |month|
      year_month = month.strftime("%Y-%m")
      total_capacity = User.count * 160
      total_planned = WorkPlan.where(year_month: year_month).sum(:planned_hours)

      {
        month: month,
        total_capacity: total_capacity,
        total_planned: total_planned,
        total_available: total_capacity - total_planned,
        utilization_rate: total_capacity.zero? ? 0 : (total_planned.to_f / total_capacity * 100).round(1)
      }
    end
  end
end
