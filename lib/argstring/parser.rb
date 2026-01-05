# frozen_string_literal: true

module Argstring
	class Parser
		def initialize(separator: Config::WHITESPACE_SEPARATOR_SENTINEL, escape: "\\", assignment: ["="], enclosers: Config::DEFAULT_ENCLOSERS, duplicates: :last, flags: true, positional: true)
			@config = Config.new(
				separator: separator,
				escape: escape,
				assignment: assignment,
				enclosers: enclosers,
				duplicates: duplicates,
				flags: flags,
				positional: positional
			)

			@segmenter = Lexer::Segmenter.new(@config)
			@assignment_finder = Lexer::AssignmentFinder.new(@config)
			@token_parser = Lexer::TokenParser.new(@config)
		end

		def parse(argstring)
			result = parse_internal(argstring.to_s)
			unless result.valid?
				warn("Argstring: #{result.error_messages.join('; ')}")
			end
			result
		end

		private

		def parse_internal(argstring)
			errors = []
			all_args = []
			positional_args = []
			named_args = []
			flag_args = []

			position_hash = {}
			name_hash = {}
			flag_hash = {}

			segments = @segmenter.split(argstring, errors: errors)
			return build_invalid(errors) if errors.any?

			pos_index = 0

			segments.each do |segment_raw|
				segment = segment_raw

				# Non-whitespace separator: ignore leading/trailing whitespace around segments.
				segment = segment.strip unless @config.whitespace_separator?

				# Empty segment is allowed when separator is non-collapsing.
				if segment == ""
					if @config.positional_enabled
						pos_index += 1
						value_token = Value.new(text: "", raw: segment_raw, enclosed: false, enclosure: nil)
						pos_arg = Argument.new(kind: :positional, position: pos_index, value: value_token, values: [value_token])
						all_args << pos_arg
						positional_args << pos_arg
						position_hash[pos_index] = value_token

						add_flag_for_positional!(all_args, flag_args, flag_hash, value_token) if @config.flags_enabled
					end
					next
				end

				parsed = parse_segment(segment, raw_segment: segment_raw, errors: errors)
				return build_invalid(errors) if errors.any?

				if parsed[:kind] == :named
					upsert_named_argument!(
						all_args: all_args,
						named_args: named_args,
						name_hash: name_hash,
						name_token: parsed[:name_token],
						value_token: parsed[:value_token]
					)
					next
				end

				# Positional
				if @config.positional_enabled
					pos_index += 1
					value_token = parsed[:value_token]
					pos_arg = Argument.new(kind: :positional, position: pos_index, value: value_token, values: [value_token])
					all_args << pos_arg
					positional_args << pos_arg
					position_hash[pos_index] = value_token
				end

				add_flag_for_positional!(all_args, flag_args, flag_hash, parsed[:value_token]) if @config.flags_enabled
			end

			Arguments.new(
				valid: true,
				errors: [],
				all: all_args,
				positional: positional_args,
				named: named_args,
				flags: flag_args,
				position: position_hash,
				name: name_hash,
				flag: flag_hash
			)
		end

		def build_invalid(errors)
			Arguments.new(
				valid: false,
				errors: errors,
				all: [],
				positional: [],
				named: [],
				flags: [],
				position: {},
				name: {},
				flag: {}
			)
		end

		def parse_segment(segment, raw_segment:, errors:)
			assignment_indices = @assignment_finder.indices(segment, errors: errors)
			return nil if errors.any?

			# No assignment operators => positional
			if assignment_indices.length == 0
				value_token = @token_parser.parse_value(segment, raw: raw_segment, errors: errors)
				return nil if errors.any?
				return { kind: :positional, value_token: value_token }
			end

			# More than one assignment operator in a single segment is always invalid
			if assignment_indices.length > 1
				errors << ParseError.new(
					code: :multiple_assignment,
					message: "Multiple assignment operators in one argument",
					raw: segment
				)
				return nil
			end

			# Exactly one assignment operator
			idx = assignment_indices[0]

			# If the entire segment is just the assignment operator, treat it as a positional literal.
			# This allows '=' (or other configured assignment chars) to be used as a positional/flag.
			if segment.length == 1 && @config.assignment.include?(segment)
				value_token = @token_parser.parse_value(segment, raw: raw_segment, errors: errors)
				return nil if errors.any?
				return { kind: :positional, value_token: value_token }
			end

			left_raw = segment[0...idx]
			right_raw = segment[(idx + 1)..-1] || ""

			# Non-whitespace separator: ignore whitespace immediately around '=' (outside enclosures).
			unless @config.whitespace_separator?
				left_raw = left_raw.rstrip
				right_raw = right_raw.lstrip
			end

			if left_raw == ""
				errors << ParseError.new(
					code: :missing_name,
					message: "Missing name before assignment operator",
					raw: segment
				)
				return nil
			end

			if right_raw == ""
				errors << ParseError.new(
					code: :missing_value,
					message: "Missing value after assignment operator",
					raw: segment
				)
				return nil
			end

			name_token = @token_parser.parse_name(left_raw, raw: left_raw, errors: errors)
			return nil if errors.any?

			value_token = @token_parser.parse_value(right_raw, raw: right_raw, errors: errors)
			return nil if errors.any?

			{ kind: :named, name_token: name_token, value_token: value_token }
		end

		def add_flag_for_positional!(all_args, flag_args, flag_hash, positional_value_token)
			flag_name = Name.new(
				text: positional_value_token.text,
				raw: positional_value_token.raw,
				enclosed: positional_value_token.enclosed?,
				enclosure: positional_value_token.enclosure
			)
			flag_value = Value.new(text: "true", raw: "true", enclosed: false, enclosure: nil)
			flag_arg = Argument.new(kind: :flag, name: flag_name, value: flag_value, values: [flag_value])
			all_args << flag_arg
			flag_args << flag_arg
			flag_hash[flag_name.text] = true
		end

		def upsert_named_argument!(all_args:, named_args:, name_hash:, name_token:, value_token:)
			key = name_token.text
			existing = named_args.find { |a| a.name.text == key }

			if existing.nil?
				arg = Argument.new(kind: :named, name: name_token, value: value_token, values: [value_token])
				all_args << arg
				named_args << arg
				name_hash[key] = value_token
				return arg
			end

			if @config.duplicates == :first
				existing.values << value_token
				name_hash[key] = existing.value
				return existing
			end

			# :last
			existing.values.unshift(value_token)
			existing.instance_variable_set(:@value, value_token)
			name_hash[key] = existing.value
			existing
		end
	end
end
