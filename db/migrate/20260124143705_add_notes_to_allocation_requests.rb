class AddNotesToAllocationRequests < ActiveRecord::Migration[8.1]
  def change
    add_column :allocation_requests, :notes, :text
  end
end
