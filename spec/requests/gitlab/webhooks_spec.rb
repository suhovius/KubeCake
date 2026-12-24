require 'rails_helper'

RSpec.describe 'POST /gitlab/webhooks', type: :request do
  let!(:project) { create(:gitlab_project) }
  let(:secret) { 'gitlab-secret' }
  let(:body) { gitlab_mr_payload(project:).to_json }
  let(:headers) do
    { 'CONTENT_TYPE' => 'application/json', 'X-Gitlab-Token' => secret, 'X-Gitlab-Event' => 'Merge Request Hook' }
  end

  around do |example|
    original = ActiveJob::Base.queue_adapter
    ActiveJob::Base.queue_adapter = :test
    example.run
    ActiveJob::Base.queue_adapter = original
  end

  before { allow(Rails.application.config).to receive(:gitlab_webhook_secret_token).and_return(secret) }

  def post_hook(payload = body, hdrs = headers)
    post '/gitlab/webhooks', params: payload, headers: hdrs
  end

  it 'accepts a valid delivery and enqueues the review' do
    expect { post_hook }.to have_enqueued_job(Gitlab::MergeRequests::Reviewers::OllamaAIJob)
    expect(response).to have_http_status(:ok)
  end

  it 'acknowledges a redelivery without enqueuing twice' do
    expect { 2.times { post_hook } }.to have_enqueued_job(Gitlab::MergeRequests::Reviewers::OllamaAIJob).once
    expect(response).to have_http_status(:ok)
  end

  it 'rejects a wrong token' do
    expect { post_hook(body, headers.merge('X-Gitlab-Token' => 'nope')) }
      .not_to have_enqueued_job(Gitlab::MergeRequests::Reviewers::OllamaAIJob)
    expect(response).to have_http_status(:unauthorized)
  end

  it 'rejects a missing token' do
    post_hook(body, headers.except('X-Gitlab-Token'))

    expect(response).to have_http_status(:unauthorized)
  end

  it 'rejects everything when no secret is configured, even an empty token' do
    allow(Rails.application.config).to receive(:gitlab_webhook_secret_token).and_return(nil)

    post_hook(body, headers.except('X-Gitlab-Token'))

    expect(response).to have_http_status(:unauthorized)
  end

  it 'answers 200 to unknown events so GitLab does not disable the hook' do
    post_hook({ object_kind: 'push' }.to_json)

    expect(response).to have_http_status(:ok)
  end

  it 'answers 400 to malformed JSON' do
    post_hook('{not json')

    expect(response).to have_http_status(:bad_request)
  end

  it 'does not touch GitHub webhook handling' do
    expect(Rails.application.routes.recognize_path('/github/webhooks', method: :post))
      .to include(controller: 'github/webhooks')
  end
end
