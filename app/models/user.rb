class User < ApplicationRecord
  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable

  belongs_to :department, optional: true
  belongs_to :team, optional: true

  has_many :user_past_projects, dependent: :destroy
  has_many :past_projects, through: :user_past_projects, source: :project

  has_many :project_members, dependent: :destroy
  has_many :projects, through: :project_members

  has_many :managed_projects, class_name: "Project", foreign_key: :pm_id, dependent: :nullify

  has_many :work_plans, dependent: :destroy
  has_many :work_records, dependent: :destroy

  has_many :allocation_requests, foreign_key: :requester_id, dependent: :destroy
  has_many :received_requests, class_name: "AllocationRequest", foreign_key: :target_user_id, dependent: :nullify

  has_many :allocation_recommendations, foreign_key: :recommender_id, dependent: :destroy
  has_many :recommended_for, class_name: "AllocationRecommendation", foreign_key: :recommended_user_id, dependent: :destroy

  has_many :chat_messages, foreign_key: :sender_id, dependent: :destroy
  has_many :approval_decisions, dependent: :destroy

  # nameは任意（サインアップ後に設定可能）

  # ロール判定メソッド
  def team_leader?
    is_team_leader
  end

  def pm?
    is_pm
  end

  # 管理者権限チェック（admin、team_leader、pmのいずれか）
  def admin?
    is_admin || is_team_leader || is_pm
  end

  # 純粋なadmin権限
  def super_admin?
    is_admin
  end

  # ロール表示用
  def role_names
    roles = []
    roles << "管理者" if is_admin
    roles << "チームリーダー" if is_team_leader
    roles << "PM" if is_pm
    roles.empty? ? [ "メンバー" ] : roles
  end

  def role_badge_class
    return "bg-red-100 text-red-800" if is_admin
    return "bg-purple-100 text-purple-800" if is_pm
    return "bg-green-100 text-green-800" if is_team_leader
    "bg-slate-100 text-slate-600"
  end

  # 指定月の空き時間を計算
  def available_hours(year_month)
    base_hours = 160
    planned = work_plans.where(year_month: year_month).sum(:planned_hours)
    base_hours - planned
  end

  # 指定月の実績時間を計算
  def actual_hours_for_month(year, month)
    start_date = Date.new(year, month, 1)
    end_date = start_date.end_of_month
    work_records.where(date: start_date..end_date).sum(:actual_hours)
  end

  # チームリーダーかどうか
  def leads_team?
    Team.exists?(leader_id: id)
  end

  # 所属チーム名
  def team_name
    team&.name || "未所属"
  end

  # 部門名
  def department_name
    department&.name || "未所属"
  end
end
