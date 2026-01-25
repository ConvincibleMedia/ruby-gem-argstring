# frozen_string_literal: true

require "spec_helper"

RSpec.describe Argstring::Parser do
	it "fails on multiple assignment operators in one segment" do
		parser = described_class.new

		result = parser.parse("a=b=c")

		expect(result.valid?).to eq(false)
		expect(result.errors.first.code).to eq(:multiple_assignment)
	end

	it "fails on missing name" do
		parser = described_class.new

		result = parser.parse("=value")

		expect(result.valid?).to eq(false)
		expect(result.errors.first.code).to eq(:missing_name)
	end

	it "fails on missing value" do
		parser = described_class.new

		result = parser.parse("key=")

		expect(result.valid?).to eq(false)
		expect(result.errors.first.code).to eq(:missing_value)
	end

	it "fails on missing value with a multi-character assignment operator" do
		parser = described_class.new(assignment: "==")

		result = parser.parse("key==")

		expect(result.valid?).to eq(false)
		expect(result.errors.first.code).to eq(:missing_value)
	end

	it "fails on unterminated enclosure at top level" do
		parser = described_class.new

		result = parser.parse(%q{"unterminated})

		expect(result.valid?).to eq(false)
		expect(result.errors.first.message).to match(/Unterminated enclosure/)
	end

	it "fails on unterminated enclosure inside a segment" do
		parser = described_class.new(separator: ",")

		result = parser.parse(%q{a,"b,c})

		expect(result.valid?).to eq(false)
	end

	it "fails on garbage after enclosed token" do
		parser = described_class.new

		result = parser.parse(%q{"a"b})

		expect(result.valid?).to eq(false)
	end

	it "fails when enclosure close is escaped incorrectly" do
		parser = described_class.new

		result = parser.parse(%q{"abc\"})

		expect(result.valid?).to eq(false)
	end

	it "fails on missing name with a multi-character assignment operator" do
		parser = described_class.new(assignment: "==")

		result = parser.parse("==value")

		expect(result.valid?).to eq(false)
		expect(result.errors.first.code).to eq(:missing_name)
	end
end
