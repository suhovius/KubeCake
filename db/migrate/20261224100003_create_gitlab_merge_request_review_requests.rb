class CreateGitlabMergeRequestReviewRequests < ActiveRecord::Migration[7.1]
  def change
    # One row per distinct "review this merge request state" event. The unique
    # fingerprint makes repeated webhook deliveries (GitLab retries) idempotent.
    create_table :gitlab_merge_request_review_requests do |t|
      t.references :project, null: false, foreign_key: { to_table: :gitlab_projects }, index: false
      t.integer :merge_request_iid, null: false
      t.string :head_sha
      t.string :action, null: false
      t.string :fingerprint, null: false

      t.timestamps
    end

    add_index :gitlab_merge_request_review_requests, %i[project_id fingerprint],
              unique: true, name: 'idx_gitlab_mr_review_requests_on_project_and_fingerprint'
  end
end
