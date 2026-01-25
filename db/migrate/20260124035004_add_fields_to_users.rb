class AddFieldsToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :name, :string, null: false, default: ''
    add_reference :users, :department, foreign_key: true
    add_reference :users, :team, foreign_key: true
    add_column :users, :role, :integer, default: 0, null: false
    # role: 0=member, 1=team_leader, 2=pm
  end
end
