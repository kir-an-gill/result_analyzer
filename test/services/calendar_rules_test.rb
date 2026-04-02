# frozen_string_literal: true

require "test_helper"

class CalendarRulesTest < ActiveSupport::TestCase
  test "third_wednesday for April 2026 is the 15th" do
    wed = CalendarRules.third_wednesday(2026, 4)
    assert_equal Date.new(2026, 4, 15), wed
    assert_equal 3, wed.wday
  end

  test "monday_of_week_containing returns Monday for a Wednesday" do
    wed = Date.new(2026, 4, 15)
    assert_equal Date.new(2026, 4, 13), CalendarRules.monday_of_week_containing(wed)
  end

  test "monthly_averages_run_date matches Monday of week with third Wednesday" do
    assert_equal Date.new(2026, 4, 13), CalendarRules.monthly_averages_run_date(2026, 4)
  end

  test "monthly_averages_run_date? is true only on that Monday" do
    assert CalendarRules.monthly_averages_run_date?(Date.new(2026, 4, 13))
    assert_not CalendarRules.monthly_averages_run_date?(Date.new(2026, 4, 6))
    assert_not CalendarRules.monthly_averages_run_date?(Date.new(2026, 4, 14))
  end
end
