# frozen_string_literal: true

module Argstring
	module Lexer
		class AssignmentFinder
			def initialize(config)
				@config = config
			end

			# Find all top-level assignment operators in the segment.
			# Returns array of indices into the segment string.
			def indices(segment, errors:)
				indices = []

				i = 0
				in_enclosure = false
				current_encloser = nil

				while i < segment.length
					ch = segment[i]

					if in_enclosure
						if @config.escape_enabled? && ch == @config.escape
							i = advance_past_escape(segment, i)
							next
						end

						if ch == current_encloser[:close]
							in_enclosure = false
							current_encloser = nil
						end
						i += 1
						next
					end

					pair = @config.encloser_open_pair_for(ch)
					if pair
						in_enclosure = true
						current_encloser = pair
						i += 1
						next
					end

					if @config.escape_enabled? && ch == @config.escape
						i = advance_past_escape(segment, i)
						next
					end

					if @config.assignment.include?(ch)
						indices << i
					end

					i += 1
				end

				if in_enclosure
					errors << ParseError.new(
						code: :unterminated_enclosure,
						message: "Unterminated enclosure in segment",
						raw: segment
					)
					return []
				end

				indices
			end

			private

			def advance_past_escape(string, index)
				return index + 1 if index + 1 >= string.length
				index + 2
			end
		end
	end
end
