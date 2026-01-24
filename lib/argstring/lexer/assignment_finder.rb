# frozen_string_literal: true

module Argstring
	module Lexer
		# Locates assignment operator indices within a segment, respecting enclosure and escape rules.
		class AssignmentFinder
			# Prepares an assignment finder with the parsing rules.
			def initialize(rules)
				@rules = rules
				@scanner = Scanner.new(@rules)
			end

			# Find all top-level assignment operators in the segment.
			# Returns array of indices into the segment string.
			def indices(segment, errors:)
				indices = []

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
					indices << event.index if @rules.assignment.include?(event.text)
				end

				return [] unless terminated

				indices
			end
		end
	end
end
