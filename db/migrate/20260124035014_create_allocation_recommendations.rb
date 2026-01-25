class CreateAllocationRecommendations < ActiveRecord::Migration[8.1]
  def change
    create_table :allocation_recommendations do |t|
      t.references :allocation_request, null: false, foreign_key: true
      t.references :recommender, null: false, foreign_key: { to_table: :users }
      t.references :recommended_user, null: false, foreign_key: { to_table: :users }
      t.integer :status, null: false, default: 0
      # status: 0=pending, 1=selected, 2=not_selected

      t.timestamps
    end
  end
end
