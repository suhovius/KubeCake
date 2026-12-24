module Github
  module Repos
    module Pulls
      module Reviewers
        class OllamaAI < Base
          include ::AI::CodeReview::OllamaReviewer

          def initialize(octokit:, repo_full_name:, pull_number:, prompt:)
            super(octokit:, repo_full_name:, pull_number:)
            @prompt = prompt
          end

          private

          # ========== Variable Values Methods ======================================

          def pull_request_title
            @pull_request_data[:title]
          end

          def pull_request_description
            @pull_request_data[:body]
          end

          def commit_messages
            commits = @octokit.pull_request_commits(@repo_full_name, @pull_number)
            texts = []

            commits.each do |data|
              row = [
                "Author login: @#{data.author.login}",
                "Commit message text: #{data.commit.message}"
              ].join("\n")
              texts << row
            end

            texts.join("\n")
          end

          def diff_text
            diff_files = @octokit.pull_request_files(@repo_full_name, @pull_number)

            text = ""
            diff_files.each do |item|
              text += "#{item[:filename]}\n#{item[:patch]}\n"
            end

            text
          end
        end
      end
    end
  end
end