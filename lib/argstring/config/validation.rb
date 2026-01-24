# frozen_string_literal: true

module Argstring
	class Config
		# Shared validation helpers for configuration normalisation.
		module Validation
			private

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
		end
	end
end
