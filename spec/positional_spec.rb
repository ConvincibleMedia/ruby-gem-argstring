# frozen_string_literal: true

require "spec_helper"

RSpec.describe Argstring::Parser do
	it "when positional=true and flags=true, positional tokens produce both positional and flag arguments" do
		parser = described_class.new(positional: true, flags: true)
		result = parser.parse("x y")

		expect(result.valid?).to eq(true)

		expect(result.position[1].text).to eq("x")
		expect(result.position[2].text).to eq("y")

		expect(result.flag["x"]).to eq(true)
		expect(result.flag["y"]).to eq(true)

		expect(result.positional.length).to eq(2)
		expect(result.flags.length).to eq(2)
	end

	it "when positional=true and flags=false, only positional arguments are produced" do
		parser = described_class.new(positional: true, flags: false)
		result = parser.parse("x y")

		expect(result.valid?).to eq(true)
		expect(result.position[1].text).to eq("x")
		expect(result.flag).to eq({})
		expect(result.flags).to eq([])
	end

	it "when positional=false and flags=true, positional tokens become flags only" do
		parser = described_class.new(positional: false, flags: true)
		result = parser.parse("x y")

		expect(result.valid?).to eq(true)
		expect(result.position).to eq({})
		expect(result.flag["x"]).to eq(true)
		expect(result.flag["y"]).to eq(true)
	end

	it "when positional=false and flags=false, positional tokens are ignored (named still parsed)" do
		parser = described_class.new(positional: false, flags: false)
		result = parser.parse("x a=b y")

		expect(result.valid?).to eq(true)
		expect(result.position).to eq({})
		expect(result.flag).to eq({})
		expect(result.name["a"].text).to eq("b")
	end

	it "removes pattern-identified flags from the positional list" do
		parser = described_class.new(flags: /^--/)
		result = parser.parse("activate --robot 17 --fast")

		expect(result.valid?).to eq(true)

		expect(result.position[1].text).to eq("activate")
		expect(result.position[2].text).to eq("17")
		expect(result.positional.length).to eq(2)

		expect(result.flag["robot"]).to eq(true)
		expect(result.flag["fast"]).to eq(true)
	end

	it "drops matched flags when the stripped candidate is empty" do
		parser = described_class.new(flags: /^--/)
		result = parser.parse("-- --go")

		expect(result.valid?).to eq(true)
		expect(result.position).to eq({})
		expect(result.flag["go"]).to eq(true)
		expect(result.flags.length).to eq(1)
	end

	it "when positional=false and flags use patterns, only matching tokens are emitted as flags" do
		parser = described_class.new(positional: false, flags: /^--/)
		result = parser.parse("alpha --beta gamma --delta")

		expect(result.valid?).to eq(true)
		expect(result.position).to eq({})
		expect(result.flag["beta"]).to eq(true)
		expect(result.flag["delta"]).to eq(true)
		expect(result.flags.length).to eq(2)
	end
end
