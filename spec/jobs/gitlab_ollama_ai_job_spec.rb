require 'rails_helper'

RSpec.describe Gitlab::MergeRequests::Reviewers::OllamaAIJob do
  it 'reviews with every prompt of the project using the project external id and iid' do
    project = create(:gitlab_project, external_id: '42')
    prompt = AI::CodeReview::Prompt.create!(title: 't', key: 'k', category: 'practical', template: '<diff_text>')
    project.ai_code_review_prompts << prompt
    reviewer = instance_double(Gitlab::MergeRequests::Reviewers::OllamaAI, perform: true)
    allow(Gitlab::MergeRequests::Reviewers::OllamaAI).to receive(:new).and_return(reviewer)

    described_class.new.perform('project_db_id' => project.id, 'iid' => 7)

    expect(Gitlab::MergeRequests::Reviewers::OllamaAI).to have_received(:new)
      .with(hash_including(project_id: '42', iid: 7, prompt:))
    expect(prompt.reload.reviews_count).to eq(1)
  end
end
