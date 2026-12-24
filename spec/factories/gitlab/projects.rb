FactoryBot.define do
  factory :gitlab_project, class: 'Gitlab::Project' do
    sequence(:external_id) { |n| (1000 + n).to_s }
    base_url { 'https://gitlab.example.com' }
    sequence(:name) { |n| "project-#{n}" }
    path_with_namespace { "group/#{name}" }
    web_url { "#{base_url}/#{path_with_namespace}" }
  end
end
