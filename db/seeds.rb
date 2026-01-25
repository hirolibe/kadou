# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).

puts "Seeding database..."

# =============================================================================
# Departments
# =============================================================================
puts "Creating departments..."
departments = [ "開発第一部", "開発第二部", "開発第三部" ].map do |name|
  Department.find_or_create_by!(name: name)
end
puts "  Created #{departments.count} departments"

# =============================================================================
# Teams (4 teams per department)
# =============================================================================
puts "Creating teams..."
team_names = {
  "開発第一部" => [ "Webチーム", "モバイルチーム", "インフラチーム", "品質管理チーム" ],
  "開発第二部" => [ "フロントエンドチーム", "バックエンドチーム", "データチーム", "SREチーム" ],
  "開発第三部" => [ "新規事業チーム", "保守運用チーム", "R&Dチーム", "セキュリティチーム" ]
}

teams = []
departments.each do |dept|
  team_names[dept.name].each do |team_name|
    teams << Team.find_or_create_by!(name: team_name, department: dept)
  end
end
puts "  Created #{teams.count} teams"

# =============================================================================
# Users
# =============================================================================
puts "Creating users..."

# Admin user (Team Leader + Admin)
admin = User.find_or_create_by!(email: "admin@example.com") do |u|
  u.name = "管理者 太郎"
  u.password = "password123"
  u.is_admin = true
  u.is_team_leader = true
  u.department = departments.first
  u.team = teams.first
end

# PM user
pm_user = User.find_or_create_by!(email: "pm@example.com") do |u|
  u.name = "PM 花子"
  u.password = "password123"
  u.is_pm = true
  u.department = departments.first
  u.team = teams.first
end

# Create team leaders for each team
teams.each_with_index do |team, idx|
  next if team.leader.present?

  leader = User.find_or_create_by!(email: "leader#{idx + 1}@example.com") do |u|
    u.name = "リーダー #{idx + 1}"
    u.password = "password123"
    u.is_team_leader = true
    u.department = team.department
    u.team = team
  end
  team.update!(leader: leader)
end

# Create members (3-6 per team)
member_count = 0
teams.each_with_index do |team, team_idx|
  rand(3..6).times do |i|
    member_count += 1
    User.find_or_create_by!(email: "member#{member_count}@example.com") do |u|
      u.name = "メンバー #{member_count}"
      u.password = "password123"
      u.department = team.department
      u.team = team
    end
  end
end

puts "  Created #{User.count} users"

# =============================================================================
# Projects
# =============================================================================
puts "Creating projects..."
project_data = [
  { name: "ECサイトリニューアル", client: "株式会社ABC", months: 6, hours: 1200, status: :in_progress },
  { name: "社内業務システム開発", client: "株式会社DEF", months: 4, hours: 800, status: :in_progress },
  { name: "モバイルアプリ開発", client: "株式会社GHI", months: 8, hours: 1600, status: :in_progress },
  { name: "データ基盤構築", client: "株式会社JKL", months: 3, hours: 600, status: :completed },
  { name: "API開発プロジェクト", client: "株式会社MNO", months: 5, hours: 1000, status: :in_progress },
  { name: "クラウド移行", client: "株式会社PQR", months: 4, hours: 800, status: :planning },
  { name: "セキュリティ強化", client: "株式会社STU", months: 2, hours: 400, status: :completed },
  { name: "AI機能開発", client: "株式会社VWX", months: 6, hours: 1000, status: :planning },
  { name: "レガシーシステム刷新", client: "株式会社YZ", months: 12, hours: 2400, status: :in_progress },
  { name: "決済システム連携", client: "ペイメント株式会社", months: 3, hours: 500, status: :in_progress }
]

pms = User.where("is_pm = ? OR is_team_leader = ?", true, true)
projects = []

project_data.each_with_index do |data, idx|
  start_date = Date.today - rand(0..90).days
  project = Project.find_or_create_by!(name: data[:name]) do |p|
    p.client_name = data[:client]
    p.start_date = start_date
    p.end_date = start_date + data[:months].months
    p.total_hours = data[:hours]
    p.pm = pms.sample
    p.status = data[:status] if p.respond_to?(:status=)
  end

  projects << project
end

puts "  Created #{projects.count} projects"

# =============================================================================
# Project Members
# =============================================================================
puts "Creating project members..."
members = User.where(is_team_leader: false, is_pm: false, is_admin: false)

projects.each do |project|
  # Add 3-8 members to each project
  rand(3..8).times do
    member = members.sample
    next if project.members.include?(member)

    ProjectMember.find_or_create_by!(project: project, user: member) do |pm|
      pm.allocated_hours = rand(40..200)
    end
  end
end

puts "  Created #{ProjectMember.count} project members"

# =============================================================================
# User Past Projects (過去のプロジェクト経験)
# =============================================================================
puts "Creating user past projects..."
completed_projects = projects.select { |p| p.respond_to?(:status) && p.status == "completed" rescue true }.first(3)

# 各メンバーに1-3個の過去プロジェクト経験を追加
members.each do |member|
  past_project_count = rand(1..3)
  available_projects = projects - member.projects.to_a

  available_projects.sample(past_project_count).each do |project|
    UserPastProject.find_or_create_by!(user: member, project: project)
  end
end

puts "  Created #{UserPastProject.count} user past projects"

# =============================================================================
# Work Plans
# =============================================================================
puts "Creating work plans..."
months = (0..5).map { |i| (Date.today.beginning_of_month + i.months).strftime("%Y-%m") }

ProjectMember.find_each do |pm|
  months.each do |year_month|
    WorkPlan.find_or_create_by!(user: pm.user, project: pm.project, year_month: year_month) do |wp|
      wp.planned_hours = rand(0..80)
    end
  end
end

puts "  Created #{WorkPlan.count} work plans"

# =============================================================================
# Work Records
# =============================================================================
puts "Creating work records..."
45.times do |i|
  date = Date.today - i.days
  next if date.saturday? || date.sunday?

  ProjectMember.find_each do |pm|
    # 70% chance of having a record
    next unless rand < 0.7

    WorkRecord.find_or_create_by!(user: pm.user, project: pm.project, date: date) do |wr|
      wr.actual_hours = [ 1.0, 1.5, 2.0, 2.5, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0 ].sample
    end
  end
end

puts "  Created #{WorkRecord.count} work records"

# =============================================================================
# Allocation Requests (様々なステータス)
# =============================================================================
puts "Creating allocation requests..."

# Pending requests (未処理)
3.times do |i|
  AllocationRequest.find_or_create_by!(
    requester: pms.sample,
    project: projects.sample,
    request_type: [ :open, :team, :member ].sample,
    required_hours: [ 40, 80, 120, 160 ].sample,
    status: :pending
  ) do |request|
    case request.request_type
    when "team"
      request.target_team = teams.sample
    when "member"
      request.target_user = members.sample
    end
  end
end

# Approved requests (承認済み)
2.times do |i|
  AllocationRequest.create!(
    requester: pms.sample,
    project: projects.sample,
    request_type: [ :open, :team ].sample,
    required_hours: [ 80, 120 ].sample,
    status: :approved
  ) do |request|
    request.target_team = teams.sample if request.request_type == "team"
  end
end

# Rejected requests (却下)
1.times do |i|
  AllocationRequest.create!(
    requester: pms.sample,
    project: projects.sample,
    request_type: :member,
    required_hours: 160,
    status: :rejected,
    target_user: members.sample
  )
end

puts "  Created #{AllocationRequest.count} allocation requests"

# =============================================================================
# Allocation Recommendations (割当推薦)
# =============================================================================
puts "Creating allocation recommendations..."

pending_requests = AllocationRequest.where(status: :pending)
team_leaders = User.where(is_team_leader: true)

pending_requests.each do |request|
  # 各申請に2-4人の推薦を追加
  rand(2..4).times do
    recommended = members.sample
    next if request.recommendations.exists?(recommended_user: recommended)

    recommender = team_leaders.sample

    AllocationRecommendation.find_or_create_by!(
      allocation_request: request,
      recommended_user: recommended
    ) do |rec|
      rec.recommender = recommender
      rec.status = [ :pending, :pending, :selected ].sample
    end
  end
end

puts "  Created #{AllocationRecommendation.count} allocation recommendations"

# =============================================================================
# Chat Messages (チャットメッセージ)
# =============================================================================
puts "Creating chat messages..."

# SlackNotifierを一時的に無効化
ChatMessage.skip_callback(:create, :after, :notify_participants)

AllocationRequest.find_each do |request|
  # 各申請に3-8件のメッセージを追加
  participants = [ request.requester ]
  participants << request.target_user if request.target_user.present?
  participants += team_leaders.sample(2)
  participants = participants.compact.uniq

  message_count = rand(3..8)
  base_time = request.created_at || 1.week.ago

  message_templates = [
    "この申請について確認させてください。",
    "対象メンバーを探しています。",
    "いつ頃からの参画を想定していますか？",
    "週何時間程度の稼働を見込んでいますか？",
    "承知しました。チーム内で検討します。",
    "候補者を推薦しました。ご確認ください。",
    "推薦いただいた方で問題ありません。",
    "スケジュール調整が必要かもしれません。",
    "了解しました。進めてください。",
    "追加の情報があれば教えてください。",
    "プロジェクトの詳細を共有いただけますか？",
    "技術要件について質問があります。"
  ]

  message_count.times do |i|
    ChatMessage.find_or_create_by!(
      allocation_request: request,
      sender: participants.sample,
      message: message_templates.sample,
      created_at: base_time + (i + 1).hours
    )
  end
end

# コールバックを再有効化
ChatMessage.set_callback(:create, :after, :notify_participants)

puts "  Created #{ChatMessage.count} chat messages"

# =============================================================================
# Summary
# =============================================================================
puts ""
puts "=" * 60
puts "Seeding completed!"
puts "=" * 60
puts ""
puts "Created records summary:"
puts "  - Departments:               #{Department.count}"
puts "  - Teams:                     #{Team.count}"
puts "  - Users:                     #{User.count}"
puts "  - Projects:                  #{Project.count}"
puts "  - Project Members:           #{ProjectMember.count}"
puts "  - User Past Projects:        #{UserPastProject.count}"
puts "  - Work Plans:                #{WorkPlan.count}"
puts "  - Work Records:              #{WorkRecord.count}"
puts "  - Allocation Requests:       #{AllocationRequest.count}"
puts "  - Allocation Recommendations:#{AllocationRecommendation.count}"
puts "  - Chat Messages:             #{ChatMessage.count}"
puts ""
puts "Test accounts:"
puts "  Admin/Leader: admin@example.com / password123"
puts "  PM:           pm@example.com / password123"
puts "  Member:       member1@example.com / password123"
puts ""
