# frozen_string_literal: true

module ArgString
	# Aggregates behavioural rules derived from configuration; use it as the single input to lexer and parser components.
	class Rules
		attr_reader :characters, :flags, :duplicates, :positional_enabled

		# Builds a rule set from specialised rule objects.
		def initialize(characters:, flags:, duplicates:, positional_enabled:)
			@characters = characters
			@flags = flags
			@duplicates = duplicates
			@positional_enabled = positional_enabled
		end

		# Returns the configured separator character or false when disabled.
		def separator
			@characters.separator
		end

		# Returns the configured escape character or false when disabled.
		def escape
			@characters.escape
		end

		# Returns the configured assignment operator characters.
		def assignment
			@characters.assignment
		end

		# Returns the configured enclosure definitions.
		def enclosers
			@characters.enclosers
		end

		# Returns true when the separator is the collapsed whitespace sentinel.
		def whitespace_separator?
			@characters.whitespace_separator?
		end

		# Returns true when an escape character is configured and active.
		def escape_enabled?
			@characters.escape_enabled?
		end

		# Returns true when the character is any whitespace character.
		def whitespace_char?(character)
			@characters.whitespace_char?(character)
		end

		# Returns the encloser pair that opens with the supplied character, or nil if none.
		def encloser_open_pair_for(character)
			@characters.encloser_open_pair_for(character)
		end

		# Returns true when the separator boundary is present at the given index.
		def separator_boundary_at?(string, index)
			@characters.separator_boundary_at?(string, index)
		end

		# Returns the separator match length at the given index, or nil when no match is present.
		def separator_match_length_at(string, index)
			@characters.separator_match_length_at(string, index)
		end

		# Returns true when all positionals should also emit flags.
		def flags_all_positionals?
			@flags.all_positionals?
		end

		# Returns true when flags are detected by matching patterns.
		def flags_pattern?
			@flags.pattern?
		end

		# Returns true when flags are entirely disabled.
		def flags_disabled?
			@flags.disabled?
		end

		# Returns the marker used when a flag pattern matches but yields an empty name.
		def flag_drop_marker
			@flags.drop_marker
		end

		# Returns true when any flag behaviour is enabled.
		def flags_enabled?
			@flags.enabled?
		end

		# Returns the flag name for a candidate token, drop marker when it matches but strips to empty, or nil otherwise.
		def flag_name_from_candidate(text)
			@flags.flag_name_from_candidate(text)
		end

		# Returns true when the supplied text matches any configured flag pattern.
		def flag_candidate?(text)
			@flags.flag_candidate?(text)
		end

		# Returns the assignment operator length at the given index, or nil when no match is present.
		def assignment_match_length_at(string, index)
			@characters.assignment_match_length_at(string, index)
		end
	end
end
