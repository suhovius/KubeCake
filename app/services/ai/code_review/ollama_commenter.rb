module AI
  module CodeReview
    # Sends a rendered prompt to Ollama and formats the result as a comment.
    # Shared by the Github and Gitlab reviewers.
    class OllamaCommenter
      def initialize(prompt:, prompt_text:)
        @prompt = prompt
        @prompt_text = prompt_text
      end

      def perform
        [
          ['**Reviewer:**', @prompt.title].join(' '),
          "\n",
          generated_data.first.dig('response')
        ].join("\n")
      end

      private

      def generated_data
        ollama_client.generate(
          {
            model: Rails.application.config.ollama_model,
            prompt: @prompt_text,
            stream: false
          }
        )
      end

      def ollama_client
        ::Ollama.new(
          credentials: { address: Rails.application.config.ollama_server_address }
        )
      end
    end
  end
end
