module Gitlab
  # Records that a review was requested for a particular merge request state.
  # The unique (project_id, fingerprint) index is what deduplicates repeated
  # webhook deliveries.
  class MergeRequestReviewRequest < ApplicationRecord
    belongs_to :project, class_name: 'Gitlab::Project'

    validates :merge_request_iid, :action, :fingerprint, presence: true
  end
end
