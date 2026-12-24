require 'rails_helper'

RSpec.describe Gitlab::Webhooks::Handlers::MergeRequest::Changed do
  include ActiveJob::TestHelper

  let!(:project) { create(:gitlab_project) }
  let(:payload) { gitlab_mr_payload(project:) }

  around do |example|
    original = ActiveJob::Base.queue_adapter
    ActiveJob::Base.queue_adapter = :test
    example.run
    ActiveJob::Base.queue_adapter = original
  end

  def handle(data = payload)
    described_class.new(params: data.deep_stringify_keys.with_indifferent_access, header_attrs: {}).perform
  end

  let(:job) { Gitlab::MergeRequests::Reviewers::OllamaAIJob }

  it 'enqueues a review using the MR iid (not the global id)' do
    expect { handle }.to have_enqueued_job(job).with('project_id' => project.id, 'merge_request_iid' => 7)
  end

  %w[open reopen].each do |action|
    it "reviews #{action} events" do
      expect { handle(gitlab_mr_payload(project:, action:)) }.to have_enqueued_job(job)
    end
  end

  describe 'update events' do
    it 'reviews updates that pushed new commits (oldrev present)' do
      expect { handle(gitlab_mr_payload(project:, action: 'update', oldrev: 'b' * 40)) }
        .to have_enqueued_job(job)
    end

    it 'ignores updates without code changes (title, labels, ...)' do
      expect { handle(gitlab_mr_payload(project:, action: 'update')) }.not_to have_enqueued_job(job)
    end
  end

  %w[close merge approved].each do |action|
    it "ignores #{action} events" do
      expect { handle(gitlab_mr_payload(project:, action:)) }.not_to have_enqueued_job(job)
    end
  end

  it 'ignores merge requests that are not opened' do
    expect { handle(gitlab_mr_payload(project:, state: 'merged')) }.not_to have_enqueued_job(job)
  end

  describe 'repeated deliveries' do
    it 'enqueues only once for an identical payload' do
      expect { 3.times { handle } }.to have_enqueued_job(job).exactly(:once)
      expect(Gitlab::MergeRequestReviewRequest.count).to eq(1)
    end

    it 'reviews again after a new push' do
      handle(gitlab_mr_payload(project:, action: 'update', oldrev: 'b' * 40, sha: 'c' * 40, updated_at: '2026-12-24 11:00:00 UTC'))

      expect { handle(gitlab_mr_payload(project:, action: 'update', oldrev: 'c' * 40, sha: 'd' * 40, updated_at: '2026-12-24 12:00:00 UTC')) }
        .to have_enqueued_job(job)
    end

    it 'reviews again after the MR is reopened' do
      handle

      expect { handle(gitlab_mr_payload(project:, action: 'reopen', updated_at: '2026-12-24 13:00:00 UTC')) }
        .to have_enqueued_job(job)
    end

    it 'releases the claim when enqueueing fails so a redelivery can retry' do
      allow(job).to receive(:perform_later).and_raise(RuntimeError, 'redis down')

      expect { handle }.to raise_error('redis down')
      expect(Gitlab::MergeRequestReviewRequest.count).to eq(0)
    end
  end

  describe 'project lookup' do
    it 'ignores unregistered projects' do
      other = build(:gitlab_project, external_id: '999999')

      expect { handle(gitlab_mr_payload(project: other)) }.not_to have_enqueued_job(job)
    end

    it 'ignores disabled projects' do
      project.update!(enabled: false)

      expect { handle }.not_to have_enqueued_job(job)
    end

    it 'does not confuse the same project id on another instance' do
      other = build(:gitlab_project, external_id: project.external_id, base_url: 'https://other.example.com')

      expect { handle(gitlab_mr_payload(project: other)) }.not_to have_enqueued_job(job)
    end

    context 'with a self-hosted instance under a relative url root' do
      let!(:project) { create(:gitlab_project, base_url: 'https://example.com/gitlab', path_with_namespace: 'team/app') }

      it 'derives the instance url from web_url' do
        expect { handle }.to have_enqueued_job(job)
      end
    end

    it 'ignores payloads whose web_url does not match path_with_namespace' do
      data = payload.deep_dup
      data[:project][:web_url] = 'https://gitlab.example.com/somewhere/else'

      expect { handle(data) }.not_to have_enqueued_job(job)
    end
  end
end
