class DropSkillRelatedTables < ActiveRecord::Migration[8.1]
  def up
    drop_table :allocation_request_skills, if_exists: true
    drop_table :user_skills, if_exists: true
    drop_table :project_tech_stacks, if_exists: true
    drop_table :skills, if_exists: true
  end

  def down
    create_table :skills do |t|
      t.string :name, null: false
      t.timestamps
    end

    create_table :user_skills do |t|
      t.references :user, null: false, foreign_key: true
      t.references :skill, null: false, foreign_key: true
      t.timestamps
    end

    create_table :project_tech_stacks do |t|
      t.references :project, null: false, foreign_key: true
      t.references :skill, null: false, foreign_key: true
      t.timestamps
    end

    create_table :allocation_request_skills do |t|
      t.references :allocation_request, null: false, foreign_key: true
      t.references :skill, null: false, foreign_key: true
      t.timestamps
    end
  end
end
