# frozen_string_literal: true

module Argstring
	# Encapsulates separator, escape, assignment, and enclosure behaviour derived from configuration.
	class Rules
		# Provides character-level rules used across the lexer and parser.
		class Characters
			attr_reader :separator, :escape, :assignment, :enclosers

			# Builds a character rule set; supply validated, normalised values only.
			def initialize(separator:, escape:, assignment:, enclosers:, whitespace_separator:)
				@separator = separator
				@escape = escape
				@assignment = assignment
				@enclosers = enclosers
				@whitespace_separator = whitespace_separator
			end

			# Returns true when the separator is the collapsed whitespace sentinel.
			def whitespace_separator?
				@whitespace_separator
			end

			# Returns true when an escape character is configured and active.
			def escape_enabled?
				!!@escape
			end

			# Returns true when the character is any whitespace character.
			def whitespace_char?(character)
				!!(character =~ /\s/)
			end

			# Returns the encloser pair that opens with the supplied character, or nil if none.
			def encloser_open_pair_for(character)
				@enclosers.find { |pair| pair[:open] == character }
			end

			# Returns true when the separator boundary is present at the given index.
			def separator_boundary_at?(string, index)
				character = string[index]
				return false unless character
				return whitespace_char?(character) if whitespace_separator?
				return false unless @separator
				character == @separator
			end
		end
	end
end
