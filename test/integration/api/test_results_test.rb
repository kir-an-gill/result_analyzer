# frozen_string_literal: true

require "test_helper"

class Api::TestResultsTest < ActionDispatch::IntegrationTest
  test "POST /api/test_results creates a result from JSON fields" do
    assert_difference -> { TestResult.count }, 1 do
      post api_test_results_path,
           params: {
             student_name: "Grace",
             subject: "Math",
             marks: 92.5,
             timestamp: "2026-04-10T15:30:00Z"
           },
           as: :json
    end

    assert_response :created
    body = JSON.parse(response.body)
    assert body["id"]

    tr = TestResult.find(body["id"])
    assert_equal "Grace", tr.student_name
    assert_equal "Math", tr.subject
    assert_equal 0.925e2, tr.marks.to_f
    assert_equal Time.zone.parse("2026-04-10T15:30:00Z"), tr.occurred_at
  end

  test "POST with invalid payload returns 422" do
    post api_test_results_path,
         params: { student_name: "", subject: "", marks: nil, timestamp: nil },
         as: :json

    assert_response :unprocessable_entity
    body = JSON.parse(response.body)
    assert body["errors"].present?
  end

  test "POST with bad timestamp returns 422" do
    post api_test_results_path,
         params: {
           student_name: "Grace",
           subject: "Math",
           marks: 10,
           timestamp: "not-a-time"
         },
         as: :json

    assert_response :unprocessable_entity
  end
end
