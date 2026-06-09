# frozen_string_literal: true

module ArgString
	module Lexer
		# Locates assignment operator indices within a segment, respecting enclosure and escape rules.
		class AssignmentFinder
			# Prepares an assignment finder with the parsing rules.
			def initialize(rules)
				@rules = rules
				@scanner = Scanner.new(@rules)
			end

			# Finds all top-level assignment operators in the segment.
			# Returns array of hashes with :index and :length keys.
			def matches(segment, errors:)
				matches = []
				skip_until_index = -1

				terminated = @scanner.scan(
					segment,
					errors: errors,
					ignore_whitespace_escapes: false,
					unterminated_error: lambda do
						ParseError.new(
							code: :unterminated_enclosure,
							message: "Unterminated enclosure in segment",
							raw: segment
						)
					end
				) do |event|
					next unless event.kind == :char
					next if event.in_enclosure
					next if event.index < skip_until_index

					match_length = @rules.assignment_match_length_at(segment, event.index)
					next unless match_length
					matches << { index: event.index, length: match_length }
					# Prevent overlapping operators from being counted twice.
					skip_until_index = event.index + match_length
				end

				return [] unless terminated

				matches
			end
		end
	end
end
