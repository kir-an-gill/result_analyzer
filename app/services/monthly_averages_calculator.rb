# frozen_string_literal: true

# For each subject with daily statistics, expands a trailing window of distinct stat days
# until cumulative result_count >= 200 (starting from the 5 most recent days), then stores
# mean daily_high / mean daily_low across those days and the summed result_count.
class MonthlyAveragesCalculator
  INITIAL_DAY_WINDOW = 5
  RESULT_COUNT_THRESHOLD = 200

  def initialize(reference_month:, run_date: Date.current)
    @reference_month = reference_month_beginning(reference_month)
    @run_date = run_date.to_date
  end

  def call
    unless CalendarRules.monthly_averages_run_date?(@run_date)
      return { skipped: true, reason: :not_scheduled_run_day }
    end

    upserted = []

    DailyResultStatistic.distinct.pluck(:subject).each do |subject|
      stats = ordered_stats_for_subject(subject)
      next if stats.empty?

      window = build_window(stats)
      next if window.empty?

      row = persist_average(subject, window)
      upserted << row
    end

    { skipped: false, records: upserted }
  end

  private

  def reference_month_beginning(value)
    d = value.to_date
    Date.new(d.year, d.month, 1)
  end

  def ordered_stats_for_subject(subject)
    DailyResultStatistic.for_subject(subject).ordered_newest_first.to_a
  end

  # @param stats [Array<DailyResultStatistic>] newest first
  def build_window(stats)
    return [] if stats.empty?

    idx = [ INITIAL_DAY_WINDOW, stats.size ].min
    idx = [ idx, 1 ].max

    cumulative = stats.first(idx).sum(&:result_count)

    while cumulative < RESULT_COUNT_THRESHOLD && idx < stats.size
      idx += 1
      cumulative = stats.first(idx).sum(&:result_count)
    end

    stats.first(idx)
  end

  def persist_average(subject, window)
    n = window.size
    avg_high = (window.sum(&:daily_high) / n).round(4)
    avg_low = (window.sum(&:daily_low) / n).round(4)
    total_count = window.sum(&:result_count)
    dates = window.map(&:stat_date)
    window_start = dates.min
    window_end = dates.max

    record = MonthlyResultAverage.find_or_initialize_by(
      reference_month: @reference_month,
      subject: subject
    )
    record.assign_attributes(
      avg_daily_high: avg_high,
      avg_daily_low: avg_low,
      total_result_count: total_count,
      window_start_date: window_start,
      window_end_date: window_end,
      days_in_window: n
    )
    record.save!
    record
  end
end
