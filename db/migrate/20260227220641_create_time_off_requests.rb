class CreateTimeOffRequests < ActiveRecord::Migration[8.1]
  def change
    create_table :time_off_requests do |t|
      t.date :start_date, null: false
      t.date :end_date, null: false
      t.text :reason
      t.integer :status, default: 0, null: false
      t.integer :leave_type, null: false
      t.references :user, null: false, foreign_key: true

      t.timestamps
    end
  end
end
