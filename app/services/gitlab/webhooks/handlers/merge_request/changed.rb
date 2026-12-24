# https://docs.gitlab.com/user/project/integrations/webhook_events/#merge-request-events
module Gitlab
  module Webhooks
    module Handlers
      module MergeRequest
        class Changed
          DEDUP_TTL = 1.day.to_i

          def initialize(params:, header_attrs:)
            @params = params
            @header_attrs = header_attrs
          end

          def perform
            return unless reviewable?
            return unless project
            return unless first_delivery?

            ::Gitlab::MergeRequests::Reviewers::OllamaAIJob.perform_later(
              'project_db_id' => project.id, 'iid' => iid
            )
          end

          private

          def attrs
            @params[:object_attributes] || {}
          end

          def action
            attrs[:action]
          end

          # MR number inside the project; the global `id` is not usable in API paths.
          def iid
            attrs[:iid]
          end

          def head_sha
            attrs.dig(:last_commit, :id)
          end

          def reviewable?
            return false if iid.blank? || attrs[:state] != 'opened'

            case action
            when 'open', 'reopen'
              true
            when 'update'
              # `oldrev` is present only when new commits were pushed. Title/description/label/
              # assignee edits send `update` without it and must not trigger a review.
              attrs[:oldrev].present?
            else
              false
            end
          end

          def project
            @project ||= ::Gitlab::Project.find_for_webhook(
              external_id: @params.dig(:project, :id),
              web_url: @params.dig(:project, :web_url)
            )
          end

          # GitLab retries failed deliveries and users can re-send them: the same
          # (project, iid, action, head sha) must enqueue only one review.
          def first_delivery?
            key = ['gitlab', 'mr_review', project.id, iid, action, head_sha || attrs[:updated_at]].join(':')
            REDIS_CURRENT.set(key, 1, nx: true, ex: DEDUP_TTL) ? true : false
          end
        end
      end
    end
  end
end
