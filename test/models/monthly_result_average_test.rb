# frozen_string_literal: true

require "test_helper"

class MonthlyResultAverageTest < ActiveSupport::TestCase
  test "reference_month must be first day of month" do
    m = MonthlyResultAverage.new(
      reference_month: Date.new(2026, 4, 15),
      subject: "Math",
      avg_daily_high: 80,
      avg_daily_low: 60,
      total_result_count: 200,
      window_start_date: Date.new(2026, 4, 1),
      window_end_date: Date.new(2026, 4, 10),
      days_in_window: 5
    )
    assert_not m.valid?
  end

  test "unique per reference_month and subject" do
    MonthlyResultAverage.create!(
      reference_month: Date.new(2026, 4, 1),
      subject: "Math",
      avg_daily_high: 80,
      avg_daily_low: 60,
      total_result_count: 200,
      window_start_date: Date.new(2026, 4, 1),
      window_end_date: Date.new(2026, 4, 10),
      days_in_window: 5
    )
    dup = MonthlyResultAverage.new(
      reference_month: Date.new(2026, 4, 1),
      subject: "Math",
      avg_daily_high: 81,
      avg_daily_low: 61,
      total_result_count: 201,
      window_start_date: Date.new(2026, 4, 2),
      window_end_date: Date.new(2026, 4, 11),
      days_in_window: 5
    )
    assert_not dup.valid?
  end
end
