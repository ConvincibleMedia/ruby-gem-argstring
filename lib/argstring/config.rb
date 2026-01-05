# frozen_string_literal: true

module Argstring
	class Config
		DEFAULT_ENCLOSERS = [{ open: '"', close: '"' }, { open: "'", close: "'" }].freeze
		WHITESPACE_SEPARATOR_SENTINEL = /\s/

		attr_reader :separator, :escape, :assignment, :enclosers, :duplicates, :flags_enabled, :positional_enabled

		def initialize(separator: WHITESPACE_SEPARATOR_SENTINEL, escape: "\\", assignment: ["="], enclosers: DEFAULT_ENCLOSERS, duplicates: :last, flags: true, positional: true)
			@separator = separator
			@escape = escape
			@assignment = assignment
			@enclosers = enclosers
			@duplicates = duplicates
			@flags_enabled = flags
			@positional_enabled = positional

			validate!
		end

		def whitespace_separator?
			@separator.is_a?(Regexp) && @separator == WHITESPACE_SEPARATOR_SENTINEL
		end

		def escape_enabled?
			@escape && @escape != ""
		end

		def whitespace_char?(ch)
			!!(ch =~ /\s/)
		end

		def encloser_open_pair_for(ch)
			@enclosers.find { |pair| pair[:open] == ch }
		end

		def separator_boundary_at?(string, index)
			ch = string[index]
			return whitespace_char?(ch) if whitespace_separator?
			ch == @separator
		end

		private

		def validate!
			validate_separator!
			validate_escape!
			validate_assignment!
			validate_enclosers!
			validate_duplicates!
			validate_character_uniqueness!
		end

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

		def validate_escape!
			return if @escape.nil? || @escape == ""
			validate_single_char!("escape", @escape)
		end

		def validate_assignment!
			unless @assignment.is_a?(Array)
				raise ConfigurationError, "assignment must be an array of single-character strings"
			end
			@assignment.each { |ch| validate_single_char!("assignment operator", ch) }
		end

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

		def validate_duplicates!
			unless [:first, :last].include?(@duplicates)
				raise ConfigurationError, "duplicates must be :first or :last"
			end
		end

		def validate_single_char!(label, value)
			unless value.is_a?(String) && value.length == 1
				raise ConfigurationError, "#{label} must be a single-character string"
			end
		end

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