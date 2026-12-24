class CreateGitlabProjects < ActiveRecord::Migration[7.1]
  def change
    create_table :gitlab_projects do |t|
      t.string :external_id, null: false # numeric project id (NOT the merge request iid)
      t.string :base_url, null: false    # instance root, supports self-hosted
      t.string :path_with_namespace, null: false
      t.string :name, null: false
      t.string :web_url

      t.timestamps
    end

    add_index :gitlab_projects, %i[base_url external_id], unique: true
  end
end
