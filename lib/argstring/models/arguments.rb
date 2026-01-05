# frozen_string_literal: true

module Argstring
	class Arguments
		attr_reader :valid, :errors, :all, :positional, :named, :flags
		attr_reader :position, :name, :flag

		def initialize(valid:, errors:, all:, positional:, named:, flags:, position:, name:, flag:)
			@valid = valid
			@errors = errors
			@all = all
			@positional = positional
			@named = named
			@flags = flags
			@position = position
			@name = name
			@flag = flag
		end

		def valid?
			@valid
		end

		# Human-readable errors
		def error_messages
			@errors.map(&:to_s)
		end
	end
end
