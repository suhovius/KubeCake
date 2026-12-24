module Gitlab
  # A GitLab project (gitlab.com or self-hosted) registered by an admin for AI reviews.
  # external_id is the numeric project `id`; base_url is the instance root
  # (e.g. https://gitlab.example.com, may include a relative URL root).
  class Project < ApplicationRecord
    validates :external_id, :base_url, :path_with_namespace, :name, presence: true
    validates :external_id, uniqueness: { scope: :base_url }
    validates :base_url, format: { with: %r{\Ahttps?://[^\s/]+(/\S*)?\z} }

    before_validation { self.base_url = base_url.to_s.strip.chomp('/') }

    has_many :project_ai_code_review_prompts,
             -> { order(:position) },
             class_name: 'Gitlab::ProjectAICodeReviewPrompt',
             dependent: :destroy

    has_many :ai_code_review_prompts,
             through: :project_ai_code_review_prompts,
             source: :prompt

    # The same numeric id can exist on different instances, so also match the instance URL.
    def self.find_for_webhook(external_id:, web_url:)
      where(external_id: external_id.to_s).find do |project|
        web_url.to_s == project.base_url || web_url.to_s.start_with?("#{project.base_url}/")
      end
    end

    def api_base_url
      "#{base_url}/api/v4"
    end
  end
end
