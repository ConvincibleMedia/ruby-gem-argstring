# frozen_string_literal: true

require "spec_helper"

RSpec.describe Argstring::Parser do
	it "flags for enclosed positional tokens preserve enclosure metadata on the Name token" do
		parser = described_class.new(positional: true, flags: true)
		result = parser.parse(%q{"hello world"})

		expect(result.valid?).to eq(true)
		expect(result.flag["hello world"]).to eq(true)

		flag_arg = result.flags.first
		expect(flag_arg.name.enclosed?).to eq(true)
		expect(flag_arg.name.enclosure).to eq({ open: '"', close: '"' })
	end

	it "supports arrays of string and regex flag patterns" do
		parser = described_class.new(flags: ["easy", "fast", /^--/])
		result = parser.parse("activate robot fast 17 powerful --now")

		expect(result.valid?).to eq(true)

		expect(result.position[1].text).to eq("activate")
		expect(result.position[2].text).to eq("robot")
		expect(result.position[3].text).to eq("17")
		expect(result.position[4].text).to eq("powerful")
		expect(result.positional.length).to eq(4)

		expect(result.flag["fast"]).to eq(true)
		expect(result.flag["now"]).to eq(true)
		expect(result.flags.length).to eq(2)
	end

	it "uses the named flag capture when present" do
		parser = described_class.new(flags: /^_(?<flag>\w+)_/)
		result = parser.parse("_fast_ run")

		expect(result.valid?).to eq(true)
		expect(result.flag["fast"]).to eq(true)
		expect(result.position[1].text).to eq("run")
	end

	it "strips whitespace from extracted candidate flags" do
		parser = described_class.new(flags: /^(?<flag>\s*fast\s*)$/)
		result = parser.parse(%q{"  fast  "})

		expect(result.valid?).to eq(true)
		expect(result.position).to eq({})
		expect(result.flag["fast"]).to eq(true)
	end

	it "strips suffix matches when the regex is end-anchored" do
		parser = described_class.new(flags: /-on$/)
		result = parser.parse("lights-on")

		expect(result.valid?).to eq(true)
		expect(result.position).to eq({})
		expect(result.flag["lights"]).to eq(true)
	end

	it "uses the regex match as the flag name for non-prefix or non-suffix regexes" do
		parser = described_class.new(flags: /fast/)
		result = parser.parse("--fast--")

		expect(result.valid?).to eq(true)
		expect(result.position).to eq({})
		expect(result.flag["fast"]).to eq(true)
	end
end
