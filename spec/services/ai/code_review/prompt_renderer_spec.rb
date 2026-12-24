require 'rails_helper'

RSpec.describe AI::CodeReview::PromptRenderer do
  it 'replaces placeholders without mutating the template' do
    template = 'T: <title> D: <diff_text>'.freeze

    result = described_class.new(template:, variables: { '<title>' => 'Hi', '<diff_text>' => 'diff' }).perform

    expect(result).to eq('T: Hi D: diff')
  end

  it 'inserts values literally, even with backslash sequences' do
    result = described_class.new(template: '<diff_text>', variables: { '<diff_text>' => 'a \\1 \\0 b' }).perform

    expect(result).to eq('a \\1 \\0 b')
  end

  it 'only evaluates lazy values for placeholders present in the template' do
    unused = -> { raise 'must not be called' }

    result = described_class.new(
      template: '<diff_text>',
      variables: { '<diff_text>' => -> { 'x' }, '<commit_messages>' => unused }
    ).perform

    expect(result).to eq('x')
  end
end
