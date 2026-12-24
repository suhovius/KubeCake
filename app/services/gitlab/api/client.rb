module Gitlab
  module Api
    # Thin GitLab REST v4 client on top of BaseApi::Request.
    # All merge request endpoints use the project's numeric `id` and the MR's `iid`
    # (the per-project number shown in the UI) - never the global MR `id`.
    class Client
      COMMITS_PER_PAGE = 100

      def initialize(base_url:, token:)
        uri = URI.parse(base_url.to_s.chomp('/'))
        @path_prefix = "#{uri.path}/api/v4" # keeps relative URL root of self-hosted installs
        @request = ::BaseApi::Request.new(
          base_url: base_url,
          headers: {
            'PRIVATE-TOKEN' => token.to_s,
            'Content-Type' => 'application/json',
            'Accept' => 'application/json'
          },
          options: { supported_content_types: ['application/json'] }
        )
      end

      def merge_request(project_id, iid)
        get("projects/#{project_id}/merge_requests/#{iid}")
      end

      # First page only (up to 100 commits) - enough context for a prompt.
      def merge_request_commits(project_id, iid)
        get("projects/#{project_id}/merge_requests/#{iid}/commits", per_page: COMMITS_PER_PAGE)
      end

      # Returns the MR hash; `changes` is an array of file diffs, `overflow` is true when GitLab truncated it.
      def merge_request_changes(project_id, iid)
        get("projects/#{project_id}/merge_requests/#{iid}/changes")
      end

      def add_note(project_id, iid, body)
        @request.run_request(
          verb: :post,
          path: "#{@path_prefix}/projects/#{project_id}/merge_requests/#{iid}/notes",
          data: { body: body }
        )
      end

      private

      def get(path, params = {})
        @request.run_request(verb: :get, path: "#{@path_prefix}/#{path}", data: params)
      end
    end
  end
end
