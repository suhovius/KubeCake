require 'rails_helper'

RSpec.describe 'POST /gitlab/webhooks', type: :request do
  let(:body) { { object_kind: 'merge_request', object_attributes: { action: 'merge' } }.to_json }
  let(:headers) { { 'CONTENT_TYPE' => 'application/json', 'X-Gitlab-Token' => 'secret' } }

  before { allow(Rails.application.config).to receive(:gitlab_webhook_secret_token).and_return('secret') }

  it 'rejects a missing token' do
    post '/gitlab/webhooks', params: body, headers: headers.except('X-Gitlab-Token')
    expect(response).to have_http_status(:unauthorized)
  end

  it 'rejects a wrong token' do
    post '/gitlab/webhooks', params: body, headers: headers.merge('X-Gitlab-Token' => 'nope')
    expect(response).to have_http_status(:unauthorized)
  end

  it 'rejects everything when no secret is configured' do
    allow(Rails.application.config).to receive(:gitlab_webhook_secret_token).and_return(nil)
    post '/gitlab/webhooks', params: body, headers: headers.merge('X-Gitlab-Token' => '')
    expect(response).to have_http_status(:unauthorized)
  end

  it 'answers 200 for events we do not handle' do
    post '/gitlab/webhooks', params: body, headers: headers
    expect(response).to have_http_status(:ok)
  end

  it 'answers 400 on broken JSON' do
    post '/gitlab/webhooks', params: '{oops', headers: headers
    expect(response).to have_http_status(:bad_request)
  end

  it 'hands a valid MR event to the processor' do
    processor = instance_double(Gitlab::Webhooks::Processor, perform: true)
    allow(Gitlab::Webhooks::Processor).to receive(:new).and_return(processor)
    post '/gitlab/webhooks', params: body, headers: headers
    expect(processor).to have_received(:perform)
  end
end
