# frozen_string_literal: true

# Scheduling helper: the monthly averages job is intended to run on the Monday
# of the ISO week that contains the month's third Wednesday.
module CalendarRules
  module_function

  # @return [Date, nil] third Wednesday in the given calendar month
  def third_wednesday(year, month)
    count = 0
    Date.new(year, month, 1).upto(Date.new(year, month, -1)) do |d|
      count += 1 if d.wday == 3
      return d if count == 3
    end
    nil
  end

  # Monday of the week containing +date+ (week starts Monday; aligned with Date#cwday).
  def monday_of_week_containing(date)
    date - (date.cwday - 1)
  end

  # The scheduled run date for monthly processing for +year-month+.
  def monthly_averages_run_date(year, month)
    wed = third_wednesday(year, month)
    return nil unless wed

    monday_of_week_containing(wed)
  end

  def monthly_averages_run_date?(date)
    run = monthly_averages_run_date(date.year, date.month)
    run == date.to_date
  end
end
