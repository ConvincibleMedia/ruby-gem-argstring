# frozen_string_literal: true

module ArgString
	# Parser for arg strings; instantiate and call #parse to obtain structured arguments.
	class Parser
		# Builds a parser with a validated configuration; supply keyword arguments to override defaults.
		def initialize(separator: Config::WHITESPACE_SEPARATOR_SENTINEL, escape: "\\", assignment: ["="], enclosers: Config::DEFAULT_ENCLOSERS, duplicates: :last, flags: true, positional: true)
			config = Config.new(
				separator: separator,
				escape: escape,
				assignment: assignment,
				enclosers: enclosers,
				duplicates: duplicates,
				flags: flags,
				positional: positional
			)

			@rules = config.build_rules
			@segmenter = Lexer::Segmenter.new(@rules)
			@assignment_finder = Lexer::AssignmentFinder.new(@rules)
			@token_parser = Lexer::TokenParser.new(@rules)
		end

		# Parses the supplied string and returns an Arguments object, warning if parsing failed.
		def parse(argstring)
			result = parse_internal(argstring.to_s)
			unless result.valid?
				warn("ArgString: #{result.error_messages.join('; ')}")
			end
			result
		end

		private

		# Core parsing routine; converts the input string into typed arguments and collections.
		def parse_internal(argstring)
			errors = []
			builder = ArgumentsBuilder.new(@rules)

			segments = @segmenter.split(argstring, errors: errors)
			return build_invalid(errors) if errors.any?

			segments.each do |segment_raw|
				segment = segment_raw

				# Non-whitespace separator: ignore leading/trailing whitespace around segments.
				segment = segment.strip unless @rules.whitespace_separator?

				# Empty segment is allowed when separator is non-collapsing.
				if segment == ""
					if @rules.positional_enabled
						value_token = Value.new(text: "", raw: segment_raw, enclosed: false, enclosure: nil)
						apply_positional_and_flag_handling!(
							builder,
							value_token
						)
					end
					next
				end

				parsed = parse_segment(segment, raw_segment: segment_raw, errors: errors)
				return build_invalid(errors) if errors.any?

				if parsed[:kind] == :named
					builder.add_named(parsed[:name_token], parsed[:value_token])
					next
				end

				# Positional
				apply_positional_and_flag_handling!(
					builder,
					parsed[:value_token]
				)
			end

			builder.build(valid: true, errors: [])
		end

		# Builds a minimal invalid Arguments object from a set of errors.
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

		# Parses a segment into either a named argument or a positional value token.
		def parse_segment(segment, raw_segment:, errors:)
			assignment_matches = @assignment_finder.matches(segment, errors: errors)
			return nil if errors.any?

			# No assignment operators => positional
			if assignment_matches.length == 0
				value_token = @token_parser.parse_value(segment, raw: raw_segment, errors: errors)
				return nil if errors.any?
				return { kind: :positional, value_token: value_token }
			end

			# More than one assignment operator in a single segment is always invalid
			if assignment_matches.length > 1
				errors << ParseError.new(
					code: :multiple_assignment,
					message: "Multiple assignment operators in one argument",
					raw: segment
				)
				return nil
			end

			# Exactly one assignment operator
			match = assignment_matches[0]
			idx = match[:index]
			length = match[:length]

			# If the entire segment is just the assignment operator, treat it as a positional literal.
			# This allows the assignment operator itself to be used as a positional/flag.
			if segment.length == length
				value_token = @token_parser.parse_value(segment, raw: raw_segment, errors: errors)
				return nil if errors.any?
				return { kind: :positional, value_token: value_token }
			end

			left_raw = segment[0...idx]
			right_raw = segment[(idx + length)..-1] || ""

			# Non-whitespace separator: ignore whitespace immediately around '=' (outside enclosures).
			unless @rules.whitespace_separator?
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

		# Applies positional/flag rules for a positional token and updates the Arguments builder.
		def apply_positional_and_flag_handling!(builder, value_token)
			if @rules.flags_all_positionals?
				if @rules.positional_enabled
					builder.add_positional(value_token)
				end
				builder.add_flag(value_token)
				return
			end

			if @rules.flags_pattern?
				flag_match = @rules.flag_name_from_candidate(value_token.text)
				if flag_match == @rules.flag_drop_marker
					return
				end
				unless flag_match.nil?
					builder.add_flag(value_token, flag_name_text: flag_match)
					return
				end
				if @rules.positional_enabled
					builder.add_positional(value_token)
				end
				return
			end

			builder.add_positional(value_token) if @rules.positional_enabled
		end
	end
end
