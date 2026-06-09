# frozen_string_literal: true

require_relative "config/validation"
require_relative "config/normaliser"
require_relative "rules/characters"
require_relative "rules/flags"
require_relative "rules"

module ArgString
	# Configuration object for the parser; instantiate with keyword arguments then call #build_rules to obtain the derived rule set.
	class Config
		include Validation
		include Normaliser

		DEFAULT_ENCLOSERS = [{ open: '"', close: '"' }, { open: "'", close: "'" }].freeze
		WHITESPACE_SEPARATOR_SENTINEL = /\s/

		attr_reader :separator, :escape, :assignment, :enclosers, :duplicates, :flags_enabled, :positional_enabled

		# Builds a validated configuration for the parser; provide keyword arguments to override defaults.
		def initialize(separator: WHITESPACE_SEPARATOR_SENTINEL, escape: "\\", assignment: ["="], enclosers: DEFAULT_ENCLOSERS, duplicates: :last, flags: true, positional: true)
			@separator = separator
			@escape = escape
			@assignment = assignment
			@enclosers = enclosers
			@duplicates = duplicates
			@flags_setting = flags
			@positional_enabled = positional
			@flags_mode = :none
			@flag_patterns = []
			@flags_enabled = false
			@whitespace_separator = false

			normalise!
		end

		# Builds a Rules instance derived from this configuration; use it to initialise lexer and parser components.
		def build_rules
			characters = Rules::Characters.new(
				separator: @separator,
				escape: @escape,
				assignment: @assignment,
				enclosers: @enclosers,
				whitespace_separator: @whitespace_separator
			)
			flags = Rules::Flags.new(mode: @flags_mode, patterns: @flag_patterns)
			Rules.new(characters: characters, flags: flags, duplicates: @duplicates, positional_enabled: @positional_enabled)
		end

		private

		# Normalises every configuration element and validates cross-setting constraints.
		def normalise!
			normalise_separator!
			@escape = normalise_disableable_single_char_setting!("escape", @escape, disabled_value: false)
			@assignment = normalise_disableable_string_array_setting!("assignment", @assignment, disabled_value: [], string_label: "assignment operator")
			@enclosers = normalise_encloser_pairs!(@enclosers)
			validate_duplicates_mode!(@duplicates)
			@flags_mode, @flag_patterns = normalise_flags_setting!(@flags_setting)
			@flags_enabled = @flags_mode != :none
			validate_flag_string_characters!
			validate_flag_string_uniqueness!
			validate_token_uniqueness!
		end

		# Normalises the separator into a boolean or a non-empty string, tracking whitespace state.
		def normalise_separator!
			if @separator == false || @separator == ""
				@separator = false
				@whitespace_separator = false
				return
			end

			validate_not_nil!("separator", @separator)

			if @separator.is_a?(Regexp)
				unless @separator == WHITESPACE_SEPARATOR_SENTINEL
					raise ConfigurationError, "separator only supports the exact regex /\\s/ or a non-empty string"
				end
				@whitespace_separator = true
			else
				@separator = normalise_non_empty_string!("separator", @separator)
				@whitespace_separator = false
			end
		end

		# Validates that flag strings do not include separator, escape, assignment, or encloser strings.
		def validate_flag_string_characters!
			return unless @flags_mode == :pattern

			flag_strings = @flag_patterns.select { |pattern| pattern.is_a?(String) }
			return if flag_strings.empty?

			reserved = []
			reserved << @separator if @separator.is_a?(String)
			reserved << @escape if @escape
			reserved.concat(@assignment)
			@enclosers.each do |pair|
				reserved << pair[:open]
				reserved << pair[:close] unless pair[:close] == pair[:open]
			end

			flag_strings.each do |flag|
				if @whitespace_separator && flag =~ /\s/
					raise ConfigurationError, "flag strings cannot include the separator"
				end
				reserved.each do |token|
					next if token.nil? || token == ""
					if flag.include?(token)
						raise ConfigurationError, "flag strings cannot include separator/escape/assignment/enclosers"
					end
				end
			end
		end

		# Validates that flag strings remain unique after normalisation.
		def validate_flag_string_uniqueness!
			flag_strings = @flag_patterns.select { |pattern| pattern.is_a?(String) }
			return if flag_strings.uniq.length == flag_strings.length
			raise ConfigurationError, "flags must use unique strings"
		end

		# Validates that parser-relevant tokens remain unique and do not overlap.
		def validate_token_uniqueness!
			tokens = []
			tokens << @separator if @separator.is_a?(String)
			tokens << @escape if @escape
			tokens.concat(@assignment)
			@enclosers.each do |pair|
				tokens << pair[:open]
				tokens << pair[:close] unless pair[:close] == pair[:open]
			end

			validate_no_overlapping_tokens!(
				"separator/escape/assignment/enclosers must use unique, non-overlapping strings (except open==close within an encloser pair)",
				tokens
			)
		end

		# Raises when any token equals or contains another token.
		def validate_no_overlapping_tokens!(message, tokens)
			compact = tokens.compact
			compact.each_with_index do |token, index|
				compact[(index + 1)..-1].each do |other|
					if token == other || token.include?(other) || other.include?(token)
						raise ConfigurationError, message
					end
				end
			end
		end

	end
end
