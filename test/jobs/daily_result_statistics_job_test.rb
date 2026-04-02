# frozen_string_literal: true

require "test_helper"

class DailyResultStatisticsJobTest < ActiveJob::TestCase
  test "delegates to aggregator for the given date" do
    TestResult.destroy_all
    DailyResultStatistic.destroy_all

    day = Date.new(2026, 5, 1)
    travel_to Time.zone.local(2026, 5, 1, 10, 0, 0) do
      TestResult.create!(
        student_name: "A",
        subject: "Art",
        marks: 30,
        occurred_at: day.in_time_zone
      )
      TestResult.create!(
        student_name: "B",
        subject: "Art",
        marks: 60,
        occurred_at: day.in_time_zone +
          1.hour
      )

      DailyResultStatisticsJob.perform_now(day.to_s)

      stat = DailyResultStatistic.find_by!(stat_date: day, subject: "Art")
      assert_equal 30, stat.daily_low
      assert_equal 60, stat.daily_high
      assert_equal 2, stat.result_count
    end
  end
end
