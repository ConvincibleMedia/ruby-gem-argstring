# frozen_string_literal: true

require "spec_helper"

RSpec.describe Argstring::Parser do
	it "duplicates :last makes the last value primary and prepends values" do
		parser = described_class.new(flags: false, positional: false, duplicates: :last)
		result = parser.parse("a=1 a=2 a=3")

		expect(result.valid?).to eq(true)
		expect(result.name["a"].text).to eq("3")

		arg = result.named.find { |a| a.name.text == "a" }
		expect(arg.value.text).to eq("3")
		expect(arg.values.map(&:text)).to eq(["3", "2", "1"])
	end

	it "duplicates :first keeps the first value primary and appends values" do
		parser = described_class.new(flags: false, positional: false, duplicates: :first)
		result = parser.parse("a=1 a=2 a=3")

		expect(result.valid?).to eq(true)
		expect(result.name["a"].text).to eq("1")

		arg = result.named.find { |a| a.name.text == "a" }
		expect(arg.value.text).to eq("1")
		expect(arg.values.map(&:text)).to eq(["1", "2", "3"])
	end
end
