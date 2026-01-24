# frozen_string_literal: true

module Argstring
	# Represents a parsed argument and its resolved value(s).
	class Argument
		# kind: :positional, :named, :flag
		attr_reader :kind, :position, :name, :value, :values

		# Builds an argument; pass the parsed tokens and kind metadata.
		def initialize(kind:, position: nil, name: nil, value: nil, values: nil)
			@kind = kind
			@position = position
			@name = name
			@value = value
			@values = values || (value ? [value] : [])
		end

		# Replaces the effective value while keeping the historical values list intact.
		def replace_value(new_value)
			@value = new_value
		end
	end
end
