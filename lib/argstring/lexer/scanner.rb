# frozen_string_literal: true

module ArgString
	module Lexer
		# Scans a string while applying enclosure and escape rules, yielding raw events to callers.
		class Scanner
			# Simple event value object for scanner output.
			class Event
				attr_reader :kind, :text, :index, :in_enclosure

				# Builds an event for the scanner with positional metadata.
				def initialize(kind:, text:, index:, in_enclosure:)
					@kind = kind
					@text = text
					@index = index
					@in_enclosure = in_enclosure
				end
			end

			# Prepares a scanner with the parsing rules that govern enclosure and escape behaviour.
			def initialize(rules)
				@rules = rules
			end

			# Scans the supplied string and yields Event objects; returns false on unterminated enclosure.
			def scan(string, errors:, ignore_whitespace_escapes:, unterminated_error:)
				index = 0
				in_enclosure = false
				current_encloser = nil

				while index < string.length
					character = string[index]

					if in_enclosure
						if escape_active? && character == @rules.escape
							raw_text, advance_by = escaped_pair(string, index)
							yield Event.new(kind: :escaped_pair, text: raw_text, index: index, in_enclosure: true)
							index += advance_by
							next
						end

						if character == current_encloser[:close]
							yield Event.new(kind: :char, text: character, index: index, in_enclosure: true)
							in_enclosure = false
							current_encloser = nil
							index += 1
							next
						end

						yield Event.new(kind: :char, text: character, index: index, in_enclosure: true)
						index += 1
						next
					end

					pair = @rules.encloser_open_pair_for(character)
					if pair
						in_enclosure = true
						current_encloser = pair
						yield Event.new(kind: :char, text: character, index: index, in_enclosure: true)
						index += 1
						next
					end

					if escape_active? && character == @rules.escape
						if ignore_whitespace_escapes && whitespace_escape?(string, index)
							index += 1
							next
						end

						raw_text, advance_by = escaped_pair(string, index)
						yield Event.new(kind: :escaped_pair, text: raw_text, index: index, in_enclosure: false)
						index += advance_by
						next
					end

					yield Event.new(kind: :char, text: character, index: index, in_enclosure: false)
					index += 1
				end

				if in_enclosure
					errors << unterminated_error.call
					return false
				end

				true
			end

			private

			# Returns true when the escape character is configured and active.
			def escape_active?
				@rules.escape_enabled?
			end

			# Returns true when the escape should be ignored because it targets whitespace in whitespace mode.
			def whitespace_escape?(string, index)
				return false unless @rules.whitespace_separator?
				return false unless index + 1 < string.length
				@rules.whitespace_char?(string[index + 1])
			end

			# Returns the raw escaped pair text and the number of characters to advance.
			def escaped_pair(string, index)
				return [string[index, 2], 2] if index + 1 < string.length
				[string[index], 1]
			end
		end
	end
end
