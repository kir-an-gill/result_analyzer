# frozen_string_literal: true

class CreateDailyResultStatistics < ActiveRecord::Migration[8.0]
  def change
    create_table :daily_result_statistics do |t|
      t.date :stat_date, null: false
      t.string :subject, null: false
      t.decimal :daily_low, precision: 10, scale: 2, null: false
      t.decimal :daily_high, precision: 10, scale: 2, null: false
      t.integer :result_count, null: false

      t.timestamps
    end

    add_index :daily_result_statistics, [ :stat_date, :subject ], unique: true
  end
end
