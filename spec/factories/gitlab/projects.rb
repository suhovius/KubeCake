FactoryBot.define do
  factory :gitlab_project, class: 'Gitlab::Project' do
    base_url { 'https://gitlab.example.com' }
    sequence(:external_id) { |n| (1000 + n).to_s }
    sequence(:path_with_namespace) { |n| "group/project-#{n}" }
    enabled { true }
  end
end
