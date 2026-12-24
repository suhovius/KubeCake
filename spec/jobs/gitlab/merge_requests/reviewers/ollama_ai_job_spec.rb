require 'rails_helper'

RSpec.describe Gitlab::MergeRequests::Reviewers::OllamaAIJob do
  let!(:project) { create(:gitlab_project, base_url: 'https://gitlab.example.com/gitlab', external_id: '55') }
  let(:prompt) do
    create(:ai_code_review_prompt, key: 'k1', title: 'P1', category: 'practical', template: '<diff_text>')
  end
  let(:reviewer) { instance_double(Gitlab::MergeRequests::Reviewers::OllamaAI, perform: true) }

  before do
    project.ai_code_review_prompts << prompt
    allow(Rails.application.config).to receive(:gitlab_access_token).and_return('glpat-x')
    allow(Gitlab::MergeRequests::Reviewers::OllamaAI).to receive(:new).and_return(reviewer)
  end

  def run(**overrides)
    described_class.new.perform(**{ 'project_id' => project.id, 'merge_request_iid' => 7 }.merge(overrides))
  end

  it 'reviews with every configured prompt, using the external project id and the iid' do
    run

    expect(Gitlab::MergeRequests::Reviewers::OllamaAI).to have_received(:new)
      .with(hash_including(project_id: '55', merge_request_iid: 7, prompt: prompt))
    expect(prompt.reload.reviews_count).to eq(1)
  end

  it 'builds the client for the project instance' do
    allow(Gitlab::Client).to receive(:new).and_call_original

    run

    expect(Gitlab::Client).to have_received(:new)
      .with(base_url: 'https://gitlab.example.com/gitlab', access_token: 'glpat-x')
  end

  it 'does nothing for a disabled project' do
    project.update!(enabled: false)

    run

    expect(Gitlab::MergeRequests::Reviewers::OllamaAI).not_to have_received(:new)
  end

  it 'does nothing when the project was deleted meanwhile' do
    expect { run('project_id' => 0) }.not_to raise_error
  end
end
