# frozen_string_literal: true

# Builds/replaces DailyResultStatistic rows for one calendar day (app time zone).
class DailyStatisticsAggregator
  def initialize(stat_date:)
    @stat_date = stat_date.to_date
  end

  def call
    day_scope = TestResult.where(occurred_at: @stat_date.in_time_zone.all_day)
    day_scope.distinct.pluck(:subject).each do |subject|
      rows = day_scope.where(subject: subject)
      next if rows.none?

      low = rows.minimum(:marks)
      high = rows.maximum(:marks)
      count = rows.count

      record = DailyResultStatistic.find_or_initialize_by(stat_date: @stat_date, subject: subject)
      record.assign_attributes(daily_low: low, daily_high: high, result_count: count)
      record.save!
    end
  end
end
