module Gitlab
  class WebhooksController < ::WebhooksBaseController
    class InvalidToken < StandardError; end

    rescue_from InvalidToken, with: :unauthorized_error_handler

    rescue_from(::JSON::ParserError) { head :bad_request }

    # Ignore unknown webhooks silently (no errors) but notify them to error tracker
    rescue_from(::Gitlab::Webhooks::Processor::UnknownWebhookError) do |error|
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
      @payload ||= begin
        decoded = ActiveSupport::JSON.decode(request.raw_post)
        raise ::JSON::ParserError, 'payload is not an object' unless decoded.is_a?(Hash)

        decoded.with_indifferent_access
      end
    end

    # INFO: Read about headers here
    # https://docs.gitlab.com/ee/user/project/integrations/webhooks.html
    def header_attrs
      { event: request.headers['X-Gitlab-Event'] }
    end

    # GitLab sends the configured secret token as is in X-Gitlab-Token
    # (no HMAC, so it must only be served over HTTPS).
    def verify_token!
      expected = Rails.application.config.gitlab_webhook_secret_token.to_s
      given = request.headers['X-Gitlab-Token'].to_s
      raise InvalidToken if expected.empty?

      # Digests make the comparison constant-time and length-independent
      return if ActiveSupport::SecurityUtils.secure_compare(
        ::Digest::SHA256.hexdigest(given), ::Digest::SHA256.hexdigest(expected)
      )

      raise InvalidToken
    end
  end
end
