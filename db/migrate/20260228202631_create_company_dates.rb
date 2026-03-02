class CreateCompanyDates < ActiveRecord::Migration[8.1]
  def change
    create_table :company_dates do |t|
      t.references :company, null: false, foreign_key: true
      t.date :date, null: false
      t.string :name, null: false
      t.integer :date_type, null: false

      t.timestamps
    end

    add_index :company_dates, [ :company_id, :date, :date_type ], unique: true
  end
end
