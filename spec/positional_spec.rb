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

	it "flags for enclosed positional tokens preserve enclosure metadata on the Name token" do
		parser = described_class.new(positional: true, flags: true)
		result = parser.parse(%q{"hello world"})

		expect(result.valid?).to eq(true)
		expect(result.flag["hello world"]).to eq(true)

		flag_arg = result.flags.first
		expect(flag_arg.name.enclosed?).to eq(true)
		expect(flag_arg.name.enclosure).to eq({ open: '"', close: '"' })
	end
end
