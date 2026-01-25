class WorkPlan < ApplicationRecord
  belongs_to :user
  belongs_to :project

  validates :year_month, presence: true, format: { with: /\A\d{4}-\d{2}\z/, message: "は YYYY-MM 形式で入力してください" }
  validates :planned_hours, presence: true, numericality: { greater_than_or_equal_to: 0 }
  validates :user_id, uniqueness: { scope: [ :project_id, :year_month ] }

  scope :for_month, ->(year_month) { where(year_month: year_month) }
  scope :for_user, ->(user) { where(user: user) }

  # 年月を Date オブジェクトとして取得
  def month_date
    Date.strptime(year_month, "%Y-%m")
  end

  # 表示用の年月
  def display_month
    month_date.strftime("%Y年%m月")
  end
end
