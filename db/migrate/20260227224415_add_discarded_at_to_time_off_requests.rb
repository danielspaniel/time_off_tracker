class AddDiscardedAtToTimeOffRequests < ActiveRecord::Migration[8.1]
  def change
    add_column :time_off_requests, :discarded_at, :datetime
    add_index :time_off_requests, :discarded_at
  end
end
