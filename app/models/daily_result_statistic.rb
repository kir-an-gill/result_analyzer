# frozen_string_literal: true

class DailyResultStatistic < ApplicationRecord
  validates :stat_date, presence: true
  validates :subject, presence: true
  validates :daily_low, :daily_high, presence: true, numericality: true
  validates :result_count, presence: true, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :stat_date, uniqueness: { scope: :subject }
  validate :high_greater_or_equal_low

  scope :for_subject, ->(subject) { where(subject: subject) }
  scope :ordered_newest_first, -> { order(stat_date: :desc) }

  private

  def high_greater_or_equal_low
    return if daily_high.blank? || daily_low.blank?

    errors.add(:daily_high, "must be >= daily_low") if daily_high < daily_low
  end
end
