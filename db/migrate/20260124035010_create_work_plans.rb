class CreateWorkPlans < ActiveRecord::Migration[8.1]
  def change
    create_table :work_plans do |t|
      t.references :user, null: false, foreign_key: true
      t.references :project, null: false, foreign_key: true
      t.string :year_month, null: false  # "2026-01" format
      t.integer :planned_hours, null: false, default: 0

      t.timestamps
    end
    add_index :work_plans, [ :user_id, :project_id, :year_month ], unique: true
  end
end
