class WorkRecord < ApplicationRecord
  belongs_to :user
  belongs_to :project

  validates :date, presence: true
  validates :actual_hours, presence: true,
            numericality: { greater_than_or_equal_to: 0, less_than_or_equal_to: 24 }
  validates :user_id, uniqueness: { scope: [ :project_id, :date ] }

  # 0.5時間単位にバリデーション
  validate :hours_in_half_hour_increments

  after_save :check_resource_overflow

  scope :for_date, ->(date) { where(date: date) }
  scope :for_month, ->(year, month) {
    start_date = Date.new(year, month, 1)
    end_date = start_date.end_of_month
    where(date: start_date..end_date)
  }
  scope :for_user, ->(user) { where(user: user) }

  # 年月を取得
  def year_month
    date.strftime("%Y-%m")
  end

  private

  def hours_in_half_hour_increments
    return unless actual_hours
    unless (actual_hours * 2) % 1 == 0
      errors.add(:actual_hours, "は0.5時間単位で入力してください")
    end
  end

  def check_resource_overflow
    return unless saved_change_to_actual_hours?

    year_month = date.strftime("%Y-%m")
    planned = user.work_plans.where(year_month: year_month).sum(:planned_hours)
    actual = user.actual_hours_for_month(date.year, date.month)

    if actual > planned
      SlackNotifier.resource_overflow(user, year_month, planned, actual)
    end
  end
end
