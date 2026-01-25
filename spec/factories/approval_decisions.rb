FactoryBot.define do
  factory :approval_decision do
    allocation_request { nil }
    user { nil }
    decision { 1 }
    decided_at { "2026-01-25 00:10:32" }
  end
end
