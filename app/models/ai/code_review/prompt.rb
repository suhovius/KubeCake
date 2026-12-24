module AI
  module CodeReview
		class Prompt < ApplicationRecord
		  validates :title, :key, :template, presence: true
		  validates :title, :key, uniqueness: true

		  validates :template, format: { with: /<diff_text>/ }

		  CATEGORIES = %w[practical experimental fun].freeze
		  validates :category, presence: true, inclusion: { in: CATEGORIES }

		  scope :practical, -> { where(category: 'practical') }
		  scope :experimental, -> { where(category: 'experimental') }
		  scope :fun, -> { where(category: 'fun') }

		  has_many :repository_ai_code_review_prompts,
               class_name: 'Github::RepositoryAICodeReviewPrompt',
               dependent: :destroy

	    has_many :repositories,
	             through: :repository_ai_code_review_prompts,
	             source: :repository

		  has_many :gitlab_project_ai_code_review_prompts,
               class_name: 'Gitlab::ProjectAICodeReviewPrompt',
               dependent: :destroy

		  has_many :gitlab_projects,
               through: :gitlab_project_ai_code_review_prompts,
               source: :project
		end
  end
end