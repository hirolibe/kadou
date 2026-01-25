class ChatMessage < ApplicationRecord
  belongs_to :allocation_request
  belongs_to :sender, class_name: "User"

  validates :message, presence: true

  after_create :notify_participants

  scope :recent, -> { order(created_at: :desc) }
  scope :chronological, -> { order(created_at: :asc) }

  private

  def notify_participants
    SlackNotifier.chat_message(self)
  end
end
