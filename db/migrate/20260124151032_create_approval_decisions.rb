class CreateApprovalDecisions < ActiveRecord::Migration[8.1]
  def change
    create_table :approval_decisions do |t|
      t.references :allocation_request, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.integer :decision, null: false
      t.datetime :decided_at, null: false

      t.timestamps
    end

    add_index :approval_decisions, [ :allocation_request_id, :user_id ], unique: true
  end
end
