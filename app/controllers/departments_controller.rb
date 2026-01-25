class DepartmentsController < ApplicationController
  def index
    @departments = Department.includes(:teams, :users).order(:name)
  end

  def show
    @department = Department.includes(teams: [ :leader, :users ]).find(params[:id])
    @teams = @department.teams.includes(:leader, :users)
  end
end
