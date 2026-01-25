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
				!separator_match_length_at(string, index).nil?
			end

			# Returns the separator match length at the given index, or nil when no match is present.
			def separator_match_length_at(string, index)
				character = string[index]
				return nil unless character
				if whitespace_separator?
					return 1 if whitespace_char?(character)
					return nil
				end
				return nil unless @separator
				return nil unless string[index, @separator.length] == @separator
				@separator.length
			end

			# Returns the assignment operator length at the given index, or nil when no match is present.
			def assignment_match_length_at(string, index)
				return nil if @assignment.empty?
				@assignment.each do |operator|
					return operator.length if string[index, operator.length] == operator
				end
				nil
			end
		end
	end
end
