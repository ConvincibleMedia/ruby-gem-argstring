# frozen_string_literal: true

module ArgString
	# Represents a parsed argument and its resolved value(s), exposing the effective value as raw text.
	class Argument
		# kind: :positional, :named, :flag
		attr_reader :kind, :position, :name, :value, :values

		# Builds an argument; pass the parsed tokens and kind metadata.
		def initialize(kind:, position: nil, name: nil, value: nil, values: nil)
			@kind = kind
			@position = position
			@name = name
			@values = values || (value ? [value] : [])
			@value = extract_value_text(value, @values)
		end

		# Replaces the effective value while keeping the historical values list intact; pass a Value token or raw string.
		def replace_value(new_value)
			@value = extract_value_text(new_value, @values)
		end

		private

		# Returns the raw text for a Value token or string, falling back to the current values when needed.
		def extract_value_text(explicit_value, current_values)
			candidate = explicit_value
			if candidate.nil? && !current_values.empty?
				candidate = current_values.first
			end

			return nil if candidate.nil?

			candidate.respond_to?(:text) ? candidate.text : candidate
		end
	end
end
