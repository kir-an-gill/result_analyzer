# frozen_string_literal: true

module Api
  class TestResultsController < ActionController::API
    def create
      record = TestResult.new(parsed_attributes)
      if record.save
        render json: { id: record.id }, status: :created
      else
        render json: { errors: record.errors.full_messages }, status: :unprocessable_entity
      end
    rescue ArgumentError => e
      render json: { errors: [ e.message ] }, status: :unprocessable_entity
    end

    private

    def parsed_attributes
      p = create_params
      {
        student_name: p[:student_name],
        subject: p[:subject],
        marks: p[:marks],
        occurred_at: parse_timestamp(p[:timestamp])
      }
    end

    def create_params
      params.permit(:student_name, :subject, :marks, :timestamp)
    end

    def parse_timestamp(raw)
      return if raw.blank?

      time = Time.zone.parse(raw.to_s)
      raise ArgumentError, "invalid timestamp" if time.nil?

      time
    end
  end
end
