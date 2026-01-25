class CreateWorkRecords < ActiveRecord::Migration[8.1]
  def change
    create_table :work_records do |t|
      t.references :user, null: false, foreign_key: true
      t.references :project, null: false, foreign_key: true
      t.date :date, null: false
      t.decimal :actual_hours, precision: 4, scale: 1, null: false  # 0.5時間単位

      t.timestamps
    end
    add_index :work_records, [ :user_id, :project_id, :date ], unique: true
  end
end
