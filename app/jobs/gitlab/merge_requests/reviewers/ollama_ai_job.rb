module Gitlab
  module MergeRequests
    module Reviewers
      class OllamaAIJob < ApplicationJob
        queue_as :code_reviews

        # Skip retry as do not want to flood
        # comments section with many previous comments
        sidekiq_options retry: false

        def perform(**args)
          project = ::Gitlab::Project.find_by(id: args.fetch('project_id'))
          return if project.nil? || !project.enabled?

          iid = args.fetch('merge_request_iid')
          client = ::Gitlab::Client.new(
            base_url: project.base_url,
            access_token: Rails.application.config.gitlab_access_token
          )

          project.ai_code_review_prompts.each do |prompt|
            ::Gitlab::MergeRequests::Reviewers::OllamaAI.new(
              client:,
              project_id: project.external_id,
              merge_request_iid: iid,
              prompt:
            ).perform
            prompt.increment!(:reviews_count)
          end
        end
      end
    end
  end
end
