class CreateTeams < ActiveRecord::Migration[8.1]
  def change
    create_table :teams do |t|
      t.string :name, null: false
      t.references :department, null: false, foreign_key: true
      t.references :leader, foreign_key: { to_table: :users }

      t.timestamps
    end
  end
end
