ActiveAdmin.register Gitlab::Project do
  menu label: 'Projects',
       parent: 'Gitlab',
       priority: 1

  permit_params :base_url, :external_id, :path_with_namespace, :web_url, :enabled,
                ai_code_review_prompt_ids: []

  filter :base_url
  filter :external_id, as: :string, label: 'External ID'
  filter :path_with_namespace
  filter :enabled
  filter :created_at
  filter :updated_at

  form do |f|
    f.inputs 'Gitlab Project' do
      f.input :base_url,
              hint: "GitLab instance url, e.g. https://gitlab.com or https://gitlab.example.com (default #{Rails.application.config.gitlab_base_url})"
      f.input :external_id, label: 'Project ID', hint: 'Numeric project id from the project settings page'
      f.input :path_with_namespace, hint: 'group/subgroup/project'
      f.input :web_url
      f.input :enabled
      f.input :ai_code_review_prompt_ids,
              label: 'AI Code Review Prompts',
              as: :select,
              multiple: true,
              collection: AI::CodeReview::Prompt.all.map { |prompt| [emojify_unicode(prompt.title), prompt.id] },
              include_blank: false
    end
    f.actions
  end

  show do |project|
    attributes_table do
      row :id
      row :base_url
      row('External ID') { project.external_id }
      row(:path_with_namespace) do
        link_to(
          project.path_with_namespace,
          [project.base_url, project.path_with_namespace].join('/'),
          target: :_blank
        )
      end
      row :enabled
      row :created_at
      row :updated_at
    end

    panel 'Prompts' do
      reorderable_table_for project.project_ai_code_review_prompts.preload(:prompt) do
        column(:id) { |item| item.prompt.id }
        column(:title) { |item| emojify_unicode(item.prompt.title) }
        column(:key) { |item| item.prompt.key }
        column(:category) { |item| item.prompt.category }
        column(:template) { |item| item.prompt.template.truncate(100) }
        column(:actions) do |item|
          span link_to 'Show', admin_ai_code_review_prompt_path(item.prompt)
        end
      end
    end
  end

  index do
    column :id
    column :base_url
    column('External ID') { |project| project.external_id }
    column(:path_with_namespace) do |project|
      link_to(
        project.path_with_namespace,
        [project.base_url, project.path_with_namespace].join('/'),
        target: :_blank
      )
    end
    column :enabled
    column :created_at
    actions
  end
end
