require 'rails_helper'

RSpec.describe Gitlab::Client do
  let(:base_url) { 'https://gitlab.example.com' }
  let(:client) { described_class.new(base_url:, access_token: 'glpat-secret') }
  let(:json_headers) { { 'Content-Type' => 'application/json' } }

  def stub_page(url, body, next_page: nil)
    stub_request(:get, url).to_return(
      status: 200, body: body.to_json,
      headers: json_headers.merge(next_page ? { 'X-Next-Page' => next_page.to_s } : {})
    )
  end

  it 'authenticates with the PRIVATE-TOKEN header and addresses the MR by iid' do
    stub = stub_request(:get, "#{base_url}/api/v4/projects/5/merge_requests/7")
           .with(headers: { 'PRIVATE-TOKEN' => 'glpat-secret' })
           .to_return(status: 200, body: { title: 'T' }.to_json, headers: json_headers)

    expect(client.merge_request(5, 7)).to eq('title' => 'T')
    expect(stub).to have_been_requested
  end

  context 'with a self-hosted instance under a relative url root' do
    let(:base_url) { 'https://example.com/gitlab' }

    it 'keeps the relative url root in the api path' do
      stub = stub_request(:get, 'https://example.com/gitlab/api/v4/projects/5/merge_requests/7')
             .to_return(status: 200, body: {}.to_json, headers: json_headers)

      client.merge_request(5, 7)

      expect(stub).to have_been_requested
    end
  end

  describe '#merge_request_commits' do
    it 'follows X-Next-Page across pages' do
      stub_page("#{base_url}/api/v4/projects/5/merge_requests/7/commits?page=1&per_page=100", [{ id: 1 }], next_page: 2)
      stub_page("#{base_url}/api/v4/projects/5/merge_requests/7/commits?page=2&per_page=100", [{ id: 2 }])

      expect(client.merge_request_commits(5, 7)).to eq([{ 'id' => 1 }, { 'id' => 2 }])
    end
  end

  describe '#each_merge_request_diffs_page' do
    it 'stops requesting pages when the caller stops early (via break)' do
      stub_page("#{base_url}/api/v4/projects/5/merge_requests/7/diffs?page=1&per_page=100", [{ new_path: 'a' }], next_page: 2)
      page2 = stub_page("#{base_url}/api/v4/projects/5/merge_requests/7/diffs?page=2&per_page=100", [{ new_path: 'b' }])

      pages = []
      client.each_merge_request_diffs_page(5, 7) { |items| pages << items }

      expect(pages.size).to eq(2)
      expect(page2).to have_been_requested
    end

    it 'falls back to /changes when /diffs is not available (older instances)' do
      stub_request(:get, %r{/merge_requests/7/diffs}).to_return(status: 404, body: '{}', headers: json_headers)
      stub_request(:get, "#{base_url}/api/v4/projects/5/merge_requests/7/changes")
        .to_return(status: 200, body: { changes: [{ new_path: 'a' }] }.to_json, headers: json_headers)

      pages = []
      client.each_merge_request_diffs_page(5, 7) { |items| pages << items }

      expect(pages).to eq([[{ 'new_path' => 'a' }]])
    end

    it 're-raises other API errors' do
      stub_request(:get, %r{/diffs}).to_return(status: 500, body: '{}', headers: json_headers)

      expect { client.each_merge_request_diffs_page(5, 7) { |_| } }.to raise_error(BaseApi::Errors::Response)
    end
  end

  describe '#create_merge_request_note' do
    it 'posts the body to the notes endpoint' do
      stub = stub_request(:post, "#{base_url}/api/v4/projects/5/merge_requests/7/notes")
             .with(body: { body: 'hello' }.to_json)
             .to_return(status: 201, body: {}.to_json, headers: json_headers)

      client.create_merge_request_note(5, 7, 'hello')

      expect(stub).to have_been_requested
    end

    it 'truncates bodies above the GitLab note limit' do
      stub = stub_request(:post, %r{/notes}).with { |req|
        JSON.parse(req.body)['body'].length == described_class::MAX_NOTE_LENGTH
      }.to_return(status: 201, body: {}.to_json, headers: json_headers)

      client.create_merge_request_note(5, 7, 'x' * (described_class::MAX_NOTE_LENGTH + 10))

      expect(stub).to have_been_requested
    end
  end
end
