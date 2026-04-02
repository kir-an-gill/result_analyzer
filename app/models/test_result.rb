# frozen_string_literal: true

class TestResult < ApplicationRecord
  validates :student_name, presence: true
  validates :subject, presence: true
  validates :marks, presence: true, numericality: true
  validates :occurred_at, presence: true
end
