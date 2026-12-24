ActiveAdmin.register Gitlab::Project do
  menu label: 'Projects',
       parent: 'Gitlab',
       priority: 1

  actions :index, :show, :new, :create, :edit, :update, :destroy

  permit_params :external_id, :base_url, :path_with_namespace, :name, :web_url,
                ai_code_review_prompt_ids: []

  filter :external_id, as: :string, label: 'External ID'
  filter :base_url
  filter :name, as: :string
  filter :path_with_namespace, as: :string
  filter :created_at

  form do |f|
    f.inputs 'Gitlab Project' do
      f.input :external_id, label: 'Project ID (numeric, not MR iid)'
      f.input :base_url, hint: 'Instance root, e.g. https://gitlab.com or https://gitlab.example.com'
      f.input :path_with_namespace
      f.input :name
      f.input :web_url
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
      row('External ID') { project.external_id }
      row :base_url
      row(:path_with_namespace) { link_to(project.path_with_namespace, project.web_url || '#', target: :_blank) }
      row :name
      row :created_at
      row :updated_at
    end

    panel 'Prompts' do
      reorderable_table_for project.project_ai_code_review_prompts.preload(:prompt) do
        column(:id) { |item| item.prompt.id }
        column(:title) { |item| emojify_unicode(item.prompt.title) }
        column(:key) { |item| item.prompt.key }
        column(:category) { |item| item.prompt.category }
        column(:actions) { |item| span link_to 'Show', admin_ai_code_review_prompt_path(item.prompt) }
      end
    end
  end

  index do
    column :id
    column('External ID') { |project| project.external_id }
    column :base_url
    column :path_with_namespace
    column :name
    column :created_at
    actions
  end
end
