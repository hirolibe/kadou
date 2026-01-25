class Department < ApplicationRecord
  has_many :teams, dependent: :destroy
  has_many :users, dependent: :nullify

  validates :name, presence: true

  # 部門の全メンバー数
  def members_count
    users.count
  end

  # 部門の全チーム数
  def teams_count
    teams.count
  end
end
