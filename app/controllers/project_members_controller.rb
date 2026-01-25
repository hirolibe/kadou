class ProjectMembersController < ApplicationController
  before_action :set_project, only: [ :create ]
  before_action :set_project_member, only: [ :destroy ]

  def create
    authorize! :manage, ProjectMember.new(project: @project)

    @project_member = @project.project_members.build(project_member_params)

    if @project_member.save
      respond_to do |format|
        format.html { redirect_to @project, notice: "メンバーを追加しました" }
        format.turbo_stream
      end
    else
      respond_to do |format|
        format.html { redirect_to @project, alert: @project_member.errors.full_messages.join(", ") }
        format.turbo_stream { render :error }
      end
    end
  end

  def destroy
    authorize! :manage, @project_member

    project = @project_member.project
    @project_member.destroy

    respond_to do |format|
      format.html { redirect_to project, notice: "メンバーを削除しました" }
      format.turbo_stream
    end
  end

  private

  def set_project
    @project = Project.find(params[:project_id])
  end

  def set_project_member
    @project_member = ProjectMember.find(params[:id])
  end

  def project_member_params
    params.require(:project_member).permit(:user_id, :allocated_hours)
  end
end
