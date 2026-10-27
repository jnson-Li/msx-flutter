# frozen_string_literal: true

module TestflightChangelogFormatter
  CONTENT_BYTE_LIMIT = 48
  ENVIRONMENT_PREFIXES = ["[Test] ", "[Pre-release] "].freeze
  ELLIPSIS = "…"

  def self.format(changelog)
    value = changelog.to_s.strip
    prefix = ENVIRONMENT_PREFIXES.find { |candidate| value.start_with?(candidate) }
    content = prefix ? value.delete_prefix(prefix) : value
    return value if content.bytesize <= CONTENT_BYTE_LIMIT

    content_limit = CONTENT_BYTE_LIMIT
    truncated = +''
    content.scan(/\X/).each do |grapheme|
      break if truncated.bytesize + grapheme.bytesize > content_limit

      truncated << grapheme
    end

    "#{prefix}#{truncated}#{ELLIPSIS}"
  end
end
