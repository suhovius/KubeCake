class CreateGitlabProjects < ActiveRecord::Migration[7.1]
  def change
    create_table :gitlab_projects do |t|
      # Project ids are unique only within a GitLab instance, so self-hosted
      # instances are told apart by base_url (scheme://host[:port][/relative_url_root])
      t.string :base_url, null: false
      t.string :external_id, null: false
      t.string :path_with_namespace, null: false
      t.string :web_url
      t.boolean :enabled, null: false, default: true

      t.timestamps
    end

    add_index :gitlab_projects, %i[base_url external_id], unique: true
  end
end
