class AddNoteToWorkRecords < ActiveRecord::Migration[8.1]
  def change
    add_column :work_records, :note, :text
  end
end
