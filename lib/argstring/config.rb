# frozen_string_literal: true

require_relative "config/validation"
require_relative "config/normaliser"
require_relative "rules/characters"
require_relative "rules/flags"
require_relative "rules"

module Argstring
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
			@assignment = normalise_disableable_single_char_array_setting!("assignment", @assignment, disabled_value: [], string_label: "assignment operator")
			@enclosers = normalise_encloser_pairs!(@enclosers)
			validate_duplicates_mode!(@duplicates)
			@flags_mode, @flag_patterns = normalise_flags_setting!(@flags_setting)
			@flags_enabled = @flags_mode != :none
			validate_flag_string_characters!
			validate_character_uniqueness!
		end

		# Normalises the separator into a boolean or a single-character string, tracking whitespace state.
		def normalise_separator!
			if @separator == false || @separator == ""
				@separator = false
				@whitespace_separator = false
				return
			end

			validate_not_nil!("separator", @separator)

			if @separator.is_a?(Regexp)
				unless @separator == WHITESPACE_SEPARATOR_SENTINEL
					raise ConfigurationError, "separator only supports the exact regex /\\s/ or a single character string"
				end
				@whitespace_separator = true
			else
				validate_single_char!("separator", @separator)
				if @separator =~ /\s/
					raise ConfigurationError, "separator cannot be whitespace unless it is the exact regex /\\s/"
				end
				@whitespace_separator = false
			end
		end

		# Validates that flag strings do not include separator, escape, assignment, or encloser characters.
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

		# Validates that parser-relevant characters remain unique across configuration options.
		def validate_character_uniqueness!
			chars = []
			chars << @separator if @separator.is_a?(String)
			chars << @escape if @escape
			chars.concat(@assignment)

			encloser_chars = []
			@enclosers.each do |pair|
				encloser_chars << pair[:open]
				encloser_chars << pair[:close] unless pair[:close] == pair[:open]
			end

			flag_strings = @flag_patterns.select { |pattern| pattern.is_a?(String) }
			all = chars + encloser_chars + flag_strings
			if all.uniq.length != all.length
				raise ConfigurationError, "separator/escape/assignment/enclosers/flags must use unique strings (except open==close within an encloser pair)"
			end
		end

	end
end
