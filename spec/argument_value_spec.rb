# frozen_string_literal: true

require "spec_helper"

RSpec.describe ArgString::Parser do
	# Returns the first argument from a collection matching the supplied kind/name, to keep expectations focused.
	def find_argument(arguments, kind:, name: nil)
		arguments.find { |arg| arg.kind == kind && (name.nil? || arg.name&.text == name) }
	end

	it "exposes raw value text via value while retaining Value tokens in values" do
		parser = described_class.new(flags: /^--/)
		result = parser.parse('alpha beta=bravo "charlie delta"=echo --flag')

		expect(result.valid?).to eq(true)

		positional = find_argument(result.positional, kind: :positional)
		expect(positional.value).to eq("alpha")
		expect(positional.values.map(&:text)).to eq(["alpha"])

		named = find_argument(result.named, kind: :named, name: "beta")
		expect(named.value).to eq("bravo")
		expect(named.values.map(&:text)).to eq(["bravo"])

		named_enclosed = find_argument(result.named, kind: :named, name: "charlie delta")
		expect(named_enclosed.value).to eq("echo")
		expect(named_enclosed.values.map(&:text)).to eq(["echo"])

		flag = find_argument(result.flags, kind: :flag, name: "flag")
		expect(flag.value).to eq("true")
		expect(flag.values.map(&:text)).to eq(["true"])
	end

	it "keeps value aligned with the effective values order for duplicates" do
		parser = described_class.new(flags: false, positional: false, duplicates: :last)
		result = parser.parse("a=1 a=2 a=3")

		expect(result.valid?).to eq(true)

		argument = result.named.first
		expect(argument.value).to eq(argument.values.first.text)
		expect(argument.values.map(&:text)).to eq(["3", "2", "1"])
	end
end
