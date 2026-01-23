# frozen_string_literal: true

module Argstring
	# Configuration object for the parser; instantiate with keyword arguments to adjust parsing behaviour.
	class Config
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
			@escape && @escape != ""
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

		# Returns the flag name for a candidate token when it matches a flag pattern, or nil otherwise.
		def flag_name_from_candidate(text)
			return nil unless flags_pattern?

			@flag_patterns.each do |pattern|
				if pattern.is_a?(Regexp)
					match = pattern.match(text)
					next unless match
					extracted_name = flag_name_from_regexp(pattern, match, text)
					return extracted_name unless extracted_name.nil?
					next
				end

				return text if pattern == text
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
			validate_character_uniqueness!
		end

		# Ensures the separator is either the whitespace sentinel or a single non-whitespace character.
		def validate_separator!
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
			return if @escape.nil? || @escape == ""
			validate_single_char!("escape", @escape)
		end

		# Ensures assignment operators are provided as single-character strings.
		def validate_assignment!
			unless @assignment.is_a?(Array)
				raise ConfigurationError, "assignment must be an array of single-character strings"
			end
			@assignment.each { |ch| validate_single_char!("assignment operator", ch) }
		end

		# Ensures enclosers are well-formed and have single-character open/close values.
		def validate_enclosers!
			unless @enclosers.is_a?(Array)
				raise ConfigurationError, "enclosers must be an array of {open:, close:} hashes"
			end

			@enclosers.each do |pair|
				unless pair.is_a?(Hash) && pair.key?(:open) && pair.key?(:close)
					raise ConfigurationError, "each encloser must be a hash with keys :open and :close"
				end
				validate_single_char!("encloser open", pair[:open])
				validate_single_char!("encloser close", pair[:close])
				if pair[:open] == "" || pair[:close] == ""
					raise ConfigurationError, "encloser open/close cannot be empty"
				end
			end
		end

		# Ensures duplicates mode is one of the supported options.
		def validate_duplicates!
			unless [:first, :last].include?(@duplicates)
				raise ConfigurationError, "duplicates must be :first or :last"
			end
		end

		# Ensures the flags setting is a boolean or a String/Regexp (including arrays of those).
		def validate_flags!
			case @flags_setting
			when true
				@flags_mode = :all
				@flag_patterns = []
			when false
				@flags_mode = :none
				@flag_patterns = []
			when String, Regexp
				@flags_mode = :pattern
				@flag_patterns = [@flags_setting]
			when Array
				unless @flags_setting.all? { |pattern| pattern.is_a?(String) || pattern.is_a?(Regexp) }
					raise ConfigurationError, "flags must be true/false, a String/Regexp, or an array of Strings/Regexps"
				end
				@flags_mode = :pattern
				@flag_patterns = @flags_setting.dup
			else
				raise ConfigurationError, "flags must be true/false, a String/Regexp, or an array of Strings/Regexps"
			end

			@flags_enabled = !flags_disabled?
		end

		# Returns the flag name derived from a regex match using the extraction rules.
		def flag_name_from_regexp(pattern, match, text)
			if pattern.names.include?("flag")
				return match[:flag]
			end

			if regex_prefix_definition?(pattern)
				return nil unless match.begin(0) == 0
				remainder = text[match[0].length..-1] || ""
				return nil if remainder == ""
				return remainder
			end

			if regex_suffix_definition?(pattern)
				return nil unless match.end(0) == text.length
				remainder = text[0...-match[0].length]
				return nil if remainder == ""
				return remainder
			end

			text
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

		# Ensures the supplied value is a single-character string.
		def validate_single_char!(label, value)
			unless value.is_a?(String) && value.length == 1
				raise ConfigurationError, "#{label} must be a single-character string"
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

			all = chars + encloser_chars
			if all.uniq.length != all.length
				raise ConfigurationError, "separator/escape/assignment/enclosers must use unique characters (except open==close within an encloser pair)"
			end
		end
	end
end
