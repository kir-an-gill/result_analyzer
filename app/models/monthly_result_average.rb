# frozen_string_literal: true

class MonthlyResultAverage < ApplicationRecord
  validates :reference_month, presence: true
  validates :subject, presence: true
  validates :avg_daily_high, :avg_daily_low, presence: true, numericality: true
  validates :total_result_count, presence: true,
                                 numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :window_start_date, :window_end_date, presence: true
  validates :days_in_window, presence: true, numericality: { only_integer: true, greater_than: 0 }
  validates :reference_month, uniqueness: { scope: :subject }

  validate :reference_month_is_first_of_month

  private

  def reference_month_is_first_of_month
    return if reference_month.blank?

    errors.add(:reference_month, "must be the first day of a month") unless reference_month.day == 1
  end
end
