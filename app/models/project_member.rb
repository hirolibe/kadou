class ProjectMember < ApplicationRecord
  belongs_to :project
  belongs_to :user

  validates :project_id, uniqueness: { scope: :user_id }
  validates :allocated_hours, numericality: { greater_than_or_equal_to: 0 }
end
