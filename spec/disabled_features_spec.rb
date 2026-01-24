# frozen_string_literal: true

require "spec_helper"

RSpec.describe Argstring::Parser do
	# These cases exercise every permutation of disabled separator/escape/assignment/enclosers/flags.
	# Each case uses the same input and asserts the parsed output explicitly.
	INPUT = 'alpha=bravo "charlie delta" echo\\\\foxtrot'
	ALPHA = "alpha=bravo"
	CHARLIE_ENCLOSED = "charlie delta"
	CHARLIE_SPLIT_LEFT = '"charlie'
	CHARLIE_SPLIT_RIGHT = 'delta"'
	ECHO_ESCAPED = 'echo\\foxtrot'
	ECHO_LITERAL = 'echo\\\\foxtrot'
	FULL_ESCAPED = 'alpha=bravo "charlie delta" echo\\foxtrot'
	FULL_LITERAL = 'alpha=bravo "charlie delta" echo\\\\foxtrot'
	VALUE_ESCAPED = 'bravo "charlie delta" echo\\foxtrot'
	VALUE_LITERAL = 'bravo "charlie delta" echo\\\\foxtrot'

	# Returns positional argument texts in encounter order for clearer expectations.
	def positional_texts(result)
		result.positional.map { |arg| arg.value.text }
	end

	# Returns flag names in encounter order for clearer expectations.
	def flag_texts(result)
		result.flags.map { |arg| arg.name.text }
	end

	# Returns a plain hash of named argument values for clearer expectations.
	def named_texts(result)
		result.name.each_with_object({}) { |(key, value), out| out[key] = value.text }
	end

	cases = [
		{
			name: "separator on, escape on, assignment on, enclosers on, flags on",
			config: {},
			expected_positionals: [CHARLIE_ENCLOSED, ECHO_ESCAPED],
			expected_named: { "alpha" => "bravo" },
			expected_flags: [CHARLIE_ENCLOSED, ECHO_ESCAPED]
		},
		{
			name: "separator on, escape on, assignment on, enclosers on, flags off",
			config: { flags: false },
			expected_positionals: [CHARLIE_ENCLOSED, ECHO_ESCAPED],
			expected_named: { "alpha" => "bravo" },
			expected_flags: []
		},
		{
			name: "separator on, escape on, assignment on, enclosers off, flags on",
			config: { enclosers: false },
			expected_positionals: [CHARLIE_SPLIT_LEFT, CHARLIE_SPLIT_RIGHT, ECHO_ESCAPED],
			expected_named: { "alpha" => "bravo" },
			expected_flags: [CHARLIE_SPLIT_LEFT, CHARLIE_SPLIT_RIGHT, ECHO_ESCAPED]
		},
		{
			name: "separator on, escape on, assignment on, enclosers off, flags off",
			config: { enclosers: false, flags: false },
			expected_positionals: [CHARLIE_SPLIT_LEFT, CHARLIE_SPLIT_RIGHT, ECHO_ESCAPED],
			expected_named: { "alpha" => "bravo" },
			expected_flags: []
		},
		{
			name: "separator on, escape off, assignment on, enclosers on, flags on",
			config: { escape: false },
			expected_positionals: [CHARLIE_ENCLOSED, ECHO_LITERAL],
			expected_named: { "alpha" => "bravo" },
			expected_flags: [CHARLIE_ENCLOSED, ECHO_LITERAL]
		},
		{
			name: "separator on, escape off, assignment on, enclosers on, flags off",
			config: { escape: false, flags: false },
			expected_positionals: [CHARLIE_ENCLOSED, ECHO_LITERAL],
			expected_named: { "alpha" => "bravo" },
			expected_flags: []
		},
		{
			name: "separator on, escape off, assignment on, enclosers off, flags on",
			config: { escape: false, enclosers: false },
			expected_positionals: [CHARLIE_SPLIT_LEFT, CHARLIE_SPLIT_RIGHT, ECHO_LITERAL],
			expected_named: { "alpha" => "bravo" },
			expected_flags: [CHARLIE_SPLIT_LEFT, CHARLIE_SPLIT_RIGHT, ECHO_LITERAL]
		},
		{
			name: "separator on, escape off, assignment on, enclosers off, flags off",
			config: { escape: false, enclosers: false, flags: false },
			expected_positionals: [CHARLIE_SPLIT_LEFT, CHARLIE_SPLIT_RIGHT, ECHO_LITERAL],
			expected_named: { "alpha" => "bravo" },
			expected_flags: []
		},
		{
			name: "separator on, escape on, assignment off, enclosers on, flags on",
			config: { assignment: false },
			expected_positionals: [ALPHA, CHARLIE_ENCLOSED, ECHO_ESCAPED],
			expected_named: {},
			expected_flags: [ALPHA, CHARLIE_ENCLOSED, ECHO_ESCAPED]
		},
		{
			name: "separator on, escape on, assignment off, enclosers on, flags off",
			config: { assignment: false, flags: false },
			expected_positionals: [ALPHA, CHARLIE_ENCLOSED, ECHO_ESCAPED],
			expected_named: {},
			expected_flags: []
		},
		{
			name: "separator on, escape on, assignment off, enclosers off, flags on",
			config: { assignment: false, enclosers: false },
			expected_positionals: [ALPHA, CHARLIE_SPLIT_LEFT, CHARLIE_SPLIT_RIGHT, ECHO_ESCAPED],
			expected_named: {},
			expected_flags: [ALPHA, CHARLIE_SPLIT_LEFT, CHARLIE_SPLIT_RIGHT, ECHO_ESCAPED]
		},
		{
			name: "separator on, escape on, assignment off, enclosers off, flags off",
			config: { assignment: false, enclosers: false, flags: false },
			expected_positionals: [ALPHA, CHARLIE_SPLIT_LEFT, CHARLIE_SPLIT_RIGHT, ECHO_ESCAPED],
			expected_named: {},
			expected_flags: []
		},
		{
			name: "separator on, escape off, assignment off, enclosers on, flags on",
			config: { assignment: false, escape: false },
			expected_positionals: [ALPHA, CHARLIE_ENCLOSED, ECHO_LITERAL],
			expected_named: {},
			expected_flags: [ALPHA, CHARLIE_ENCLOSED, ECHO_LITERAL]
		},
		{
			name: "separator on, escape off, assignment off, enclosers on, flags off",
			config: { assignment: false, escape: false, flags: false },
			expected_positionals: [ALPHA, CHARLIE_ENCLOSED, ECHO_LITERAL],
			expected_named: {},
			expected_flags: []
		},
		{
			name: "separator on, escape off, assignment off, enclosers off, flags on",
			config: { assignment: false, escape: false, enclosers: false },
			expected_positionals: [ALPHA, CHARLIE_SPLIT_LEFT, CHARLIE_SPLIT_RIGHT, ECHO_LITERAL],
			expected_named: {},
			expected_flags: [ALPHA, CHARLIE_SPLIT_LEFT, CHARLIE_SPLIT_RIGHT, ECHO_LITERAL]
		},
		{
			name: "separator on, escape off, assignment off, enclosers off, flags off",
			config: { assignment: false, escape: false, enclosers: false, flags: false },
			expected_positionals: [ALPHA, CHARLIE_SPLIT_LEFT, CHARLIE_SPLIT_RIGHT, ECHO_LITERAL],
			expected_named: {},
			expected_flags: []
		},
		{
			name: "separator off, escape on, assignment on, enclosers on, flags on",
			config: { separator: false },
			expected_positionals: [],
			expected_named: { "alpha" => VALUE_ESCAPED },
			expected_flags: []
		},
		{
			name: "separator off, escape on, assignment on, enclosers on, flags off",
			config: { separator: false, flags: false },
			expected_positionals: [],
			expected_named: { "alpha" => VALUE_ESCAPED },
			expected_flags: []
		},
		{
			name: "separator off, escape on, assignment on, enclosers off, flags on",
			config: { separator: false, enclosers: false },
			expected_positionals: [],
			expected_named: { "alpha" => VALUE_ESCAPED },
			expected_flags: []
		},
		{
			name: "separator off, escape on, assignment on, enclosers off, flags off",
			config: { separator: false, enclosers: false, flags: false },
			expected_positionals: [],
			expected_named: { "alpha" => VALUE_ESCAPED },
			expected_flags: []
		},
		{
			name: "separator off, escape off, assignment on, enclosers on, flags on",
			config: { separator: false, escape: false },
			expected_positionals: [],
			expected_named: { "alpha" => VALUE_LITERAL },
			expected_flags: []
		},
		{
			name: "separator off, escape off, assignment on, enclosers on, flags off",
			config: { separator: false, escape: false, flags: false },
			expected_positionals: [],
			expected_named: { "alpha" => VALUE_LITERAL },
			expected_flags: []
		},
		{
			name: "separator off, escape off, assignment on, enclosers off, flags on",
			config: { separator: false, escape: false, enclosers: false },
			expected_positionals: [],
			expected_named: { "alpha" => VALUE_LITERAL },
			expected_flags: []
		},
		{
			name: "separator off, escape off, assignment on, enclosers off, flags off",
			config: { separator: false, escape: false, enclosers: false, flags: false },
			expected_positionals: [],
			expected_named: { "alpha" => VALUE_LITERAL },
			expected_flags: []
		},
		{
			name: "separator off, escape on, assignment off, enclosers on, flags on",
			config: { separator: false, assignment: false },
			expected_positionals: [FULL_ESCAPED],
			expected_named: {},
			expected_flags: [FULL_ESCAPED]
		},
		{
			name: "separator off, escape on, assignment off, enclosers on, flags off",
			config: { separator: false, assignment: false, flags: false },
			expected_positionals: [FULL_ESCAPED],
			expected_named: {},
			expected_flags: []
		},
		{
			name: "separator off, escape on, assignment off, enclosers off, flags on",
			config: { separator: false, assignment: false, enclosers: false },
			expected_positionals: [FULL_ESCAPED],
			expected_named: {},
			expected_flags: [FULL_ESCAPED]
		},
		{
			name: "separator off, escape on, assignment off, enclosers off, flags off",
			config: { separator: false, assignment: false, enclosers: false, flags: false },
			expected_positionals: [FULL_ESCAPED],
			expected_named: {},
			expected_flags: []
		},
		{
			name: "separator off, escape off, assignment off, enclosers on, flags on",
			config: { separator: false, assignment: false, escape: false },
			expected_positionals: [FULL_LITERAL],
			expected_named: {},
			expected_flags: [FULL_LITERAL]
		},
		{
			name: "separator off, escape off, assignment off, enclosers on, flags off",
			config: { separator: false, assignment: false, escape: false, flags: false },
			expected_positionals: [FULL_LITERAL],
			expected_named: {},
			expected_flags: []
		},
		{
			name: "separator off, escape off, assignment off, enclosers off, flags on",
			config: { separator: false, assignment: false, escape: false, enclosers: false },
			expected_positionals: [FULL_LITERAL],
			expected_named: {},
			expected_flags: [FULL_LITERAL]
		},
		{
			name: "separator off, escape off, assignment off, enclosers off, flags off",
			config: { separator: false, assignment: false, escape: false, enclosers: false, flags: false },
			expected_positionals: [FULL_LITERAL],
			expected_named: {},
			expected_flags: []
		}
	]

	cases.each do |case_data|
		it "parses with #{case_data[:name]}" do
			parser = described_class.new(**case_data[:config])
			result = parser.parse(INPUT)

			expect(result.valid?).to eq(true)
			expect(positional_texts(result)).to eq(case_data[:expected_positionals])
			expect(named_texts(result)).to eq(case_data[:expected_named])
			expect(flag_texts(result)).to eq(case_data[:expected_flags])
		end
	end
end
