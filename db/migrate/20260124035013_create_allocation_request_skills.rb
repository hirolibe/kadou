class CreateAllocationRequestSkills < ActiveRecord::Migration[8.1]
  def change
    create_table :allocation_request_skills do |t|
      t.references :allocation_request, null: false, foreign_key: true
      t.references :skill, null: false, foreign_key: true

      t.timestamps
    end
  end
end
