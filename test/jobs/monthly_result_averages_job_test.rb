# frozen_string_literal: true

require "test_helper"

class MonthlyResultAveragesJobTest < ActiveJob::TestCase
  test "invokes calculator with run date month as reference" do
    DailyResultStatistic.destroy_all
    MonthlyResultAverage.destroy_all

    run_date = Date.new(2026, 4, 13)
    DailyResultStatistic.create!(
      stat_date: Date.new(2026, 4, 12),
      subject: "History",
      daily_low: 55,
      daily_high: 75,
      result_count: 220
    )

    MonthlyResultAveragesJob.perform_now(run_date.to_s)

    avg = MonthlyResultAverage.find_by!(subject: "History")
    assert_equal Date.new(2026, 4, 1), avg.reference_month
    assert_equal 75, avg.avg_daily_high.to_f
    assert_equal 55, avg.avg_daily_low.to_f
  end
end
