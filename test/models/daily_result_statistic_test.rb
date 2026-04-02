# frozen_string_literal: true

require "test_helper"

class DailyResultStatisticTest < ActiveSupport::TestCase
  test "enforces uniqueness per stat_date and subject" do
    DailyResultStatistic.create!(
      stat_date: Date.new(2026, 4, 1),
      subject: "Math",
      daily_low: 10,
      daily_high: 90,
      result_count: 3
    )
    dup = DailyResultStatistic.new(
      stat_date: Date.new(2026, 4, 1),
      subject: "Math",
      daily_low: 1,
      daily_high: 2,
      result_count: 1
    )
    assert_not dup.valid?
  end

  test "daily_high must be >= daily_low" do
    d = DailyResultStatistic.new(
      stat_date: Date.new(2026, 4, 1),
      subject: "Math",
      daily_low: 50,
      daily_high: 40,
      result_count: 1
    )
    assert_not d.valid?
    assert_includes d.errors[:daily_high], "must be >= daily_low"
  end
end
