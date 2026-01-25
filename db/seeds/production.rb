# frozen_string_literal: true

# Production seed data
# This file contains master data and initial admin user for production environment.
#
# Usage:
#   RAILS_ENV=production bin/rails db:seed
#
# Required environment variables:
#   - ADMIN_EMAIL: Admin user email address
#   - ADMIN_PASSWORD: Admin user password (min 6 characters)
#
# Optional environment variables:
#   - ADMIN_NAME: Admin user display name (default: "システム管理者")

puts "Seeding production database..."

# =============================================================================
# Validation
# =============================================================================
admin_email = ENV.fetch("ADMIN_EMAIL") do
  raise "ADMIN_EMAIL environment variable is required for production seed"
end

admin_password = ENV.fetch("ADMIN_PASSWORD") do
  raise "ADMIN_PASSWORD environment variable is required for production seed"
end

if admin_password.length < 6
  raise "ADMIN_PASSWORD must be at least 6 characters"
end

admin_name = ENV.fetch("ADMIN_NAME", "システム管理者")

# =============================================================================
# Departments (Master Data)
# =============================================================================
puts "Creating departments..."
departments_data = [
  "開発第一部",
  "開発第二部",
  "開発第三部"
]

departments = departments_data.map do |name|
  Department.find_or_create_by!(name: name)
end
puts "  Created #{departments.count} departments"

# =============================================================================
# Teams (Master Data)
# =============================================================================
puts "Creating teams..."
teams_data = {
  "開発第一部" => [ "Webチーム", "モバイルチーム", "インフラチーム", "品質管理チーム" ],
  "開発第二部" => [ "フロントエンドチーム", "バックエンドチーム", "データチーム", "SREチーム" ],
  "開発第三部" => [ "新規事業チーム", "保守運用チーム", "R&Dチーム", "セキュリティチーム" ]
}

teams = []
departments.each do |dept|
  teams_data[dept.name]&.each do |team_name|
    teams << Team.find_or_create_by!(name: team_name, department: dept)
  end
end
puts "  Created #{teams.count} teams"

# =============================================================================
# Admin User
# =============================================================================
puts "Creating admin user..."
admin = User.find_or_initialize_by(email: admin_email)
admin.assign_attributes(
  name: admin_name,
  password: admin_password,
  is_admin: true,
  is_team_leader: true,
  is_pm: true,
  department: departments.first,
  team: teams.first
)

if admin.new_record?
  admin.save!
  puts "  Created admin user: #{admin_email}"
else
  admin.save!
  puts "  Updated admin user: #{admin_email}"
end

# Set admin as team leader if not already set
if teams.first.leader.nil?
  teams.first.update!(leader: admin)
  puts "  Set admin as team leader for #{teams.first.name}"
end

# =============================================================================
# Engineers (30 users)
# =============================================================================
puts "Creating engineers..."

engineer_names = %w[
  佐藤 鈴木 高橋 田中 伊藤 渡辺 山本 中村 小林 加藤
  吉田 山田 佐々木 山口 松本 井上 木村 林 斎藤 清水
  山崎 森 池田 橋本 阿部 石川 前田 藤田 小川 岡田
]

engineers = []
engineer_names.each_with_index do |name, idx|
  team = teams[idx % teams.size]
  engineer = User.find_or_create_by!(email: "engineer#{idx + 1}@example.com") do |u|
    u.name = "#{name} エンジニア"
    u.password = "password123"
    u.department = team.department
    u.team = team
  end
  engineers << engineer
end
puts "  Created #{engineers.count} engineers"

# =============================================================================
# Projects (10 projects)
# =============================================================================
puts "Creating projects..."

project_data = [
  { name: "ECサイトリニューアル", client: "株式会社ABC商事", months: 6, hours: 1200 },
  { name: "社内業務システム開発", client: "株式会社DEFソリューション", months: 4, hours: 800 },
  { name: "モバイルアプリ開発", client: "株式会社GHIテック", months: 8, hours: 1600 },
  { name: "データ基盤構築", client: "株式会社JKLデータ", months: 3, hours: 600 },
  { name: "API開発プロジェクト", client: "株式会社MNOシステム", months: 5, hours: 1000 },
  { name: "クラウド移行プロジェクト", client: "株式会社PQRクラウド", months: 4, hours: 800 },
  { name: "セキュリティ強化", client: "株式会社STUセキュア", months: 2, hours: 400 },
  { name: "AI機能開発", client: "株式会社VWX AI", months: 6, hours: 1000 },
  { name: "レガシーシステム刷新", client: "株式会社YZレガシー", months: 12, hours: 2400 },
  { name: "決済システム連携", client: "ペイメント株式会社", months: 3, hours: 500 }
]

projects = []
project_data.each_with_index do |data, idx|
  start_date = Date.today - (idx * 10).days
  project = Project.find_or_create_by!(name: data[:name]) do |p|
    p.client_name = data[:client]
    p.start_date = start_date
    p.end_date = start_date + data[:months].months
    p.total_hours = data[:hours]
    p.pm = admin
  end
  projects << project
end
puts "  Created #{projects.count} projects"

# =============================================================================
# Project Members (assign engineers to projects)
# =============================================================================
puts "Creating project members..."

engineers.each_with_index do |engineer, idx|
  # Each engineer joins 2-3 projects
  assigned_projects = projects.rotate(idx).first(rand(2..3))
  assigned_projects.each do |project|
    ProjectMember.find_or_create_by!(project: project, user: engineer) do |pm|
      pm.allocated_hours = rand(40..160)
    end
  end
end
puts "  Created #{ProjectMember.count} project members"

# =============================================================================
# Work Records (5 records per engineer)
# =============================================================================
puts "Creating work records..."

engineers.each do |engineer|
  member_projects = engineer.projects.to_a
  next if member_projects.empty?

  5.times do |i|
    date = Date.today - (i * 7 + rand(1..5)).days
    next if date.saturday? || date.sunday?

    project = member_projects.sample
    WorkRecord.find_or_create_by!(user: engineer, project: project, date: date) do |wr|
      wr.actual_hours = [ 1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0 ].sample
      wr.note = [ "機能実装", "バグ修正", "レビュー対応", "調査・検討", "テスト作成" ].sample
    end
  end
end
puts "  Created #{WorkRecord.count} work records"

# =============================================================================
# Allocation Requests (5 requests)
# =============================================================================
puts "Creating allocation requests..."

request_data = [
  { type: :open, hours: 80, status: :pending, notes: "フロントエンド開発者を募集しています" },
  { type: :team, hours: 120, status: :pending, notes: "バックエンド強化のためチームから人員を希望" },
  { type: :member, hours: 160, status: :pending, notes: "特定のスキルを持つメンバーを指名したい" },
  { type: :open, hours: 40, status: :approved, notes: "短期サポート要員の募集（承認済）" },
  { type: :team, hours: 100, status: :rejected, notes: "リソース不足により却下" }
]

request_data.each_with_index do |data, idx|
  request = AllocationRequest.find_or_create_by!(
    requester: admin,
    project: projects[idx],
    request_type: data[:type],
    required_hours: data[:hours]
  ) do |r|
    r.status = data[:status]
    r.notes = data[:notes]
    r.start_date = Date.today + rand(7..30).days
    r.end_date = Date.today + rand(60..120).days

    case data[:type]
    when :team
      r.target_team = teams.sample
    when :member
      r.target_user = engineers.sample
    end
  end
end
puts "  Created #{AllocationRequest.count} allocation requests"

# =============================================================================
# Summary
# =============================================================================
puts ""
puts "=" * 60
puts "Production seeding completed!"
puts "=" * 60
puts ""
puts "Created records summary:"
puts "  - Departments:          #{Department.count}"
puts "  - Teams:                #{Team.count}"
puts "  - Users:                #{User.count}"
puts "  - Projects:             #{Project.count}"
puts "  - Project Members:      #{ProjectMember.count}"
puts "  - Work Records:         #{WorkRecord.count}"
puts "  - Allocation Requests:  #{AllocationRequest.count}"
puts ""
puts "Login accounts:"
puts "  Admin: #{admin_email}"
puts "  Engineers: engineer1@example.com ~ engineer30@example.com (password: password123)"
puts ""
