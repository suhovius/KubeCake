require 'rails_helper'

RSpec.describe Gitlab::Project, type: :model do
  describe 'validations' do
    subject { build(:gitlab_project) }

    it { is_expected.to be_valid }
    it { is_expected.to validate_presence_of(:external_id) }
    it { is_expected.to validate_presence_of(:path_with_namespace) }

    it 'rejects a duplicate project id on the same instance' do
      existing = create(:gitlab_project)

      expect(build(:gitlab_project, external_id: existing.external_id, base_url: existing.base_url)).not_to be_valid
    end

    it 'allows the same project id on a different GitLab instance' do
      create(:gitlab_project, external_id: '5', base_url: 'https://a.example.com')

      expect(build(:gitlab_project, external_id: '5', base_url: 'https://b.example.com')).to be_valid
    end
  end

  describe 'base_url' do
    it 'strips a trailing slash' do
      expect(create(:gitlab_project, base_url: 'https://gitlab.example.com/').base_url)
        .to eq('https://gitlab.example.com')
    end

    it 'defaults to the configured instance' do
      expect(create(:gitlab_project, base_url: nil).base_url).to eq(Rails.application.config.gitlab_base_url)
    end
  end

  describe '.find_for' do
    let!(:project) { create(:gitlab_project, base_url: 'https://gitlab.example.com/gitlab', external_id: '42') }

    it 'finds by instance and numeric id' do
      expect(described_class.find_for(base_url: 'https://gitlab.example.com/gitlab/', external_id: 42)).to eq(project)
    end

    it 'does not match another instance' do
      expect(described_class.find_for(base_url: 'https://other.example.com', external_id: 42)).to be_nil
    end
  end
end
