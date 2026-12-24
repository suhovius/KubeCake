module Gitlab
  class Project < ApplicationRecord
    has_many :project_ai_code_review_prompts,
             -> { order(:position) },
             class_name: 'Gitlab::ProjectAICodeReviewPrompt',
             dependent: :destroy

    has_many :ai_code_review_prompts,
             through: :project_ai_code_review_prompts,
             source: :prompt

    has_many :merge_request_review_requests,
             class_name: 'Gitlab::MergeRequestReviewRequest',
             dependent: :destroy

    before_validation :normalize_base_url

    validates :base_url, :external_id, :path_with_namespace, presence: true
    validates :external_id, uniqueness: { scope: :base_url }

    # Finds a registered project by the numeric project id and the GitLab
    # instance it lives on (self-hosted instances may reuse the same ids).
    def self.find_for(base_url:, external_id:)
      find_by(base_url: normalize(base_url), external_id: external_id.to_s)
    end

    def self.normalize(url)
      url.to_s.strip.chomp('/')
    end

    private

    def normalize_base_url
      self.base_url = self.class.normalize(base_url.presence || Rails.application.config.gitlab_base_url)
    end
  end
end
