module Gitlab
  module Webhooks
    class Processor
      class UnknownWebhookError < StandardError; end

      HANDLERS = {
        'merge_request.open'   => ::Gitlab::Webhooks::Handlers::MergeRequest::Changed,
        'merge_request.reopen' => ::Gitlab::Webhooks::Handlers::MergeRequest::Changed,
        # The handler skips updates that did not push new commits
        'merge_request.update' => ::Gitlab::Webhooks::Handlers::MergeRequest::Changed
      }.freeze

      def initialize(params:, header_attrs:)
        @params = params
        @header_attrs = header_attrs
      end

      def perform
        raise_unknown_webhook_error! if handler.blank?

        handler.new(params: @params, header_attrs: @header_attrs).perform
      end

      private

      def hook_tag
        [@params[:object_kind], @params.dig(:object_attributes, :action)].join('.')
      end

      def handler
        @handler ||= HANDLERS[hook_tag]
      end

      def raise_unknown_webhook_error!
        # Only the tag is reported: payloads may carry private project data
        raise UnknownWebhookError.new("Unknown GitLab webhook: #{hook_tag} (#{@header_attrs[:event]})")
      end
    end
  end
end
