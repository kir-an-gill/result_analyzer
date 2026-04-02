# frozen_string_literal: true

class MonthlyResultAveragesJob < ApplicationJob
  queue_as :default

  # @param run_date [Date, String, nil] calendar date the job is conceptually running for
  def perform(run_date = nil)
    date = run_date.present? ? run_date.to_date : Date.current
    reference_month = Date.new(date.year, date.month, 1)
    MonthlyAveragesCalculator.new(reference_month: reference_month, run_date: date).call
  end
end
