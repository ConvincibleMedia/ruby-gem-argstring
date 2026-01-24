# frozen_string_literal: true

require_relative "validation"
require_relative "../rules/characters"
require_relative "../rules/flags"
require_relative "../rules"

module Argstring
	class Config
		# Normalises and validates raw configuration inputs into parsing rules.
		class Normaliser
			include Validation

			# Builds a normaliser from raw configuration settings.
			def initialize(separator:, escape:, assignment:, enclosers:, duplicates:, flags:, positional:)
				@separator = separator
				@escape = escape
				@assignment = assignment
				@enclosers = enclosers
				@duplicates = duplicates
				@flags_setting = flags
				@positional_enabled = positional
				@flags_mode = :none
				@flag_patterns = []
				@whitespace_separator = false
			end

			# Normalises inputs and returns a Rules instance for parsing.
			def build_rules
				normalise_separator!
				normalise_escape!
				normalise_assignment!
				normalise_enclosers!
				normalise_duplicates!
				normalise_flags!
				validate_flag_string_characters!
				validate_character_uniqueness!
				build_rule_objects
			end

			private

			# Builds the Rules object once normalisation is complete.
			def build_rule_objects
				characters = Rules::Characters.new(
					separator: @separator,
					escape: @escape,
					assignment: @assignment,
					enclosers: @enclosers,
					whitespace_separator: @whitespace_separator
				)
				flags = Rules::Flags.new(mode: @flags_mode, patterns: @flag_patterns, drop_marker: Config::FLAG_DROP)
				Rules.new(characters: characters, flags: flags, duplicates: @duplicates, positional_enabled: @positional_enabled)
			end

			# Ensures the separator is either the whitespace sentinel or a single non-whitespace character.
			def normalise_separator!
				if @separator == false || @separator == ""
					@separator = false
					@whitespace_separator = false
					return
				end

				if @separator.nil?
					raise ConfigurationError, "separator cannot be nil"
				end

				if @separator.is_a?(Regexp)
					unless @separator == Config::WHITESPACE_SEPARATOR_SENTINEL
						raise ConfigurationError, "separator only supports the exact regex /\\s/ or a single character string"
					end
					@whitespace_separator = true
				else
					validate_single_char!("separator", @separator)
					if whitespace_char?(@separator)
						raise ConfigurationError, "separator cannot be whitespace unless it is the exact regex /\\s/"
					end
					@whitespace_separator = false
				end
			end

			# Ensures the escape character is either disabled or a single character string.
			def normalise_escape!
				if @escape.nil?
					raise ConfigurationError, "escape cannot be nil"
				end

				if @escape == false
					@escape = false
					return
				end

				if @escape.is_a?(String)
					assert_no_newline!("escape", @escape)
					if @escape.strip == ""
						@escape = false
						return
					end
				end

				@escape = normalise_single_char!("escape", @escape)
			end

			# Ensures assignment operators are provided as single-character strings.
			def normalise_assignment!
				if @assignment.nil?
					raise ConfigurationError, "assignment cannot be nil"
				end

				if @assignment == false
					@assignment = []
					return
				end

				if @assignment.is_a?(String)
					assert_no_newline!("assignment operator", @assignment)
					if @assignment.strip == ""
						@assignment = []
						return
					end
					@assignment = [@assignment]
				elsif @assignment.is_a?(Array)
					if @assignment.empty?
						@assignment = []
						return
					end
				else
					@assignment = [@assignment]
				end

				@assignment = @assignment.map { |character| normalise_single_char!("assignment operator", character) }
			end

			# Ensures enclosers are well-formed and have single-character open/close values.
			def normalise_enclosers!
				if @enclosers.nil?
					raise ConfigurationError, "enclosers cannot be nil"
				end

				if @enclosers == false
					@enclosers = []
					return
				end

				if @enclosers.is_a?(String)
					assert_no_newline!("enclosers", @enclosers)
					if @enclosers.strip == ""
						@enclosers = []
						return
					end
				end

				@enclosers = [@enclosers] if @enclosers.is_a?(Hash)
				unless @enclosers.is_a?(Array)
					raise ConfigurationError, "enclosers must be a {open:, close:} hash or an array of such hashes"
				end

				normalised = []
				@enclosers.each do |pair|
					unless pair.is_a?(Hash) && pair.key?(:open) && pair.key?(:close)
						raise ConfigurationError, "each encloser must be a hash with keys :open and :close"
					end
					open_value = normalise_single_char!("encloser open", pair[:open])
					close_value = normalise_single_char!("encloser close", pair[:close])
					normalised << { open: open_value, close: close_value }
				end
				@enclosers = normalised
			end

			# Ensures duplicates mode is one of the supported options.
			def normalise_duplicates!
				unless [:first, :last].include?(@duplicates)
					raise ConfigurationError, "duplicates must be :first or :last"
				end
			end

			# Ensures the flags setting is a boolean or a String/Regexp (including arrays of those).
			def normalise_flags!
				if @flags_setting.nil?
					raise ConfigurationError, "flags cannot be nil"
				end

				case @flags_setting
				when true
					@flags_mode = :all
					@flag_patterns = []
				when false
					@flags_mode = :none
					@flag_patterns = []
				when String
					assert_no_newline!("flags string", @flags_setting)
					if @flags_setting.strip == ""
						@flags_mode = :none
						@flag_patterns = []
					else
						@flag_patterns = [normalise_flag_pattern(@flags_setting)]
						@flags_mode = :pattern
					end
				else
					patterns = @flags_setting.is_a?(Array) ? @flags_setting : [@flags_setting]
					if patterns.empty?
						@flags_mode = :none
						@flag_patterns = []
					else
						@flag_patterns = patterns.map { |pattern| normalise_flag_pattern(pattern) }
						@flags_mode = :pattern
					end
				end

			end

			# Ensures flag strings do not include separator/escape/assignment/enclosers.
			def validate_flag_string_characters!
				return unless flags_pattern?

				flag_strings = @flag_patterns.select { |pattern| pattern.is_a?(String) }
				return if flag_strings.empty?

				reserved = []
				reserved << @separator if @separator.is_a?(String)
				reserved << @escape if escape_enabled?
				reserved.concat(@assignment)
				@enclosers.each do |pair|
					reserved << pair[:open]
					reserved << pair[:close] unless pair[:close] == pair[:open]
				end

				flag_strings.each do |flag|
					if whitespace_separator? && flag =~ /\s/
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

			# Ensures parser-relevant characters do not collide across configuration options.
			def validate_character_uniqueness!
				chars = []
				chars << @separator if @separator.is_a?(String)
				chars << @escape if escape_enabled?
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

			# Normalises a flag pattern, stripping whitespace from strings and rejecting empty results.
			def normalise_flag_pattern(pattern)
				return pattern if pattern.is_a?(Regexp)
				unless pattern.is_a?(String)
					raise ConfigurationError, "flags must be true/false, a String/Regexp, or an array of Strings/Regexps"
				end
				assert_no_newline!("flags string", pattern)
				stripped = pattern.strip
				if stripped == ""
					raise ConfigurationError, "flags strings cannot be empty"
				end
				stripped
			end

			# Returns true when flags are detected by matching patterns rather than by position.
			def flags_pattern?
				@flags_mode == :pattern
			end

			# Returns true when flags are entirely disabled.
			def flags_disabled?
				@flags_mode == :none
			end

			# Returns true when an escape character is configured and active.
			def escape_enabled?
				!!@escape
			end

			# Returns true when the separator is the collapsed whitespace sentinel.
			def whitespace_separator?
				@whitespace_separator
			end

			# Returns true when the character is any whitespace character.
			def whitespace_char?(character)
				!!(character =~ /\s/)
			end
		end

		# American spelling alias for Config::Normaliser.
		Normalizer = Normaliser
	end
end
