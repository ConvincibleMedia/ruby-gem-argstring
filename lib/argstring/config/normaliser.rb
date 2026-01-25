# frozen_string_literal: true

module Argstring
	class Config
		# Generic normalisation helpers for Config; include it to convert inputs into consistent internal shapes.
		module Normaliser
			private

			# Returns true when the value is a string that becomes empty after trimming.
			def blank_string?(value)
				value.is_a?(String) && value.strip == ""
			end

			# Normalises settings that treat false or blank strings as disabled; supply an optional string label for newline errors.
			def normalise_disableable_setting!(label, value, disabled_value:, string_label: nil)
				validate_not_nil!(label, value)
				return disabled_value if value == false
				if value.is_a?(String)
					validate_no_newline!(string_label || label, value)
					return disabled_value if blank_string?(value)
				end
				value
			end

			# Normalises a single-character string by trimming and validating length.
			def normalise_single_char!(label, value)
				unless value.is_a?(String)
					raise ConfigurationError, "#{label} must be a single-character string"
				end
				validate_no_newline!(label, value)
				stripped = value.strip
				if stripped == ""
					raise ConfigurationError, "#{label} cannot be empty"
				end
				validate_single_char!(label, stripped)
				stripped
			end

			# Normalises a non-empty string by trimming and validating its contents.
			def normalise_non_empty_string!(label, value, allow_whitespace: false)
				unless value.is_a?(String)
					raise ConfigurationError, "#{label} must be a string"
				end
				validate_no_newline!(label, value)
				stripped = value.strip
				if stripped == ""
					raise ConfigurationError, "#{label} cannot be empty"
				end
				if !allow_whitespace && stripped =~ /\s/
					raise ConfigurationError, "#{label} cannot include whitespace"
				end
				stripped
			end

			# Normalises a disableable single-character setting into either the disabled value or a single character.
			def normalise_disableable_single_char_setting!(label, value, disabled_value:, string_label: nil)
				normalised = normalise_disableable_setting!(label, value, disabled_value: disabled_value, string_label: string_label)
				return normalised if normalised == disabled_value
				normalise_single_char!(label, normalised)
			end

			# Normalises a disableable setting into an array of non-empty strings, returning an empty array when disabled.
			def normalise_disableable_string_array_setting!(label, value, disabled_value:, string_label: nil, element_label: nil, allow_whitespace: false)
				element_label ||= string_label || label
				normalised = normalise_disableable_setting!(label, value, disabled_value: disabled_value, string_label: string_label)
				normalised = wrap_array(normalised)
				return [] if normalised.empty?
				normalised.map { |token| normalise_non_empty_string!(element_label, token, allow_whitespace: allow_whitespace) }
			end

			# Normalises a disableable setting into an array of single characters, returning an empty array when disabled.
			def normalise_disableable_single_char_array_setting!(label, value, disabled_value:, string_label: nil, element_label: nil)
				element_label ||= string_label || label
				normalised = normalise_disableable_setting!(label, value, disabled_value: disabled_value, string_label: string_label)
				normalised = wrap_array(normalised)
				return [] if normalised.empty?
				normalised.map { |character| normalise_single_char!(element_label, character) }
			end

			# Normalises enclosure definitions into an array of {open:, close:} hashes.
			def normalise_encloser_pairs!(value)
				normalised = normalise_disableable_setting!("enclosers", value, disabled_value: [])
				return [] if normalised == []

				collection = normalised.is_a?(Hash) ? [normalised] : normalised
				validate_encloser_collection!(collection)
				collection.map { |pair| normalise_encloser_pair!(pair) }
			end

			# Normalises a single encloser hash into a {open:, close:} pair with single-character values.
			def normalise_encloser_pair!(pair)
				validate_encloser_pair!(pair)
				{
					open: normalise_single_char!("encloser open", pair[:open]),
					close: normalise_single_char!("encloser close", pair[:close])
				}
			end

			# Normalises flag patterns into an array, raising when any pattern is invalid.
			def normalise_flag_patterns!(value)
				patterns = wrap_array(value)
				return [] if patterns.empty?
				patterns.map { |pattern| normalise_flag_pattern!(pattern) }
			end

			# Normalises a single flag pattern, allowing regexps and stripping string patterns.
			def normalise_flag_pattern!(pattern)
				return pattern if pattern.is_a?(Regexp)
				unless pattern.is_a?(String)
					raise ConfigurationError, "flags must be true/false, a String/Regexp, or an array of Strings/Regexps"
				end
				validate_no_newline!("flags string", pattern)
				stripped = pattern.strip
				if stripped == ""
					raise ConfigurationError, "flags strings cannot be empty"
				end
				stripped
			end

			# Normalises the flags setting into a mode and array of patterns.
			def normalise_flags_setting!(flags_setting)
				validate_not_nil!("flags", flags_setting)

				case flags_setting
				when true
					[:all, []]
				when false
					[:none, []]
				when String
					pattern = normalise_disableable_setting!("flags string", flags_setting, disabled_value: nil)
					return [:none, []] if pattern.nil?
					[:pattern, [normalise_flag_pattern!(pattern)]]
				else
					patterns = normalise_flag_patterns!(flags_setting)
					return [:none, []] if patterns.empty?
					[:pattern, patterns]
				end
			end

			# Wraps a non-array value in an array; nil becomes an empty array.
			def wrap_array(value)
				return [] if value.nil?
				return value if value.is_a?(Array)
				[value]
			end
		end
	end
end
