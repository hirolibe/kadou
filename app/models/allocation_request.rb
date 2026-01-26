class AllocationRequest < ApplicationRecord
  belongs_to :requester, class_name: "User"
  belongs_to :project
  belongs_to :target_team, class_name: "Team", optional: true
  belongs_to :target_user, class_name: "User", optional: true
  belongs_to :assigned_user, class_name: "User", optional: true

  has_many :recommendations, class_name: "AllocationRecommendation", dependent: :destroy
  has_many :chat_messages, dependent: :destroy
  has_many :approval_decisions, dependent: :destroy

  enum :request_type, { open: 0, team: 1, member: 2 }
  enum :status, { pending: 0, approved: 1, rejected: 2 }

  validates :required_hours, presence: true, numericality: { greater_than: 0 }
  validate :target_required_for_type

  after_create :notify_slack

  scope :pending, -> { where(status: :pending) }
  scope :approved, -> { where(status: :approved) }
  scope :rejected, -> { where(status: :rejected) }
  scope :open_requests, -> { where(request_type: :open) }

  # 承認対象のチームリーダーを取得
  def approver
    case request_type
    when "member"
      target_user&.team&.leader
    when "team"
      target_team&.leader
    else
      nil
    end
  end

  # 対象者名
  def target_name
    case request_type
    when "member"
      target_user&.name
    when "team"
      target_team&.name
    when "open"
      "オープン募集"
    end
  end

  # ステータスの日本語表示
  def status_label
    case status
    when "pending" then "承認待ち"
    when "approved" then "アサイン済"
    when "rejected" then "対応不可"
    end
  end

  # タイプの日本語表示
  def type_label
    case request_type
    when "open" then "オープン"
    when "team" then "チーム指定"
    when "member" then "メンバー指定"
    end
  end

  # 稼働月の表示用
  def display_target_month
    return nil if target_month.blank?
    Date.strptime(target_month, "%Y-%m").strftime("%Y年%m月")
  end

  # 承認判断を記録
  def record_decision!(user, decision)
    approval_decisions.create!(
      user: user,
      decision: decision,
      decided_at: Time.current
    )
  end

  # ステータス再計算
  def recalculate_status!
    # 1人でも承認していれば承認
    if approval_decisions.approved.exists?
      approved!
      return
    end

    # 全ての関連TLが却下していれば却下
    if all_approvers_rejected?
      rejected!
      return
    end

    # それ以外は承認待ちのまま
    pending!
  end

  # 該当TLが判断済みかチェック
  def decided_by?(user)
    approval_decisions.exists?(user: user)
  end

  # 関連するTL一覧
  def relevant_approvers
    case request_type
    when "member"
      [ target_user&.team&.leader ].compact
    when "team"
      [ target_team&.leader ].compact
    when "open"
      Team.where.not(leader_id: nil).includes(:leader).map(&:leader).uniq
    else
      []
    end
  end

  private

  # 全ての関連TLが却下したか
  def all_approvers_rejected?
    approvers = relevant_approvers
    return false if approvers.empty?

    rejected_user_ids = approval_decisions.rejected.pluck(:user_id)
    approvers.all? { |approver| rejected_user_ids.include?(approver.id) }
  end

  def target_required_for_type
    case request_type
    when "team"
      errors.add(:target_team, "を選択してください") if target_team.nil?
    when "member"
      errors.add(:target_user, "を選択してください") if target_user.nil?
    end
  end

  def notify_slack
    case request_type
    when "open"
      SlackNotifier.open_recruitment(self)
    when "team", "member"
      SlackNotifier.allocation_request(self)
    end
  end
end
