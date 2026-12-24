module AI
  module CodeReview
    # Joins per-file diffs into one prompt text without exceeding max_chars,
    # so a huge merge/pull request cannot blow up the LLM context.
    # files: array of { path:, diff:, note: } (diff may be blank, note explains why).
    class DiffAssembler
      DEFAULT_MAX_CHARS = 60_000

      def initialize(files:, max_chars: DEFAULT_MAX_CHARS)
        @files = files
        @max_chars = max_chars
      end

      def perform
        text = +''
        omitted = []

        @files.each do |file|
          chunk = "#{file[:path]}\n#{file[:diff]}\n"
          chunk = "#{file[:path]}\n[diff not included: #{file[:note]}]\n" if file[:diff].blank? && file[:note]

          if text.length + chunk.length > @max_chars
            omitted << file[:path]
          else
            text << chunk
          end
        end

        text << "\n[#{omitted.size} file(s) omitted because the diff is too large: #{omitted.first(20).join(', ')}]\n" if omitted.any?
        text
      end
    end
  end
end
