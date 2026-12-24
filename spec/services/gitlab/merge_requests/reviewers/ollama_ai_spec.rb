require 'rails_helper'

RSpec.describe Gitlab::MergeRequests::Reviewers::OllamaAI do
  let(:client) { double('Gitlab::Api::Client') }
  let(:prompt) do
    double('Prompt', title: 'Pirate',
           template: '<pull_request_title>/<pull_request_description>/<commit_messages>/<diff_text>')
  end
  let(:ollama) { double('Ollama', generate: [{ 'response' => 'LGTM' }]) }
  let(:mr) do
    {
      'title' => 'Fix', 'description' => 'Desc', 'overflow' => false,
      'changes' => [
        { 'new_path' => 'a.rb', 'diff' => '+a' },
        { 'new_path' => 'big.rb', 'diff' => '', 'too_large' => true }
      ]
    }
  end

  subject(:reviewer) { described_class.new(client:, project_id: 5, iid: 3, prompt:) }

  before do
    allow(client).to receive(:merge_request_changes).with(5, 3).and_return(mr)
    allow(client).to receive(:merge_request_commits).with(5, 3)
      .and_return([{ 'author_name' => 'Ann', 'message' => 'Fix bug' }])
    allow(client).to receive(:add_note)
    allow(Ollama).to receive(:new).and_return(ollama)
  end

  it 'builds the prompt from MR data and posts the answer as a note' do
    reviewer.perform

    expect(ollama).to have_received(:generate) do |args|
      expect(args[:prompt]).to eq(
        "Fix/Desc/Author: Ann\nCommit message text: Fix bug/" \
        "a.rb\n+a\nbig.rb\n[diff not included: file is too large]\n"
      )
    end
    expect(client).to have_received(:add_note).with(5, 3, "**Reviewer:** Pirate\n\n\nLGTM")
  end

  it 'flags GitLab overflow' do
    mr['overflow'] = true
    expect(reviewer.send(:diff_text)).to include('GitLab truncated this diff')
  end
end
