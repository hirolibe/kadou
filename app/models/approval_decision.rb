class ApprovalDecision < ApplicationRecord
  belongs_to :allocation_request
  belongs_to :user

  enum :decision, { approved: 0, rejected: 1 }

  validates :decision, presence: true
  validates :decided_at, presence: true
  validates :user_id, uniqueness: { scope: :allocation_request_id, message: "は既に判断済みです" }

  after_create :update_request_status

  private

  def update_request_status
    allocation_request.recalculate_status!
  end
end
