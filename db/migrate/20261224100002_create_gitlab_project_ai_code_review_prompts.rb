class CreateGitlabProjectAICodeReviewPrompts < ActiveRecord::Migration[7.1]
  def change
    create_table :gitlab_project_ai_code_review_prompts do |t|
      t.references :project, null: false, foreign_key: { to_table: :gitlab_projects }, index: false
      t.references :prompt, null: false, foreign_key: { to_table: :ai_code_review_prompts }
      t.integer :position, default: 0

      t.timestamps
    end

    add_index :gitlab_project_ai_code_review_prompts, %i[project_id prompt_id],
              unique: true, name: 'idx_gitlab_project_prompts_on_project_and_prompt'
  end
end
