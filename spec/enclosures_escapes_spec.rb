# frozen_string_literal: true

require "spec_helper"

RSpec.describe Argstring::Parser do
	it "allows backslash escaping of assignment to keep it positional" do
		parser = described_class.new(flags: false, positional: true)
		result = parser.parse(%q{a\=b})

		expect(result.valid?).to eq(true)
		expect(result.position[1].text).to eq("a=b")
		expect(result.name).to eq({})
	end

	it "allows backslash escaping inside an enclosed token" do
		parser = described_class.new(flags: false, positional: true)
		result = parser.parse(%q{"a \"quote\" b"})

		expect(result.valid?).to eq(true)
		expect(result.position[1].text).to eq(%q{a "quote" b})
	end

	it "allows escaping the escape character inside an enclosed token" do
		parser = described_class.new(flags: false, positional: true)
		result = parser.parse(%q{"use \\\ to escape"})

		expect(result.valid?).to eq(true)
		expect(result.position[1].text).to eq(%q{use \ to escape})
	end

	it "errors when an enclosed token has non-whitespace trailing characters after close" do
		parser = described_class.new(flags: false, positional: true)
		result = parser.parse(%q{"a"b})

		expect(result.valid?).to eq(false)
		expect(result.errors.join(" ")).to match(/Unexpected trailing characters/)
	end

	it "errors on unterminated enclosure within a segment" do
		parser = described_class.new(separator: ",", flags: false, positional: true)
		result = parser.parse(%q{a,"b,c})

		expect(result.valid?).to eq(false)
		expect(result.errors.join(" ")).to match(/Unterminated enclosure/)
	end
end
