module ApplicationHelper
  include Pagy::Linkable

  # チーム管理権限チェック
  def can_manage_team?(team)
    return false unless team && current_user
    current_user.pm? || (current_user.team_leader? && team.leader_id == current_user.id)
  end

  # TLが承認可能な申請数（自分が判断済みのものは除外）
  def pending_approval_count_for_current_user
    return 0 unless current_user&.team_leader?

    team_member_ids = current_user.team&.users&.pluck(:id) || []
    decided_request_ids = current_user.approval_decisions.pluck(:allocation_request_id)

    AllocationRequest.pending.where(
      "target_team_id = ? OR target_user_id IN (?) OR request_type = ?",
      current_user.team_id,
      team_member_ids,
      AllocationRequest.request_types[:open]
    ).where.not(id: decided_request_ids).count
  end

  # Pagy info helper for v43+
  def pagy_info(pagy)
    return "" unless pagy.count > 0

    content_tag :p, class: "text-sm text-gray-700" do
      "#{pagy.count}件中 #{pagy.from}〜#{pagy.to}件を表示"
    end
  end
end
