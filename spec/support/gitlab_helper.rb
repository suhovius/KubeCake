module GitlabHelper
  # Builds a "Merge Request Hook" payload close to what GitLab sends.
  # `id` values are deliberately different from `iid` to catch mix-ups.
  def gitlab_mr_payload(project:, action: 'open', state: 'opened', iid: 7, oldrev: nil,
                        sha: 'a' * 40, updated_at: '2026-12-24 10:00:00 UTC')
    {
      object_kind: 'merge_request',
      event_type: 'merge_request',
      project: {
        id: project.external_id.to_i,
        path_with_namespace: project.path_with_namespace,
        web_url: "#{project.base_url}/#{project.path_with_namespace}"
      },
      object_attributes: {
        id: 987_654,
        iid: iid,
        action: action,
        state: state,
        oldrev: oldrev,
        updated_at: updated_at,
        last_commit: { id: sha }
      }.compact
    }
  end
end

RSpec.configure { |config| config.include GitlabHelper }
