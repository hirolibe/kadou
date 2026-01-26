# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_01_26_133900) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "allocation_recommendations", force: :cascade do |t|
    t.bigint "allocation_request_id", null: false
    t.datetime "created_at", null: false
    t.bigint "recommended_user_id", null: false
    t.bigint "recommender_id", null: false
    t.integer "status", default: 0, null: false
    t.datetime "updated_at", null: false
    t.index ["allocation_request_id"], name: "index_allocation_recommendations_on_allocation_request_id"
    t.index ["recommended_user_id"], name: "index_allocation_recommendations_on_recommended_user_id"
    t.index ["recommender_id"], name: "index_allocation_recommendations_on_recommender_id"
  end

  create_table "allocation_requests", force: :cascade do |t|
    t.bigint "assigned_user_id"
    t.datetime "created_at", null: false
    t.date "end_date"
    t.text "notes"
    t.bigint "project_id", null: false
    t.integer "request_type", default: 0, null: false
    t.bigint "requester_id", null: false
    t.integer "required_hours", null: false
    t.date "start_date"
    t.integer "status", default: 0, null: false
    t.string "target_month"
    t.bigint "target_team_id"
    t.bigint "target_user_id"
    t.datetime "updated_at", null: false
    t.index ["assigned_user_id"], name: "index_allocation_requests_on_assigned_user_id"
    t.index ["project_id"], name: "index_allocation_requests_on_project_id"
    t.index ["requester_id"], name: "index_allocation_requests_on_requester_id"
    t.index ["target_team_id"], name: "index_allocation_requests_on_target_team_id"
    t.index ["target_user_id"], name: "index_allocation_requests_on_target_user_id"
  end

  create_table "approval_decisions", force: :cascade do |t|
    t.bigint "allocation_request_id", null: false
    t.datetime "created_at", null: false
    t.datetime "decided_at", null: false
    t.integer "decision", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["allocation_request_id", "user_id"], name: "index_approval_decisions_on_allocation_request_id_and_user_id", unique: true
    t.index ["allocation_request_id"], name: "index_approval_decisions_on_allocation_request_id"
    t.index ["user_id"], name: "index_approval_decisions_on_user_id"
  end

  create_table "chat_messages", force: :cascade do |t|
    t.bigint "allocation_request_id", null: false
    t.datetime "created_at", null: false
    t.text "message", null: false
    t.bigint "sender_id", null: false
    t.datetime "updated_at", null: false
    t.index ["allocation_request_id"], name: "index_chat_messages_on_allocation_request_id"
    t.index ["sender_id"], name: "index_chat_messages_on_sender_id"
  end

  create_table "departments", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.datetime "updated_at", null: false
  end

  create_table "project_members", force: :cascade do |t|
    t.integer "allocated_hours", default: 0, null: false
    t.datetime "created_at", null: false
    t.bigint "project_id", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["project_id", "user_id"], name: "index_project_members_on_project_id_and_user_id", unique: true
    t.index ["project_id"], name: "index_project_members_on_project_id"
    t.index ["user_id"], name: "index_project_members_on_user_id"
  end

  create_table "projects", force: :cascade do |t|
    t.string "client_name"
    t.datetime "created_at", null: false
    t.date "end_date", null: false
    t.string "name", null: false
    t.bigint "pm_id", null: false
    t.date "start_date", null: false
    t.integer "total_hours", null: false
    t.datetime "updated_at", null: false
    t.index ["pm_id"], name: "index_projects_on_pm_id"
  end

  create_table "teams", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "department_id", null: false
    t.bigint "leader_id"
    t.string "name", null: false
    t.datetime "updated_at", null: false
    t.index ["department_id"], name: "index_teams_on_department_id"
    t.index ["leader_id"], name: "index_teams_on_leader_id"
  end

  create_table "user_past_projects", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "project_id", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["project_id"], name: "index_user_past_projects_on_project_id"
    t.index ["user_id", "project_id"], name: "index_user_past_projects_on_user_id_and_project_id", unique: true
    t.index ["user_id"], name: "index_user_past_projects_on_user_id"
  end

  create_table "users", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "department_id"
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.boolean "is_admin", default: false, null: false
    t.boolean "is_pm", default: false, null: false
    t.boolean "is_team_leader", default: false, null: false
    t.string "name", default: ""
    t.datetime "remember_created_at"
    t.datetime "reset_password_sent_at"
    t.string "reset_password_token"
    t.bigint "team_id"
    t.datetime "updated_at", null: false
    t.index ["department_id"], name: "index_users_on_department_id"
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
    t.index ["team_id"], name: "index_users_on_team_id"
  end

  create_table "work_plans", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.integer "planned_hours", default: 0, null: false
    t.bigint "project_id", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.string "year_month", null: false
    t.index ["project_id"], name: "index_work_plans_on_project_id"
    t.index ["user_id", "project_id", "year_month"], name: "index_work_plans_on_user_id_and_project_id_and_year_month", unique: true
    t.index ["user_id"], name: "index_work_plans_on_user_id"
  end

  create_table "work_records", force: :cascade do |t|
    t.decimal "actual_hours", precision: 4, scale: 1, null: false
    t.datetime "created_at", null: false
    t.date "date", null: false
    t.text "note"
    t.bigint "project_id", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["project_id"], name: "index_work_records_on_project_id"
    t.index ["user_id", "project_id", "date"], name: "index_work_records_on_user_id_and_project_id_and_date", unique: true
    t.index ["user_id"], name: "index_work_records_on_user_id"
  end

  add_foreign_key "allocation_recommendations", "allocation_requests"
  add_foreign_key "allocation_recommendations", "users", column: "recommended_user_id"
  add_foreign_key "allocation_recommendations", "users", column: "recommender_id"
  add_foreign_key "allocation_requests", "projects"
  add_foreign_key "allocation_requests", "teams", column: "target_team_id"
  add_foreign_key "allocation_requests", "users", column: "assigned_user_id"
  add_foreign_key "allocation_requests", "users", column: "requester_id"
  add_foreign_key "allocation_requests", "users", column: "target_user_id"
  add_foreign_key "approval_decisions", "allocation_requests"
  add_foreign_key "approval_decisions", "users"
  add_foreign_key "chat_messages", "allocation_requests"
  add_foreign_key "chat_messages", "users", column: "sender_id"
  add_foreign_key "project_members", "projects"
  add_foreign_key "project_members", "users"
  add_foreign_key "projects", "users", column: "pm_id"
  add_foreign_key "teams", "departments"
  add_foreign_key "teams", "users", column: "leader_id"
  add_foreign_key "user_past_projects", "projects"
  add_foreign_key "user_past_projects", "users"
  add_foreign_key "users", "departments"
  add_foreign_key "users", "teams"
  add_foreign_key "work_plans", "projects"
  add_foreign_key "work_plans", "users"
  add_foreign_key "work_records", "projects"
  add_foreign_key "work_records", "users"
end
