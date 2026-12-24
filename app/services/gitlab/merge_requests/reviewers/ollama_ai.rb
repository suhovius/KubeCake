module Gitlab
  module MergeRequests
    module Reviewers
      class OllamaAI
        include ::AI::CodeReview::OllamaReviewer

        # project_id: numeric GitLab project id, iid: merge request iid
        def initialize(client:, project_id:, iid:, prompt:)
          @client = client
          @project_id = project_id
          @iid = iid
          @prompt = prompt
        end

        def perform
          merge_request_data
          @client.add_note(@project_id, @iid, prepare_comment_text)
        end

        private

        def merge_request_data
          @merge_request_data ||= @client.merge_request_changes(@project_id, @iid)
        end

        def pull_request_title
          merge_request_data['title']
        end

        def pull_request_description
          merge_request_data['description']
        end

        def commit_messages
          @client.merge_request_commits(@project_id, @iid).map do |commit|
            [
              "Author: #{commit['author_name']}",
              "Commit message text: #{commit['message']}"
            ].join("\n")
          end.join("\n")
        end

        def diff_text
          files = Array(merge_request_data['changes']).map do |change|
            {
              path: change['new_path'] || change['old_path'],
              diff: change['diff'],
              note: file_note(change)
            }
          end

          text = ::AI::CodeReview::DiffAssembler.new(
            files:, max_chars: Rails.application.config.ai_review_max_diff_chars
          ).perform

          text << "\n[GitLab truncated this diff: the merge request is too large]\n" if merge_request_data['overflow']
          text
        end

        def file_note(change)
          return 'file is too large' if change['too_large']
          return 'diff collapsed by GitLab' if change['collapsed']
          return 'binary or empty change' if change['diff'].blank?
        end
      end
    end
  end
end
