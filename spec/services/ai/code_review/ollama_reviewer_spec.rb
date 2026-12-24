require 'rails_helper'

RSpec.describe AI::CodeReview::OllamaReviewer do
  let(:klass) do
    Class.new do
      include AI::CodeReview::OllamaReviewer
      def initialize(prompt) = @prompt = prompt
      def pull_request_title = 'T'
      def pull_request_description = 'D'
      def commit_messages = 'C'
      def diff_text = '-a \\1 <commit_messages>'
    end
  end
  let(:prompt) { Struct.new(:template, :title).new("<pull_request_title>|<diff_text>|<commit_messages>", 'P') }

  it 'fills placeholders literally, in one pass, without mutating the template' do
    result = klass.new(prompt).send(:prepare_prompt)
    expect(result).to eq('T|-a \\1 <commit_messages>|C')
    expect(prompt.template).to eq('<pull_request_title>|<diff_text>|<commit_messages>')
  end
end
