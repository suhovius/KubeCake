module Gitlab
  module MergeRequests
    module Reviewers
      class OllamaAIJob < ApplicationJob
        queue_as :code_reviews

        # No retries: a retry could post duplicate comments
        sidekiq_options retry: false

        def perform(**args)
          project = ::Gitlab::Project.find(args.fetch('project_db_id'))
          iid = args.fetch('iid')

          client = ::Gitlab::Api::Client.new(
            base_url: project.base_url,
            token: Rails.application.config.gitlab_api_token
          )

          project.ai_code_review_prompts.each do |prompt|
            ::Gitlab::MergeRequests::Reviewers::OllamaAI.new(
              client:, project_id: project.external_id, iid:, prompt:
            ).perform
            prompt.increment!(:reviews_count)
          end
        end
      end
    end
  end
end
