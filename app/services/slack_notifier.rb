class SlackNotifier
  class << self
    def allocation_request(request)
      return unless enabled?
      return unless (approver = request.approver)

      message = <<~MSG
        :bell: *新しい割当申請があります*
        *申請者:* #{request.requester.name}
        *プロジェクト:* #{request.project.name}
        *タイプ:* #{request.type_label}
        *対象:* #{request.target_name}
        *必要工数:* #{request.required_hours}時間
      MSG

      send_dm(approver, message)
    end

    def open_recruitment(request)
      return unless enabled?

      message = <<~MSG
        :mega: *新しいオープン募集があります*
        *募集者:* #{request.requester.name}
        *プロジェクト:* #{request.project.name}
        *必要工数:* #{request.required_hours}時間
      MSG

      # 全チームリーダーに通知
      User.team_leader.find_each do |leader|
        send_dm(leader, message)
      end
    end

    def request_approved(request)
      return unless enabled?

      message = <<~MSG
        :white_check_mark: *割当申請が承認されました*
        *プロジェクト:* #{request.project.name}
        *対象:* #{request.target_name}
        *工数:* #{request.required_hours}時間
      MSG

      send_dm(request.requester, message)
    end

    def request_rejected(request)
      return unless enabled?

      message = <<~MSG
        :x: *割当申請が対応不可になりました*
        *プロジェクト:* #{request.project.name}
        *対象:* #{request.target_name}
        詳細はチャットをご確認ください
      MSG

      send_dm(request.requester, message)
    end

    def chat_message(message)
      return unless enabled?

      request = message.allocation_request
      participants = [ request.requester ]
      participants << request.target_user if request.target_user
      participants << request.target_team&.leader if request.target_team
      participants = participants.compact.uniq - [ message.sender ]

      notification = <<~MSG
        :speech_balloon: *チャットに新しいメッセージがあります*
        *From:* #{message.sender.name}
        *プロジェクト:* #{request.project.name}
        > #{message.message.truncate(100)}
      MSG

      participants.each do |user|
        send_dm(user, notification)
      end
    end

    def resource_overflow(user, year_month, planned, actual)
      return unless enabled?

      message = <<~MSG
        :warning: *リソース超過アラート*
        *対象:* #{user.name}さん
        *期間:* #{year_month}
        *計画:* #{planned}時間
        *実績:* #{actual}時間 (:arrow_up: #{actual - planned}時間超過)
      MSG

      send_dm(user, message)
      send_dm(user.team&.leader, message) if user.team&.leader
    end

    private

    def enabled?
      ENV["SLACK_BOT_TOKEN"].present?
    end

    def client
      @client ||= Slack::Web::Client.new(token: ENV["SLACK_BOT_TOKEN"])
    end

    def send_dm(user, message)
      return unless user&.email

      begin
        # メールアドレスでSlackユーザーを検索
        slack_user = client.users_lookupByEmail(email: user.email)
        channel = client.conversations_open(users: slack_user.user.id)
        client.chat_postMessage(channel: channel.channel.id, text: message, mrkdwn: true)

        Rails.logger.info "Slack notification sent to #{user.email}"
      rescue Slack::Web::Api::Errors::SlackError => e
        Rails.logger.error "Slack notification failed for #{user.email}: #{e.message}"
      rescue StandardError => e
        Rails.logger.error "Unexpected error sending Slack notification: #{e.message}"
      end
    end
  end
end
