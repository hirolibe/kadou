# frozen_string_literal: true

# This file loads environment-specific seed data.
#
# Usage:
#   bin/rails db:seed                           # Loads development seeds
#   RAILS_ENV=production bin/rails db:seed      # Loads production seeds
#   RAILS_ENV=test bin/rails db:seed            # Loads development seeds (for test)
#
# For production, you need to set these environment variables:
#   - ADMIN_EMAIL: Admin user email address
#   - ADMIN_PASSWORD: Admin user password (min 6 characters)
#   - ADMIN_NAME: (optional) Admin user display name

seed_file = case Rails.env
            when "production"
              Rails.root.join("db/seeds/production.rb")
            else
              # development, test, staging all use development seeds
              Rails.root.join("db/seeds/development.rb")
            end

if File.exist?(seed_file)
  puts "Loading seed file: #{seed_file}"
  load(seed_file)
else
  puts "Seed file not found: #{seed_file}"
end
