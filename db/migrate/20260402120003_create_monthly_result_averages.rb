# frozen_string_literal: true

class CreateMonthlyResultAverages < ActiveRecord::Migration[8.0]
  def change
    create_table :monthly_result_averages do |t|
      t.date :reference_month, null: false # first day of the calendar month (e.g. 2026-04-01)
      t.string :subject, null: false
      t.decimal :avg_daily_high, precision: 12, scale: 4, null: false
      t.decimal :avg_daily_low, precision: 12, scale: 4, null: false
      t.integer :total_result_count, null: false
      t.date :window_start_date, null: false
      t.date :window_end_date, null: false
      t.integer :days_in_window, null: false

      t.timestamps
    end

    add_index :monthly_result_averages, [ :reference_month, :subject ], unique: true
  end
end
