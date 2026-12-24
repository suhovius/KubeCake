module Gitlab
  module Webhooks
    class Processor
      class UnknownWebhookError < StandardError; end

      HANDLERS = {
        'merge_request.open'   => ::Gitlab::Webhooks::Handlers::MergeRequest::Changed,
        'merge_request.reopen' => ::Gitlab::Webhooks::Handlers::MergeRequest::Changed,
        # Handler itself ignores updates without new commits
        'merge_request.update' => ::Gitlab::Webhooks::Handlers::MergeRequest::Changed
      }.freeze

      def initialize(params:, header_attrs:)
        @params = params
        @header_attrs = header_attrs
      end

      def perform
        handler = HANDLERS[hook_tag]
        raise UnknownWebhookError, "Unknown GitLab webhook: #{hook_tag}" if handler.blank?

        handler.new(params: @params, header_attrs: @header_attrs).perform
      end

      private

      def hook_tag
        [@params[:object_kind], @params.dig(:object_attributes, :action)].join('.')
      end
    end
  end
end
