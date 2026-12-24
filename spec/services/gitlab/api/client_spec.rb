require 'rails_helper'

RSpec.describe Gitlab::Api::Client do
  let(:client) { described_class.new(base_url: 'https://gl.example.com/sub', token: 'tok') }
  let(:json) { { 'Content-Type' => 'application/json' } }

  it 'uses iid in path, token header and keeps the relative URL root' do
    stub = stub_request(:get, 'https://gl.example.com/sub/api/v4/projects/5/merge_requests/3')
           .with(headers: { 'PRIVATE-TOKEN' => 'tok' })
           .to_return(status: 200, body: { title: 'x' }.to_json, headers: json)
    expect(client.merge_request(5, 3)).to eq('title' => 'x')
    expect(stub).to have_been_requested
  end

  it 'requests up to 100 commits' do
    stub_request(:get, 'https://gl.example.com/sub/api/v4/projects/5/merge_requests/3/commits')
      .with(query: { per_page: 100 }).to_return(status: 200, body: '[]', headers: json)
    expect(client.merge_request_commits(5, 3)).to eq([])
  end

  it 'posts a note as JSON' do
    stub = stub_request(:post, 'https://gl.example.com/sub/api/v4/projects/5/merge_requests/3/notes')
           .with(body: { body: 'hi' }.to_json)
           .to_return(status: 201, body: '{}', headers: json)
    client.add_note(5, 3, 'hi')
    expect(stub).to have_been_requested
  end

  it 'raises on API errors' do
    stub_request(:get, %r{/merge_requests/3\z}).to_return(status: 401, body: '{}', headers: json)
    expect { client.merge_request(5, 3) }.to raise_error(BaseApi::Errors::Response)
  end
end
