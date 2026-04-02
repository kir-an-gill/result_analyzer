# frozen_string_literal: true

class DailyResultStatisticsJob < ApplicationJob
  queue_as :default

  # @param stat_date [Date, String, nil] defaults to current date in Time.zone
  def perform(stat_date = nil)
    date = stat_date.present? ? stat_date.to_date : Date.current
    DailyStatisticsAggregator.new(stat_date: date).call
  end
end
