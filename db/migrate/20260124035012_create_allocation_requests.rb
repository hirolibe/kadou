class CreateAllocationRequests < ActiveRecord::Migration[8.1]
  def change
    create_table :allocation_requests do |t|
      t.references :requester, null: false, foreign_key: { to_table: :users }
      t.references :project, null: false, foreign_key: true
      t.integer :request_type, null: false, default: 0
      # request_type: 0=open, 1=team, 2=member
      t.references :target_team, foreign_key: { to_table: :teams }
      t.references :target_user, foreign_key: { to_table: :users }
      t.integer :required_hours, null: false
      t.integer :status, null: false, default: 0
      # status: 0=pending, 1=approved, 2=rejected

      t.timestamps
    end
  end
end
