module Gitlab
  class WebhooksController < ::WebhooksBaseController
    class InvalidToken < StandardError; end

    rescue_from InvalidToken, with: :unauthorized_error_handler

    rescue_from JSON::ParserError do
      render json: { error: 'Invalid JSON' }, status: :bad_request
    end

    # Ignore other events (close, merge, approved, ...) silently
    rescue_from ::Gitlab::Webhooks::Processor::UnknownWebhookError do |error|
      send_error_to_tracker(error)
      head :ok
    end

    def create
      verify_token!

      ::Gitlab::Webhooks::Processor.new(params: payload, header_attrs:).perform

      head :ok
    end

    private

    def payload
      @payload ||= ActiveSupport::JSON.decode(request.raw_post).with_indifferent_access
    end

    def header_attrs
      { event: request.env['HTTP_X_GITLAB_EVENT'] }
    end

    # Self-hosted GitLab sends the secret as-is in X-Gitlab-Token (no HMAC).
    # Fail closed when the secret is not configured.
    def verify_token!
      expected = Rails.application.config.gitlab_webhook_secret_token.to_s
      given = request.env['HTTP_X_GITLAB_TOKEN'].to_s

      raise InvalidToken if expected.empty? || given.empty?

      # Digest first so comparison length does not leak the secret length
      return if Rack::Utils.secure_compare(Digest::SHA256.hexdigest(expected), Digest::SHA256.hexdigest(given))

      raise InvalidToken
    end
  end
end
