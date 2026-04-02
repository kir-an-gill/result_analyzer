# frozen_string_literal: true

require "test_helper"

class MonthlyAveragesCalculatorTest < ActiveSupport::TestCase
  setup do
    DailyResultStatistic.destroy_all
    MonthlyResultAverage.destroy_all
  end

  test "skips when run_date is not the scheduled Monday" do
    result = MonthlyAveragesCalculator.new(
      reference_month: Date.new(2026, 4, 1),
      run_date: Date.new(2026, 4, 6)
    ).call

    assert result[:skipped]
    assert_equal :not_scheduled_run_day, result[:reason]
  end

  test "uses last 5 days when cumulative count already >= 200" do
    run_date = Date.new(2026, 4, 13)
    assert CalendarRules.monthly_averages_run_date?(run_date)

    base = Date.new(2026, 4, 8)
    5.times do |i|
      DailyResultStatistic.create!(
        stat_date: base + i.days,
        subject: "Math",
        daily_low: 60 + i,
        daily_high: 80 + i,
        result_count: 50
      )
    end

    result = MonthlyAveragesCalculator.new(
      reference_month: Date.new(2026, 4, 1),
      run_date: run_date
    ).call

    assert_not result[:skipped]
    record = result[:records].find { |r| r.subject == "Math" }
    assert record

    assert_equal (60..64).to_a.sum / 5.0, record.avg_daily_low.to_f
    assert_equal (80..84).to_a.sum / 5.0, record.avg_daily_high.to_f
    assert_equal 250, record.total_result_count
    assert_equal 5, record.days_in_window
  end

  test "extends window backward until cumulative result_count reaches 200" do
    run_date = Date.new(2026, 4, 13)

    # Five most recent days: 39 results each => 195; need a sixth older day to pass 200.
    [ 10, 9, 8, 7, 6, 5 ].each_with_index do |day, idx|
      DailyResultStatistic.create!(
        stat_date: Date.new(2026, 4, day),
        subject: "Physics",
        daily_low: idx,
        daily_high: idx + 100,
        result_count: idx == 5 ? 10 : 39
      )
    end

    result = MonthlyAveragesCalculator.new(
      reference_month: Date.new(2026, 4, 1),
      run_date: run_date
    ).call

    record = result[:records].find { |r| r.subject == "Physics" }
    assert record

    assert_operator record.total_result_count, :>=, 200
    assert_equal 6, record.days_in_window
  end

  test "persists one MonthlyResultAverage per subject for the reference month" do
    run_date = Date.new(2026, 4, 13)
    DailyResultStatistic.create!(
      stat_date: Date.new(2026, 4, 10),
      subject: "Chemistry",
      daily_low: 50,
      daily_high: 70,
      result_count: 200
    )

    MonthlyAveragesCalculator.new(
      reference_month: Date.new(2026, 4, 1),
      run_date: run_date
    ).call

    persisted = MonthlyResultAverage.find_by!(
      reference_month: Date.new(2026, 4, 1),
      subject: "Chemistry"
    )
    assert_equal 70, persisted.avg_daily_high.to_f
    assert_equal 50, persisted.avg_daily_low.to_f
    assert_equal 200, persisted.total_result_count
  end
end
