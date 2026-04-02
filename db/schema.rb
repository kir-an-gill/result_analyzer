# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.0].define(version: 2026_04_02_120003) do
  create_table "daily_result_statistics", force: :cascade do |t|
    t.date "stat_date", null: false
    t.string "subject", null: false
    t.decimal "daily_low", precision: 10, scale: 2, null: false
    t.decimal "daily_high", precision: 10, scale: 2, null: false
    t.integer "result_count", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["stat_date", "subject"], name: "index_daily_result_statistics_on_stat_date_and_subject", unique: true
  end

  create_table "monthly_result_averages", force: :cascade do |t|
    t.date "reference_month", null: false
    t.string "subject", null: false
    t.decimal "avg_daily_high", precision: 12, scale: 4, null: false
    t.decimal "avg_daily_low", precision: 12, scale: 4, null: false
    t.integer "total_result_count", null: false
    t.date "window_start_date", null: false
    t.date "window_end_date", null: false
    t.integer "days_in_window", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["reference_month", "subject"], name: "index_monthly_result_averages_on_reference_month_and_subject", unique: true
  end

  create_table "test_results", force: :cascade do |t|
    t.string "student_name", null: false
    t.string "subject", null: false
    t.decimal "marks", precision: 10, scale: 2, null: false
    t.datetime "occurred_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["subject", "occurred_at"], name: "index_test_results_on_subject_and_occurred_at"
  end
end
