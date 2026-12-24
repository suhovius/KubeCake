require 'rails_helper'

RSpec.describe Gitlab::Project, type: :model do
  it { is_expected.to validate_presence_of(:external_id) }
  it { is_expected.to validate_presence_of(:base_url) }

  it 'strips trailing slash from base_url' do
    project = build(:gitlab_project, base_url: 'https://gitlab.example.com/')
    project.valid?
    expect(project.base_url).to eq('https://gitlab.example.com')
    expect(project.api_base_url).to eq('https://gitlab.example.com/api/v4')
  end

  it 'allows same external_id on different instances only' do
    create(:gitlab_project, external_id: '7')
    expect(build(:gitlab_project, external_id: '7')).not_to be_valid
    expect(build(:gitlab_project, external_id: '7', base_url: 'https://gl.other.org')).to be_valid
  end

  describe '.find_for_webhook' do
    let!(:self_hosted) { create(:gitlab_project, external_id: '7', base_url: 'https://gitlab.example.com') }
    let!(:saas) { create(:gitlab_project, external_id: '7', base_url: 'https://gitlab.com') }

    it 'picks the project of the matching instance' do
      found = described_class.find_for_webhook(external_id: 7, web_url: 'https://gitlab.com/g/p')
      expect(found).to eq(saas)
    end

    it 'does not match a look-alike host' do
      expect(described_class.find_for_webhook(external_id: 7, web_url: 'https://gitlab.com.evil.io/g/p')).to be_nil
    end
  end
end
