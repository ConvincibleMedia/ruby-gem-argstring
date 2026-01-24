# frozen_string_literal: true

module Argstring
	# Encapsulates flag-detection behaviour derived from configuration.
	class Rules
		# Interprets flag patterns and extracts candidate flag names.
		class Flags
			# Marker used when a pattern matches but yields an empty flag name.
			DROP_MARKER = :drop

			# Builds a flag rule set; supply validated, normalised values only.
			def initialize(mode:, patterns:, drop_marker: DROP_MARKER)
				@mode = mode
				@patterns = patterns
				@drop_marker = drop_marker
			end

			# Returns true when any flag behaviour is enabled.
			def enabled?
				!disabled?
			end

			# Returns true when all positionals should also emit flags.
			def all_positionals?
				@mode == :all
			end

			# Returns true when flags are detected by matching patterns.
			def pattern?
				@mode == :pattern
			end

			# Returns true when flags are entirely disabled.
			def disabled?
				@mode == :none
			end

			# Returns the marker used when a flag pattern matches but produces an empty name.
			def drop_marker
				@drop_marker
			end

			# Returns the flag name for a candidate token, drop marker when it matches but strips to empty, or nil otherwise.
			def flag_name_from_candidate(text)
				return nil unless pattern?

				@patterns.each do |pattern|
					if pattern.is_a?(Regexp)
						match = pattern.match(text)
						next unless match
						candidate = flag_name_from_regexp(pattern, match, text)
						return normalise_flag_candidate(candidate)
					end

					return normalise_flag_candidate(text) if pattern == text
				end

				nil
			end

			# Returns true when the supplied text matches any configured flag pattern.
			def flag_candidate?(text)
				!flag_name_from_candidate(text).nil?
			end

			private

			# Returns the flag name derived from a regex match using the extraction rules.
			def flag_name_from_regexp(pattern, match, text)
				if pattern.names.include?("flag")
					return match[:flag]
				end

				if regex_prefix_definition?(pattern)
					remainder = text[match[0].length..-1] || ""
					return remainder
				end

				if regex_suffix_definition?(pattern)
					remainder = text[0...-match[0].length]
					return remainder
				end

				match[0]
			end

			# Normalises a candidate flag name, stripping whitespace and returning a drop marker for empties.
			def normalise_flag_candidate(candidate)
				trimmed = candidate.to_s.strip
				return @drop_marker if trimmed == ""
				trimmed
			end

			# Returns true when the regex defines a prefix to strip (anchored at the start only).
			def regex_prefix_definition?(pattern)
				source = strip_leading_option_groups(pattern.source)
				return false unless regex_start_anchor?(source)
				return false if regex_suffix_anchor?(source)
				true
			end

			# Returns true when the regex defines a suffix to strip (anchored at the end only).
			def regex_suffix_definition?(pattern)
				source = strip_leading_option_groups(pattern.source)
				return false unless regex_suffix_anchor?(source)
				return false if regex_start_anchor?(source)
				true
			end

			# Returns true when the regex source begins with a start anchor.
			def regex_start_anchor?(source)
				source.start_with?("^") || source.start_with?("\\A")
			end

			# Returns true when the regex source ends with an end anchor (unescaped).
			def regex_suffix_anchor?(source)
				ends_with_unescaped?(source, "$") || ends_with_unescaped?(source, "\\z") || ends_with_unescaped?(source, "\\Z")
			end

			# Strips leading inline option groups like (?i) or (?-mix) from regex sources.
			def strip_leading_option_groups(source)
				remaining = source.dup
				loop do
					match = remaining.match(/\A\(\?[a-z\-]+\)/)
					break unless match
					remaining = remaining[match[0].length..-1] || ""
				end
				remaining
			end

			# Returns true when the source ends with the suffix and it is not escaped.
			def ends_with_unescaped?(source, suffix)
				return false unless source.end_with?(suffix)
				index = source.length - suffix.length - 1
				backslash_count = 0
				while index >= 0 && source[index] == "\\"
					backslash_count += 1
					index -= 1
				end
				backslash_count.even?
			end
		end
	end
end
