class AddPeriodToAllocationRequests < ActiveRecord::Migration[8.1]
  def change
    add_column :allocation_requests, :start_date, :date
    add_column :allocation_requests, :end_date, :date
  end
end
