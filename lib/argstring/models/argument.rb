# frozen_string_literal: true

module Argstring
	class Argument
		# kind: :positional, :named, :flag
		attr_reader :kind, :position, :name, :value, :values

		def initialize(kind:, position: nil, name: nil, value: nil, values: nil)
			@kind = kind
			@position = position
			@name = name
			@value = value
			@values = values || (value ? [value] : [])
		end
	end
end
