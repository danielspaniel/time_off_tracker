class CreateRequestResponses < ActiveRecord::Migration[8.1]
  def change
    create_table :request_responses do |t|
      t.integer :status, null: false
      t.text :comment
      t.references :time_off_request, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true

      t.timestamps
    end
  end
end
