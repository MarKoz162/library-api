class ApplicationController < ActionController::API
  rescue_from ActiveRecord::RecordNotFound do |error|
    render_errors [ "#{error.model || 'Record'} not found" ], status: :not_found
  end

  rescue_from ActiveRecord::RecordInvalid do |error|
    render_errors error.record.errors.full_messages, status: :unprocessable_entity
  end

  rescue_from ActiveRecord::RecordNotUnique do
    render_errors [ "Record already exists" ], status: :unprocessable_entity
  end

  rescue_from ActionController::ParameterMissing do |error|
    render_errors [ error.message ], status: :bad_request
  end

  private

  def process_action(*)
    super
  rescue ActionDispatch::Http::Parameters::ParseError
    render_errors [ "Request body is not valid JSON" ], status: :bad_request
  end

  def render_errors(messages, status:)
    render json: { errors: messages }, status: status
  end
end
