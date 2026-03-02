class CreateLeaveBalances < ActiveRecord::Migration[8.1]
  def change
    create_table :leave_balances do |t|
      t.references :user, null: false, foreign_key: true
      t.integer :leave_type, null: false
      t.integer :year, null: false
      t.decimal :total_days, precision: 5, scale: 1, null: false, default: 0
      t.decimal :used_days, precision: 5, scale: 1, null: false, default: 0

      t.timestamps
    end

    add_index :leave_balances, [ :user_id, :leave_type, :year ], unique: true
  end
end
