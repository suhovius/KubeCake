module Gitlab
  module MergeRequests
    module Reviewers
      # Same prompt placeholders as the Github reviewer, so the same prompt
      # templates work for both.
      class OllamaAI
        VARIABLE_NAMES = {
          '<pull_request_title>'       => :merge_request_title,
          '<pull_request_description>' => :merge_request_description,
          '<commit_messages>'          => :commit_messages,
          '<diff_text>'                => :diff_text
        }.freeze

        def initialize(client:, project_id:, merge_request_iid:, prompt:, max_diff_chars: Rails.application.config.gitlab_max_diff_chars)
          @client = client
          @project_id = project_id
          @iid = merge_request_iid
          @prompt = prompt
          @max_diff_chars = max_diff_chars
        end

        def perform
          merge_request_data
          text = ::AI::CodeReview::OllamaCommenter.new(prompt: @prompt, prompt_text: prepare_prompt).perform
          @client.create_merge_request_note(@project_id, @iid, text)
        end

        private

        def merge_request_data
          @merge_request_data ||= @client.merge_request(@project_id, @iid)
        end

        def prepare_prompt
          ::AI::CodeReview::PromptRenderer.new(
            template: @prompt.template,
            variables: VARIABLE_NAMES.transform_values { |method_name| -> { send(method_name) } }
          ).perform
        end

        def merge_request_title
          merge_request_data['title']
        end

        def merge_request_description
          merge_request_data['description']
        end

        # GitLab commits expose author_name/author_email but no login; the email is
        # deliberately not forwarded to the model.
        def commit_messages
          @client.merge_request_commits(@project_id, @iid).map do |commit|
            [
              "Author: #{commit['author_name']}",
              "Commit message text: #{commit['message']}"
            ].join("\n")
          end.join("\n")
        end

        def diff_text
          text = +''
          omitted = 0

          @client.each_merge_request_diffs_page(@project_id, @iid) do |diffs|
            diffs.each do |item|
              chunk = "#{item['new_path']}\n#{diff_body(item)}\n"
              if omitted.zero? && text.length + chunk.length <= @max_diff_chars
                text << chunk
              else
                omitted += 1
              end
            end
          end

          text << "\n[Diff truncated: #{omitted} more file(s) omitted because of size limit]\n" if omitted.positive?
          text
        end

        # GitLab returns an empty diff for files it considers too large/collapsed
        def diff_body(item)
          return item['diff'] if item['diff'].present?
          return '[diff not provided by GitLab: file is too large]' if item['too_large']
          return '[diff not provided by GitLab: collapsed]' if item['collapsed']

          ''
        end
      end
    end
  end
end
