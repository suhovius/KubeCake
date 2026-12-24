module Gitlab
  class ProjectAICodeReviewPrompt < ApplicationRecord
    belongs_to :project, class_name: 'Gitlab::Project'
    belongs_to :prompt, class_name: 'AI::CodeReview::Prompt'

    acts_as_list scope: %i[project_id]
  end
end
