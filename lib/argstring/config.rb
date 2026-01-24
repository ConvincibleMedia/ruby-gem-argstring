# frozen_string_literal: true

module Argstring
	# Configuration object for the parser; instantiate with keyword arguments to adjust parsing behaviour.
	class Config
		DEFAULT_ENCLOSERS = [{ open: '"', close: '"' }, { open: "'", close: "'" }].freeze
		WHITESPACE_SEPARATOR_SENTINEL = /\s/
		FLAG_DROP = :drop

		attr_reader :separator, :escape, :assignment, :enclosers, :duplicates, :flags_enabled, :positional_enabled

		# Builds a validated configuration for the parser; provide keyword arguments to override defaults.
		def initialize(separator: WHITESPACE_SEPARATOR_SENTINEL, escape: "\\", assignment: ["="], enclosers: DEFAULT_ENCLOSERS, duplicates: :last, flags: true, positional: true)
			@separator = separator
			@escape = escape
			@assignment = assignment
			@enclosers = enclosers
			@duplicates = duplicates
			@flags_setting = flags
			@flags_enabled = false
			@flags_mode = :none
			@flag_patterns = []
			@positional_enabled = positional

			validate!
		end

		# Returns true when the separator is the default whitespace sentinel (collapsed whitespace).
		def whitespace_separator?
			@separator.is_a?(Regexp) && @separator == WHITESPACE_SEPARATOR_SENTINEL
		end

		# Returns true when an escape character is configured and active.
		def escape_enabled?
			!!(@escape && @escape != "")
		end

		# Returns true when the character is any whitespace character.
		def whitespace_char?(ch)
			!!(ch =~ /\s/)
		end

		# Returns the encloser pair that opens with the supplied character, or nil if none.
		def encloser_open_pair_for(ch)
			@enclosers.find { |pair| pair[:open] == ch }
		end

		# Returns true when the separator boundary is present at the given index.
		def separator_boundary_at?(string, index)
			ch = string[index]
			return whitespace_char?(ch) if whitespace_separator?
			ch == @separator
		end

		# Returns true when all positionals should also emit flags (legacy mode).
		def flags_all_positionals?
			@flags_mode == :all
		end

		# Returns true when flags are detected by matching patterns rather than by position.
		def flags_pattern?
			@flags_mode == :pattern
		end

		# Returns true when flags are entirely disabled.
		def flags_disabled?
			@flags_mode == :none
		end

		# Returns the flag name for a candidate token, FLAG_DROP when it matches but strips to empty, or nil otherwise.
		def flag_name_from_candidate(text)
			return nil unless flags_pattern?

			@flag_patterns.each do |pattern|
				if pattern.is_a?(Regexp)
					match = pattern.match(text)
					next unless match
					candidate = flag_name_from_regexp(pattern, match, text)
					return normalise_flag_candidate(candidate)
				end

				return normalise_flag_candidate(text) if pattern == text
			end

			nil
		end

		# Returns true when the supplied text matches any configured flag pattern.
		def flag_candidate?(text)
			!flag_name_from_candidate(text).nil?
		end

		private

		# Validates configuration and normalises values needed by the parser.
		def validate!
			validate_separator!
			validate_escape!
			validate_assignment!
			validate_enclosers!
			validate_duplicates!
			validate_flags!
			validate_flag_string_characters!
			validate_character_uniqueness!
		end

		# Ensures the separator is either the whitespace sentinel or a single non-whitespace character.
		def validate_separator!
			if @separator == false || @separator == ""
				@separator = false
				return
			end

			if @separator.nil?
				raise ConfigurationError, "separator cannot be nil"
			end

			if @separator.is_a?(Regexp)
				unless @separator == WHITESPACE_SEPARATOR_SENTINEL
					raise ConfigurationError, "separator only supports the exact regex /\\s/ or a single character string"
				end
			else
				validate_single_char!("separator", @separator)
				if whitespace_char?(@separator)
					raise ConfigurationError, "separator cannot be whitespace unless it is the exact regex /\\s/"
				end
			end
		end

		# Ensures the escape character is either disabled or a single character string.
		def validate_escape!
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
		def validate_assignment!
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

			@assignment = @assignment.map { |ch| normalise_single_char!("assignment operator", ch) }
		end

		# Ensures enclosers are well-formed and have single-character open/close values.
		def validate_enclosers!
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
		def validate_duplicates!
			unless [:first, :last].include?(@duplicates)
				raise ConfigurationError, "duplicates must be :first or :last"
			end
		end

		# Ensures the flags setting is a boolean or a String/Regexp (including arrays of those).
		def validate_flags!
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

			@flags_enabled = !flags_disabled?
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

		# Returns the flag name derived from a regex match using the extraction rules.
		def flag_name_from_regexp(pattern, match, text)
			if pattern.names.include?("flag")
				return match[:flag]
			end

			if regex_prefix_definition?(pattern)
				remainder = text[match[0].length..-1] || ""
				return remainder
			end

			if regex_suffix_definition?(pattern)
				remainder = text[0...-match[0].length]
				return remainder
			end

			match[0]
		end

		# Normalises a candidate flag name, stripping whitespace and returning a drop marker for empties.
		def normalise_flag_candidate(candidate)
			trimmed = candidate.to_s.strip
			return FLAG_DROP if trimmed == ""
			trimmed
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

		# Returns true when the regex defines a prefix to strip (anchored at the start only).
		def regex_prefix_definition?(pattern)
			source = strip_leading_option_groups(pattern.source)
			return false unless regex_start_anchor?(source)
			return false if regex_suffix_anchor?(source)
			true
		end

		# Returns true when the regex defines a suffix to strip (anchored at the end only).
		def regex_suffix_definition?(pattern)
			source = strip_leading_option_groups(pattern.source)
			return false unless regex_suffix_anchor?(source)
			return false if regex_start_anchor?(source)
			true
		end

		# Returns true when the regex source begins with a start anchor.
		def regex_start_anchor?(source)
			source.start_with?("^") || source.start_with?("\\A")
		end

		# Returns true when the regex source ends with an end anchor (unescaped).
		def regex_suffix_anchor?(source)
			ends_with_unescaped?(source, "$") || ends_with_unescaped?(source, "\\z") || ends_with_unescaped?(source, "\\Z")
		end

		# Strips leading inline option groups like (?i) or (?-mix) from regex sources.
		def strip_leading_option_groups(source)
			remaining = source.dup
			loop do
				match = remaining.match(/\A\(\?[a-z\-]+\)/)
				break unless match
				remaining = remaining[match[0].length..-1] || ""
			end
			remaining
		end

		# Returns true when the source ends with the suffix and it is not escaped.
		def ends_with_unescaped?(source, suffix)
			return false unless source.end_with?(suffix)
			index = source.length - suffix.length - 1
			backslash_count = 0
			while index >= 0 && source[index] == "\\"
				backslash_count += 1
				index -= 1
			end
			backslash_count.even?
		end

		# Raises when the value contains newline characters.
		def assert_no_newline!(label, value)
			return unless value.is_a?(String)
			if value.include?("\n") || value.include?("\r")
				raise ConfigurationError, "#{label} cannot contain newlines"
			end
		end

		# Normalises a single-character string by stripping whitespace and validating non-emptiness.
		def normalise_single_char!(label, value)
			unless value.is_a?(String)
				raise ConfigurationError, "#{label} must be a single-character string"
			end
			assert_no_newline!(label, value)
			stripped = value.strip
			if stripped == ""
				raise ConfigurationError, "#{label} cannot be empty"
			end
			unless stripped.length == 1
				raise ConfigurationError, "#{label} must be a single-character string"
			end
			stripped
		end

		# Ensures the supplied value is a single-character string.
		def validate_single_char!(label, value)
			unless value.is_a?(String) && value.length == 1
				raise ConfigurationError, "#{label} must be a single-character string"
			end
			assert_no_newline!(label, value)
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
	end
end
