class AddRoleColumnsToUsers < ActiveRecord::Migration[8.1]
  def up
    # 新しいカラムを追加
    add_column :users, :is_team_leader, :boolean, default: false, null: false
    add_column :users, :is_pm, :boolean, default: false, null: false
    add_column :users, :is_admin, :boolean, default: false, null: false

    # 既存データを移行
    execute <<-SQL
      UPDATE users SET is_team_leader = true WHERE role = 1;
      UPDATE users SET is_pm = true WHERE role = 2;
    SQL

    # 古いroleカラムを削除
    remove_column :users, :role
  end

  def down
    add_column :users, :role, :integer, default: 0

    execute <<-SQL
      UPDATE users SET role = 1 WHERE is_team_leader = true;
      UPDATE users SET role = 2 WHERE is_pm = true;
    SQL

    remove_column :users, :is_team_leader
    remove_column :users, :is_pm
    remove_column :users, :is_admin
  end
end
