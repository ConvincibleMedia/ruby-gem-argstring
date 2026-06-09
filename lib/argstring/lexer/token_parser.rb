# frozen_string_literal: true

module ArgString
	module Lexer
		# Parses name and value tokens from segments using enclosure and escape rules.
		class TokenParser
			# Prepares a token parser with the parsing rules.
			def initialize(rules)
				@rules = rules
			end

			# Parses a name token from the supplied slice.
			def parse_name(slice, raw:, errors:)
				parse_token(slice, raw: raw, errors: errors, token_class: Name)
			end

			# Parses a value token from the supplied slice.
			def parse_value(slice, raw:, errors:)
				parse_token(slice, raw: raw, errors: errors, token_class: Value)
			end

			private

			# Parses a token, handling enclosures and unescaping content where required.
			def parse_token(slice, raw:, errors:, token_class:)
				# For non-whitespace separators, the segment itself is trimmed. For safety, trim token edges too.
				unless @rules.whitespace_separator?
					slice = slice.strip
				end

				if slice == ""
					return token_class.new(text: "", raw: raw, enclosed: false, enclosure: nil)
				end

				pair = @rules.encloser_open_pair_for(slice[0])
				if pair
					return parse_enclosed_token(slice, raw: raw, pair: pair, errors: errors, token_class: token_class)
				end

				text = unescape_text(slice)
				token_class.new(text: text, raw: raw, enclosed: false, enclosure: nil)
			end

			# Parses a token enclosed by the supplied pair, returning nil when parsing fails.
			def parse_enclosed_token(slice, raw:, pair:, errors:, token_class:)
				open_ch = pair[:open]
				close_ch = pair[:close]

				i = 1
				text_buffer = +""
				found_close = false

				while i < slice.length
					ch = slice[i]

					if @rules.escape_enabled? && ch == @rules.escape
						if i + 1 < slice.length
							text_buffer << slice[i + 1]
							i += 2
							next
						end
						# Trailing escape disappears.
						i += 1
						next
					end

					if ch == close_ch
						found_close = true
						i += 1
						break
					end

					text_buffer << ch
					i += 1
				end

				unless found_close
					errors << ParseError.new(
						code: :unterminated_enclosure,
						message: "Unterminated enclosed token",
						raw: raw
					)
					return nil
				end

				trailing = slice[i..-1] || ""
				unless trailing.strip == ""
					errors << ParseError.new(
						code: :trailing_after_enclosure,
						message: "Unexpected trailing characters after enclosure",
						raw: raw
					)
					return nil
				end

				token_class.new(text: text_buffer, raw: raw, enclosed: true, enclosure: { open: open_ch, close: close_ch })
			end

			# Removes escape sequences according to the configured escape rules.
			def unescape_text(text)
				return text.dup unless @rules.escape_enabled?

				out = +""
				i = 0
				while i < text.length
					ch = text[i]
					if ch == @rules.escape
						# In whitespace-separator mode, escaping whitespace separators is not allowed.
						if @rules.whitespace_separator? && i + 1 < text.length && @rules.whitespace_char?(text[i + 1])
							i += 1
							next
						end

						if i + 1 < text.length
							out << text[i + 1]
							i += 2
						else
							# Trailing escape disappears.
							i += 1
						end
						next
					end

					out << ch
					i += 1
				end
				out
			end
		end
	end
end
