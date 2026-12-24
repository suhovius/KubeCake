module AI
  module CodeReview
    # Shared Ollama prompt filling and generation, used by the GitHub and GitLab reviewers.
    # Including class must set @prompt and implement the variable methods below.
    module OllamaReviewer
      VARIABLE_NAMES = {
        '<pull_request_title>'       => :pull_request_title,
        '<pull_request_description>' => :pull_request_description,
        '<commit_messages>'          => :commit_messages,
        '<diff_text>'                => :diff_text
      }.freeze

      private

      def prepare_comment_text
        [
          ['**Reviewer:**', @prompt.title].join(' '),
          "\n",
          generated_data.first.dig('response')
        ].join("\n")
      end

      def generated_data
        ollama_client.generate(
          {
            model: Rails.application.config.ollama_model,
            prompt: prepare_prompt,
            stream: false
          }
        )
      end

      def ollama_client
        @ollama_client ||= ::Ollama.new(
          credentials: { address: Rails.application.config.ollama_server_address }
        )
      end

      # Single pass + block form: diff text may contain backslashes (`\1`, `\&`) or
      # placeholder-like strings, which must not be interpreted as replacements.
      # Does not mutate the prompt record's template.
      def prepare_prompt
        values = VARIABLE_NAMES.transform_values { |method_name| send(method_name).to_s }
        @prompt.template.gsub(Regexp.union(values.keys)) { |match| values[match] }
      end
    end
  end
end
