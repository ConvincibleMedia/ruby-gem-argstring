# frozen_string_literal: true

module Argstring
	# Configuration object for the parser; instantiate with keyword arguments to adjust parsing behaviour.
	class Config
		DEFAULT_ENCLOSERS = [{ open: '"', close: '"' }, { open: "'", close: "'" }].freeze
		WHITESPACE_SEPARATOR_SENTINEL = /\s/
		FLAG_DROP = :drop
		# Delegation map for small helper methods that simply forward to Rules.
		RULE_DELEGATIONS = {
			whitespace_separator?: "Returns true when the separator is the default whitespace sentinel (collapsed whitespace).",
			escape_enabled?: "Returns true when an escape character is configured and active.",
			whitespace_char?: "Returns true when the character is any whitespace character.",
			encloser_open_pair_for: "Returns the encloser pair that opens with the supplied character, or nil if none.",
			separator_boundary_at?: "Returns true when the separator boundary is present at the given index.",
			flags_all_positionals?: "Returns true when all positionals should also emit flags (legacy mode).",
			flags_pattern?: "Returns true when flags are detected by matching patterns rather than by position.",
			flags_disabled?: "Returns true when flags are entirely disabled.",
			flag_name_from_candidate: "Returns the flag name for a candidate token, FLAG_DROP when it matches but strips to empty, or nil otherwise.",
			flag_candidate?: "Returns true when the supplied text matches any configured flag pattern."
		}.freeze

		attr_reader :separator, :escape, :assignment, :enclosers, :duplicates, :flags_enabled, :positional_enabled, :rules

		# Builds a validated configuration for the parser; provide keyword arguments to override defaults.
		def initialize(separator: WHITESPACE_SEPARATOR_SENTINEL, escape: "\\", assignment: ["="], enclosers: DEFAULT_ENCLOSERS, duplicates: :last, flags: true, positional: true)
			normaliser = Normaliser.new(
				separator: separator,
				escape: escape,
				assignment: assignment,
				enclosers: enclosers,
				duplicates: duplicates,
				flags: flags,
				positional: positional
			)

			@rules = normaliser.build_rules
			@separator = @rules.separator
			@escape = @rules.escape
			@assignment = @rules.assignment
			@enclosers = @rules.enclosers
			@duplicates = @rules.duplicates
			@flags_enabled = @rules.flags_enabled?
			@positional_enabled = @rules.positional_enabled
		end

		# Returns the drop marker used by flag matching; compare with flag_name_from_candidate.
		def flag_drop_marker
			FLAG_DROP
		end

		# Defines simple delegations to Rules for a tidy and discoverable Config API.
		RULE_DELEGATIONS.each do |method_name, description|
			class_eval <<~RUBY, __FILE__, __LINE__ + 1
				# #{description}
				def #{method_name}(*args)
					@rules.public_send(:#{method_name}, *args)
				end
			RUBY
		end
	end
end
