class AllocationRecommendation < ApplicationRecord
  belongs_to :allocation_request
  belongs_to :recommender, class_name: "User"
  belongs_to :recommended_user, class_name: "User"

  enum :status, { pending: 0, selected: 1, not_selected: 2 }

  validates :recommended_user_id, uniqueness: { scope: :allocation_request_id }

  # ステータスの日本語表示
  def status_label
    case status
    when "pending" then "検討中"
    when "selected" then "選定"
    when "not_selected" then "未選定"
    end
  end
end
