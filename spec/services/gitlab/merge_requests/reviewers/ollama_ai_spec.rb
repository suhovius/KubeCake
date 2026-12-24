require 'rails_helper'

RSpec.describe Gitlab::MergeRequests::Reviewers::OllamaAI do
  let(:client) { instance_double(Gitlab::Client) }
  let(:template) { "T=<pull_request_title> D=<pull_request_description>\n<commit_messages>\n<diff_text>" }
  let(:prompt) { instance_double(AI::CodeReview::Prompt, title: 'Strict', template: template) }
  let(:max_diff_chars) { 1_000 }
  let(:commenter) { instance_double(AI::CodeReview::OllamaCommenter, perform: 'REVIEW') }
  let(:diffs) { [[{ 'new_path' => 'a.rb', 'diff' => "+1\n" }]] }

  subject(:reviewer) do
    described_class.new(client:, project_id: '55', merge_request_iid: 7, prompt:, max_diff_chars:)
  end

  before do
    allow(client).to receive(:merge_request).with('55', 7).and_return('title' => 'My MR', 'description' => 'Desc')
    allow(client).to receive(:merge_request_commits).with('55', 7)
      .and_return([{ 'author_name' => 'Alice', 'author_email' => 'a@secret.test', 'message' => 'Fix' }])
    allow(client).to receive(:each_merge_request_diffs_page) { |*, &blk| diffs.each(&blk) }
    allow(client).to receive(:create_merge_request_note)
    allow(AI::CodeReview::OllamaCommenter).to receive(:new) { |**kw|
      @prompt_text = kw[:prompt_text]
      commenter
    }
  end

  it 'fills every placeholder and posts the review on the MR iid' do
    reviewer.perform

    expect(@prompt_text).to eq("T=My MR D=Desc\nAuthor: Alice\nCommit message text: Fix\na.rb\n+1\n\n")
    expect(client).to have_received(:create_merge_request_note).with('55', 7, 'REVIEW')
  end

  it 'does not leak commit author emails to the model' do
    reviewer.perform

    expect(@prompt_text).not_to include('secret.test')
  end

  context 'with a diff larger than the budget' do
    let(:max_diff_chars) { 30 }
    let(:diffs) do
      [[{ 'new_path' => 'a.rb', 'diff' => 'x' * 10 }, { 'new_path' => 'b.rb', 'diff' => 'y' * 100 }],
       [{ 'new_path' => 'c.rb', 'diff' => 'z' }]]
    end

    it 'keeps the files that fit and states how many were omitted' do
      reviewer.perform

      expect(@prompt_text).to include('a.rb')
      expect(@prompt_text).not_to include('y' * 10)
      expect(@prompt_text).to include('2 more file(s) omitted')
    end
  end

  context 'when GitLab withholds the diff of a huge file' do
    let(:diffs) { [[{ 'new_path' => 'big.sql', 'diff' => '', 'too_large' => true }]] }

    it 'tells the model instead of sending an empty diff' do
      reviewer.perform

      expect(@prompt_text).to include("big.sql\n[diff not provided by GitLab: file is too large]")
    end
  end

  context 'when the template omits optional placeholders' do
    let(:template) { '<diff_text>' }

    it 'does not fetch commits' do
      reviewer.perform

      expect(client).not_to have_received(:merge_request_commits)
    end
  end
end
