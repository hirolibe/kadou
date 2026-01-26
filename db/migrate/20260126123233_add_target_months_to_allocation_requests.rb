class AddTargetMonthsToAllocationRequests < ActiveRecord::Migration[8.1]
  def change
    add_column :allocation_requests, :target_month, :string
  end
end
