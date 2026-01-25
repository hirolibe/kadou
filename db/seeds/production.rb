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
# Summary
# =============================================================================
puts ""
puts "=" * 60
puts "Production seeding completed!"
puts "=" * 60
puts ""
puts "Created records summary:"
puts "  - Departments: #{Department.count}"
puts "  - Teams:       #{Team.count}"
puts "  - Admin user:  #{admin_email}"
puts ""
puts "You can now login with the admin credentials."
puts ""
