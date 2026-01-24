# frozen_string_literal: true

module Argstring
	# Provides supporting classes used by Parser for argument construction.
	class Parser
		# Builds Arguments collections while keeping hashes and arrays consistent.
		class ArgumentsBuilder
			# Prepares a builder with the parser rules that govern duplicate handling.
			def initialize(rules)
				@rules = rules
				@all_arguments = []
				@positional_arguments = []
				@named_arguments = []
				@flag_arguments = []
				@position_index = 0
				@position_hash = {}
				@name_hash = {}
				@flag_hash = {}
				@named_argument_index = {}
			end

			# Adds a positional argument and returns the updated position index.
			def add_positional(value_token)
				@position_index += 1
				positional_argument = Argument.new(kind: :positional, position: @position_index, value: value_token, values: [value_token])
				@all_arguments << positional_argument
				@positional_arguments << positional_argument
				@position_hash[@position_index] = value_token
				@position_index
			end

			# Adds a flag argument derived from the supplied value token.
			def add_flag(value_token, flag_name_text: nil)
				flag_name_text ||= value_token.text
				flag_name = Name.new(
					text: flag_name_text,
					raw: value_token.raw,
					enclosed: value_token.enclosed?,
					enclosure: value_token.enclosure
				)
				flag_value = Value.new(text: "true", raw: "true", enclosed: false, enclosure: nil)
				flag_argument = Argument.new(kind: :flag, name: flag_name, value: flag_value, values: [flag_value])
				@all_arguments << flag_argument
				@flag_arguments << flag_argument
				@flag_hash[flag_name.text] = true
				flag_argument
			end

			# Inserts or updates a named argument, respecting duplicate-handling rules.
			def add_named(name_token, value_token)
				key = name_token.text
				existing = @named_argument_index[key]

				if existing.nil?
					argument = Argument.new(kind: :named, name: name_token, value: value_token, values: [value_token])
					@all_arguments << argument
					@named_arguments << argument
					@named_argument_index[key] = argument
					@name_hash[key] = value_token
					return argument
				end

				if @rules.duplicates == :first
					existing.values << value_token
					@name_hash[key] = existing.values.first
					return existing
				end

				existing.values.unshift(value_token)
				existing.replace_value(value_token)
				@name_hash[key] = existing.values.first
				existing
			end

			# Builds the final Arguments object for the parse result.
			def build(valid:, errors:)
				Arguments.new(
					valid: valid,
					errors: errors,
					all: @all_arguments,
					positional: @positional_arguments,
					named: @named_arguments,
					flags: @flag_arguments,
					position: @position_hash,
					name: @name_hash,
					flag: @flag_hash
				)
			end
		end
	end
end
