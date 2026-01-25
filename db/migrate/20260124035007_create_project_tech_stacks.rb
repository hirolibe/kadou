class CreateProjectTechStacks < ActiveRecord::Migration[8.1]
  def change
    create_table :project_tech_stacks do |t|
      t.references :project, null: false, foreign_key: true
      t.references :skill, null: false, foreign_key: true

      t.timestamps
    end
    add_index :project_tech_stacks, [ :project_id, :skill_id ], unique: true
  end
end
