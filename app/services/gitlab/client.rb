# Minimal GitLab REST API v4 client built on the shared BaseApi::Request.
# Works with gitlab.com and self-hosted instances (including ones served from
# a relative url root such as https://example.com/gitlab).
#
# Merge requests are addressed by their project-scoped `iid` (the number shown
# in the UI), never by their instance-wide `id`.
module Gitlab
  class Client
    PER_PAGE = 100
    MAX_PAGES = 50 # hard stop against runaway pagination
    MAX_NOTE_LENGTH = 1_000_000 # GitLab note body limit

    def initialize(base_url:, access_token:)
      uri = URI.parse(base_url)
      @api_prefix = "#{uri.path.chomp('/')}/api/v4"
      @request = ::BaseApi::Request.new(
        base_url: base_url, # BaseApi strips the path, so the prefix is added per request
        headers: { 'PRIVATE-TOKEN' => access_token.to_s, 'Accept' => 'application/json' },
        options: { supported_content_types: ['application/json'] }
      )
    end

    def merge_request(project_id, iid)
      get("/projects/#{project_id}/merge_requests/#{iid}")
    end

    def merge_request_commits(project_id, iid, max_pages: MAX_PAGES)
      paginate("/projects/#{project_id}/merge_requests/#{iid}/commits", max_pages:)
    end

    # Yields each page (Array) of diffs lazily so callers can stop early on huge
    # merge requests. Falls back to the legacy non-paginated /changes endpoint
    # on instances that do not have /diffs yet.
    def each_merge_request_diffs_page(project_id, iid, &block)
      paginate("/projects/#{project_id}/merge_requests/#{iid}/diffs", &block)
    rescue ::BaseApi::Errors::Response => e
      raise unless e.status == 404

      yield get("/projects/#{project_id}/merge_requests/#{iid}/changes").fetch('changes', [])
    end

    def create_merge_request_note(project_id, iid, body)
      post("/projects/#{project_id}/merge_requests/#{iid}/notes", body: body.to_s.first(MAX_NOTE_LENGTH))
    end

    private

    def get(path, params = {})
      @request.run_request(verb: :get, path: "#{@api_prefix}#{path}", data: params)
    end

    def post(path, payload)
      @request.run_request(verb: :post, path: "#{@api_prefix}#{path}", data: payload)
    end

    # Follows the X-Next-Page header. Collects all pages unless a block is given.
    def paginate(path, max_pages: MAX_PAGES)
      collected = []
      page = 1

      max_pages.times do
        items = get(path, per_page: PER_PAGE, page: page)
        block_given? ? yield(items) : collected.concat(items)

        page = @request.response.headers['x-next-page'].to_s
        break if page.empty?
      end

      collected
    end
  end
end
