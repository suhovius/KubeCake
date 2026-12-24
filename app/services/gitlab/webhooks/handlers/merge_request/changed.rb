# INFO: Read more here
# https://docs.gitlab.com/ee/user/project/integrations/webhook_events.html#merge-request-events
module Gitlab
  module Webhooks
    module Handlers
      module MergeRequest
        class Changed < Base
          def perform
            return unless reviewable?

            project = find_project
            return if project.nil? || !project.enabled?

            request = claim(project)
            return if request.nil? # repeated delivery

            enqueue(project, request)
          end

          private

          # `update` fires for title/label/assignee edits too. GitLab adds
          # `oldrev` to object_attributes only when new commits were pushed, so
          # it is used to ignore updates without code changes.
          def reviewable?
            return false unless attributes[:state] == 'opened'

            case attributes[:action]
            when 'open', 'reopen' then true
            when 'update' then attributes[:oldrev].present?
            else false
            end
          end

          def attributes
            @params[:object_attributes] || {}
          end

          def project_data
            @params[:project] || {}
          end

          # The instance base url is derived from web_url, which works for
          # self-hosted instances and relative url roots. It is only used to
          # look up an already registered project, never to make requests.
          def base_url
            web_url = project_data[:web_url].to_s
            path = project_data[:path_with_namespace].to_s
            return nil if web_url.empty? || path.empty? || !web_url.end_with?("/#{path}")

            ::Gitlab::Project.normalize(web_url.delete_suffix("/#{path}"))
          end

          def find_project
            return nil if base_url.nil? || project_data[:id].blank?

            ::Gitlab::Project.find_for(base_url:, external_id: project_data[:id])
          end

          # `iid` is the per-project number used in the UI and the API,
          # `id` is instance-wide and must not be used for API calls.
          def merge_request_iid
            attributes[:iid]
          end

          def head_sha
            attributes.dig(:last_commit, :id)
          end

          # Identical payloads (webhook retries) give an identical fingerprint;
          # a reopen or a new push changes updated_at / head sha and gets a new one.
          def fingerprint
            Digest::SHA256.hexdigest(
              [merge_request_iid, head_sha, attributes[:action], attributes[:updated_at]].join(':')
            )
          end

          def claim(project)
            project.merge_request_review_requests.create!(
              merge_request_iid:, head_sha:, action: attributes[:action], fingerprint:
            )
          rescue ::ActiveRecord::RecordNotUnique
            nil
          end

          def enqueue(project, request)
            opts = { project_id: project.id, merge_request_iid: }.stringify_keys
            ::Gitlab::MergeRequests::Reviewers::OllamaAIJob.perform_later(**opts)
          rescue StandardError
            request.destroy # let a redelivery try again if enqueueing failed
            raise
          end
        end
      end
    end
  end
end
