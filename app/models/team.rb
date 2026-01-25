class Team < ApplicationRecord
  belongs_to :department
  belongs_to :leader, class_name: "User", optional: true

  has_many :users, dependent: :nullify
  has_many :targeted_allocation_requests, class_name: "AllocationRequest", foreign_key: :target_team_id, dependent: :nullify

  validates :name, presence: true

  # チームの空き時間合計
  def total_available_hours(year_month)
    users.sum { |user| user.available_hours(year_month) }
  end

  # チームメンバー数
  def members_count
    users.count
  end

  # チームの稼働率（指定月）
  def utilization_rate(year_month)
    return 0 if users.empty?

    total_planned = users.sum { |user| user.work_plans.where(year_month: year_month).sum(:planned_hours) }
    total_capacity = users.count * 160

    return 0 if total_capacity.zero?
    (total_planned.to_f / total_capacity * 100).round(1)
  end
end
