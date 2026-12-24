module AI
  module CodeReview
    # Fills prompt template placeholders (e.g. "<diff_text>") with values.
    # Shared by the Github and Gitlab reviewers.
    #
    # Does not mutate the template and inserts values literally: the block form
    # of gsub is used so backslash sequences in diffs ("\1", "\0") are not
    # treated as regexp back references.
    class PromptRenderer
      # variables: { '<diff_text>' => -> { ... } } values may be lazy (callable)
      # so that API calls are only made for placeholders present in the template.
      def initialize(template:, variables:)
        @template = template
        @variables = variables
      end

      def perform
        @variables.reduce(@template.dup) do |text, (placeholder, value)|
          next text unless text.include?(placeholder)

          resolved = value.respond_to?(:call) ? value.call : value
          text.gsub(placeholder) { resolved.to_s }
        end
      end
    end
  end
end
