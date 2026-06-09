# frozen_string_literal: true

module ArgString
	class Config
		# Shared validation helpers for configuration normalisation; validators check inputs and raise without mutating them.
		module Validation
			private

			# Raises when the value contains newline characters.
			def validate_no_newline!(label, value)
				return unless value.is_a?(String)
				if value.include?("\n") || value.include?("\r")
					raise ConfigurationError, "#{label} cannot contain newlines"
				end
			end

			# Raises when the supplied value is nil, keeping error messages consistent across settings.
			def validate_not_nil!(label, value)
				return unless value.nil?
				raise ConfigurationError, "#{label} cannot be nil"
			end

			# Ensures the supplied value is a single-character string.
			def validate_single_char!(label, value)
				unless value.is_a?(String) && value.length == 1
					raise ConfigurationError, "#{label} must be a single-character string"
				end
				validate_no_newline!(label, value)
			end

			# Ensures the supplied enclosers collection is an array.
			def validate_encloser_collection!(value)
				return if value.is_a?(Array)
				raise ConfigurationError, "enclosers must be a {open:, close:} hash or an array of such hashes"
			end

			# Ensures the supplied encloser pair provides :open and :close keys.
			def validate_encloser_pair!(pair)
				return if pair.is_a?(Hash) && pair.key?(:open) && pair.key?(:close)
				raise ConfigurationError, "each encloser must be a hash with keys :open and :close"
			end

			# Ensures the configured duplicate-handling mode is supported.
			def validate_duplicates_mode!(value)
				return if [:first, :last].include?(value)
				raise ConfigurationError, "duplicates must be :first or :last"
			end
		end
	end
end
