# frozen_string_literal: true

module Argstring
	module Lexer
		# Splits an argument string into raw segments according to separator, enclosure, and escape rules.
		class Segmenter
			# Prepares a segmenter with the parsing rules.
			def initialize(rules)
				@rules = rules
				@scanner = Scanner.new(@rules)
			end

			# Split argstring into raw segments using the configured separator.
			# Enclosures and escapes prevent splitting.
			def split(argstring, errors:)
				# Always strip leading/trailing whitespace globally in all modes.
				# Users who want leading/trailing whitespace must enclose it.
				argstring = argstring.to_s.strip
				
				segments = []
				buffer = +""
				skipping_whitespace = false
				skip_until_index = -1

				terminated = @scanner.scan(
					argstring,
					errors: errors,
					ignore_whitespace_escapes: true,
					unterminated_error: lambda do
						ParseError.new(
							code: :unterminated_enclosure,
							message: "Unterminated enclosure in input"
						)
					end
				) do |event|
					if event.index < skip_until_index
						next
					end

					if skipping_whitespace
						if event.kind == :char && !event.in_enclosure && @rules.whitespace_char?(event.text)
							next
						end
						skipping_whitespace = false
					end

					if event.kind == :char && !event.in_enclosure
						match_length = @rules.separator_match_length_at(argstring, event.index)
						if match_length
							flush_segment!(segments, buffer)
							skipping_whitespace = @rules.whitespace_separator?
							# Skip the remaining characters in a multi-character separator.
							skip_until_index = event.index + match_length
							next
						end
					end

					buffer << event.text
				end

				return [] unless terminated

				flush_segment!(segments, buffer)
				segments
			end

			private

			# Adds the current buffer to the segment list and clears it.
			def flush_segment!(segments, buffer)
				segments << buffer.dup
				buffer.clear
			end
		end
	end
end
