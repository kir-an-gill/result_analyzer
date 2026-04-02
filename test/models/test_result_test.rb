# frozen_string_literal: true

require "test_helper"

class TestResultTest < ActiveSupport::TestCase
  test "valid fixture-like record" do
    r = TestResult.new(
      student_name: "Ada",
      subject: "Math",
      marks: 88.5,
      occurred_at: Time.zone.parse("2026-04-10T12:00:00Z")
    )
    assert r.valid?
    assert r.save
  end

  test "requires fields" do
    r = TestResult.new
    assert_not r.valid?
    assert_includes r.errors.attribute_names, :student_name
    assert_includes r.errors.attribute_names, :subject
    assert_includes r.errors.attribute_names, :marks
    assert_includes r.errors.attribute_names, :occurred_at
  end
end
