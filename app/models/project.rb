class Project < ApplicationRecord
  belongs_to :pm, class_name: "User"

  has_many :project_members, dependent: :destroy
  has_many :members, through: :project_members, source: :user

  has_many :user_past_projects, dependent: :destroy
  has_many :past_members, through: :user_past_projects, source: :user

  has_many :work_plans, dependent: :destroy
  has_many :work_records, dependent: :destroy
  has_many :allocation_requests, dependent: :destroy

  validates :name, presence: true
  validates :start_date, :end_date, :total_hours, presence: true
  validates :total_hours, numericality: { greater_than: 0 }
  validate :end_date_after_start_date

  scope :active, -> { where("end_date >= ?", Date.current) }
  scope :completed, -> { where("end_date < ?", Date.current) }

  # 消化済み工数
  def consumed_hours
    work_records.sum(:actual_hours)
  end

  # 消化率
  def consumption_rate
    return 0 if total_hours.zero?
    (consumed_hours.to_f / total_hours * 100).round(1)
  end

  # 残り工数
  def remaining_hours
    total_hours - consumed_hours
  end

  # プロジェクト期間（月数）
  def duration_months
    return 0 unless start_date && end_date
    ((end_date.year * 12 + end_date.month) - (start_date.year * 12 + start_date.month)) + 1
  end

  # アクティブかどうか
  def active?
    end_date >= Date.current
  end

  # ステータス
  def status
    if Date.current < start_date
      :upcoming
    elsif Date.current > end_date
      :completed
    else
      :active
    end
  end

  private

  def end_date_after_start_date
    return unless start_date && end_date
    errors.add(:end_date, "は開始日より後にしてください") if end_date < start_date
  end
end
