class Ability
  include CanCan::Ability

  def initialize(user)
    return unless user.present?

    # 全ユーザー共通 - 閲覧権限
    can :read, User
    can :read, Team
    can :read, Department
    can :read, Project

    # 自分自身の編集
    can [ :read, :update, :profile ], User, id: user.id

    # 自分の実績・予定管理
    can :manage, WorkRecord, user_id: user.id
    can :manage, WorkPlan, user_id: user.id

    # アサイン申請の閲覧（関係者のみ）
    can :read, AllocationRequest do |request|
      request.requester_id == user.id ||
      request.target_user_id == user.id ||
      (request.target_team_id && request.target_team_id == user.team_id) ||
      (request.open? && user.team_leader?)
    end

    # アサイン申請の編集・削除（自分が作成した承認待ちの申請のみ）
    can [ :update, :destroy ], AllocationRequest do |request|
      request.requester_id == user.id && request.pending?
    end

    # チャットメッセージの閲覧（関係する申請のみ）
    can :read, ChatMessage do |message|
      can? :read, message.allocation_request
    end

    # チームリーダー権限
    if user.team_leader?
      can :read, :company_resources

      # 割当申請の作成
      can :create, AllocationRequest

      # 申請の承認・却下（オープン募集はTLなら誰でも承認可能）
      can [ :assign, :approve, :reject ], AllocationRequest do |request|
        case request.request_type
        when "open"
          true
        when "member"
          request.target_user&.team_id == user.team_id
        when "team"
          request.target_team_id == user.team_id
        else
          false
        end
      end

      # チャットメッセージの作成（関係する申請のみ）
      can :create, ChatMessage do |message|
        can? :read, message.allocation_request
      end

      # 推薦の作成（自チームメンバーを推薦）
      can :create, AllocationRecommendation do |recommendation|
        recommendation.recommended_user&.team_id == user.team_id
      end
    end

    # 管理者権限（is_admin のみ）
    if user.is_admin
      can :manage, User
      can :manage, Team
      can :manage, Department
      can :manage, Project
    end

    # PM権限
    if user.pm?
      can :read, :company_resources

      # プロジェクト編集（自分がPMのプロジェクトのみ、作成・削除不可）
      can :update, Project, pm_id: user.id

      # プロジェクトメンバー管理（自分がPMのプロジェクト）
      can :manage, ProjectMember, project: { pm_id: user.id }

      # 割当申請の作成
      can :create, AllocationRequest

      # 全割当申請の閲覧
      can :read, AllocationRequest

      # チャットメッセージの作成（自分が関係する申請のみ）
      can :create, ChatMessage do |message|
        message.allocation_request.requester_id == user.id
      end
    end
  end
end
