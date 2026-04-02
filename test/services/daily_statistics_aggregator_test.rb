# frozen_string_literal: true

require "test_helper"

class DailyStatisticsAggregatorTest < ActiveSupport::TestCase
  setup do
    TestResult.destroy_all
    DailyResultStatistic.destroy_all
  end

  test "aggregates low, high, and count per subject for the stat date" do
    day = Date.new(2026, 4, 10)
    travel_to Time.zone.local(2026, 4, 10, 12, 0, 0) do
      TestResult.create!(
        student_name: "A",
        subject: "Math",
        marks: 40,
        occurred_at: day.in_time_zone +
          2.hours
      )
      TestResult.create!(
        student_name: "B",
        subject: "Math",
        marks: 95,
        occurred_at: day.in_time_zone +
          3.hours
      )
      TestResult.create!(
        student_name: "C",
        subject: "Science",
        marks: 70,
        occurred_at: day.in_time_zone +
          4.hours
      )

      DailyStatisticsAggregator.new(stat_date: day).call

      math = DailyResultStatistic.find_by!(stat_date: day, subject: "Math")
      assert_equal 40, math.daily_low
      assert_equal 95, math.daily_high
      assert_equal 2, math.result_count

      science = DailyResultStatistic.find_by!(stat_date: day, subject: "Science")
      assert_equal 70, science.daily_low
      assert_equal 70, science.daily_high
      assert_equal 1, science.result_count
    end
  end

  test "re-run replaces existing statistics for the same day and subject" do
    day = Date.new(2026, 4, 11)
    travel_to Time.zone.local(2026, 4, 11, 9, 0, 0) do
      TestResult.create!(student_name: "A", subject: "Math", marks: 10,
                         occurred_at: day.in_time_zone)
      DailyStatisticsAggregator.new(stat_date: day).call

      TestResult.create!(student_name: "B", subject: "Math", marks: 100,
                         occurred_at: day.in_time_zone +
                           1.hour)
      DailyStatisticsAggregator.new(stat_date: day).call

      stat = DailyResultStatistic.find_by!(stat_date: day, subject: "Math")
      assert_equal 10, stat.daily_low
      assert_equal 100, stat.daily_high
      assert_equal 2, stat.result_count
      assert_equal 1, DailyResultStatistic.where(stat_date: day, subject: "Math").count
    end
  end

  test "ignores results from other calendar days" do
    day = Date.new(2026, 4, 12)
    travel_to Time.zone.local(2026, 4, 12, 10, 0, 0) do
      TestResult.create!(
        student_name: "A",
        subject: "Math",
        marks: 99,
        occurred_at: (day - 1.day).in_time_zone
      )
      TestResult.create!(
        student_name: "B",
        subject: "Math",
        marks: 50,
        occurred_at: day.in_time_zone
      )

      DailyStatisticsAggregator.new(stat_date: day).call

      stat = DailyResultStatistic.find_by!(stat_date: day, subject: "Math")
      assert_equal 50, stat.daily_low
      assert_equal 50, stat.daily_high
      assert_equal 1, stat.result_count
    end
  end
end
