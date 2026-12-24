require 'rails_helper'

RSpec.describe Gitlab::Webhooks::Processor do
  include ActiveJob::TestHelper

  let!(:project) { create(:gitlab_project, external_id: '42', base_url: 'https://gitlab.example.com') }
  let(:action) { 'open' }
  let(:extra) { {} }
  let(:payload) do
    {
      object_kind: 'merge_request',
      project: { id: 42, web_url: 'https://gitlab.example.com/group/proj' },
      object_attributes: {
        id: 99_999, iid: 7, action:, state: 'opened', last_commit: { id: 'abc123' }
      }.merge(extra)
    }.with_indifferent_access
  end
  let(:job) { Gitlab::MergeRequests::Reviewers::OllamaAIJob }

  def deliver
    described_class.new(params: payload, header_attrs: {}).perform
  end

  before do
    ActiveJob::Base.queue_adapter = :test
    REDIS_CURRENT.scan_each(match: 'gitlab:mr_review:*') { |k| REDIS_CURRENT.del(k) }
  end

  it 'enqueues a review with project db id and iid (not the global id)' do
    expect { deliver }.to have_enqueued_job(job).with('project_db_id' => project.id, 'iid' => 7)
  end

  it 'ignores a repeated delivery of the same event' do
    deliver
    expect { deliver }.not_to have_enqueued_job(job)
  end

  context 'reopen' do
    let(:action) { 'reopen' }
    it { expect { deliver }.to have_enqueued_job(job) }
  end

  context 'update without new commits (title edit)' do
    let(:action) { 'update' }
    let(:extra) { { oldrev: nil } }
    it { expect { deliver }.not_to have_enqueued_job(job) }
  end

  context 'update with pushed commits' do
    let(:action) { 'update' }
    let(:extra) { { oldrev: 'def456' } }
    it { expect { deliver }.to have_enqueued_job(job) }
  end

  context 'update on a closed MR' do
    let(:action) { 'update' }
    let(:extra) { { oldrev: 'def456', state: 'closed' } }
    it { expect { deliver }.not_to have_enqueued_job(job) }
  end

  context 'project from another instance with same id' do
    before { payload[:project][:web_url] = 'https://other.gitlab.io/group/proj' }
    it { expect { deliver }.not_to have_enqueued_job(job) }
  end

  context 'unsupported action' do
    let(:action) { 'merge' }
    it { expect { deliver }.to raise_error(described_class::UnknownWebhookError) }
  end
end
