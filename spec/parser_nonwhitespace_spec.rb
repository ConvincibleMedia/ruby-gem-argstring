# frozen_string_literal: true

require "spec_helper"

RSpec.describe Argstring::Parser do
	context "with non-whitespace separator (comma)" do
		it "splits segments on comma and trims segment edges" do
			parser = described_class.new(separator: ",", flags: false, positional: true)
			result = parser.parse(" a , b,  c ")

			expect(result.valid?).to eq(true)
			expect(result.position[1].text).to eq("a")
			expect(result.position[2].text).to eq("b")
			expect(result.position[3].text).to eq("c")
		end

		it "allows empty positionals via consecutive separators" do
			parser = described_class.new(separator: ",", flags: false, positional: true)
			result = parser.parse("a,,b,")

			expect(result.valid?).to eq(true)
			expect(result.position[1].text).to eq("a")
			expect(result.position[2].text).to eq("")
			expect(result.position[3].text).to eq("b")
			expect(result.position[4].text).to eq("")
		end

		it "parses named args and ignores whitespace around assignment operator" do
			parser = described_class.new(separator: ",", flags: false, positional: true)
			result = parser.parse("arg1, a = b, arg2")

			expect(result.valid?).to eq(true)
			expect(result.position[1].text).to eq("arg1")
			expect(result.position[2].text).to eq("arg2")
			expect(result.name["a"].text).to eq("b")
		end

		it "treats 'a b = c' as named with spaced name when within one comma segment" do
			parser = described_class.new(separator: ",", flags: false, positional: true)
			result = parser.parse("x, a b = c, y")

			expect(result.valid?).to eq(true)
			expect(result.name["a b"].text).to eq("c")
			expect(result.position[1].text).to eq("x")
			expect(result.position[2].text).to eq("y")
		end

		it "does not remove internal whitespace unrelated to assignment parsing (positional segment keeps spaces)" do
			parser = described_class.new(separator: ",", flags: false, positional: true)
			result = parser.parse("a b c, d")

			expect(result.valid?).to eq(true)
			expect(result.position[1].text).to eq("a b c")
			expect(result.position[2].text).to eq("d")
		end

		it "errors on multiple assignment operators in a single comma segment" do
			parser = described_class.new(separator: ",", flags: false, positional: true)
			result = parser.parse("a=b=c, d")

			expect(result.valid?).to eq(false)
			expect(result.errors.join(" ")).to match(/Multiple assignment operators/)
		end

		it "allows '=' as a positional argument within comma-separated segments" do
			parser = described_class.new(separator: ",", flags: false, positional: true)
			result = parser.parse("a, =, b")

			expect(result.valid?).to eq(true)
			expect(result.position[1].text).to eq("a")
			expect(result.position[2].text).to eq("=")
			expect(result.position[3].text).to eq("b")
		end

		it "respects enclosures to include separators inside a token" do
			parser = described_class.new(separator: ",", flags: false, positional: true)
			result = parser.parse(%q{a,"b,c",d})

			expect(result.valid?).to eq(true)
			expect(result.position[1].text).to eq("a")
			expect(result.position[2].text).to eq("b,c")
			expect(result.position[3].text).to eq("d")
		end

		it "errors on missing value inside a comma segment (a=)" do
			parser = described_class.new(separator: ",", flags: false, positional: true)
			result = parser.parse("a=,b")

			expect(result.valid?).to eq(false)
			expect(result.errors.join(" ")).to match(/Missing value/)
		end

		it "errors on missing name inside a comma segment (=b)" do
			parser = described_class.new(separator: ",", flags: false, positional: true)
			result = parser.parse("=b,c")

			expect(result.valid?).to eq(false)
			expect(result.errors.join(" ")).to match(/Missing name/)
		end
	end

	context "with multi-character separator (double pipe)" do
		it "splits segments on the separator" do
			parser = described_class.new(separator: "||", flags: false, positional: true)
			result = parser.parse("pos1||pos2||pos3")

			expect(result.valid?).to eq(true)
			expect(result.position[1].text).to eq("pos1")
			expect(result.position[2].text).to eq("pos2")
			expect(result.position[3].text).to eq("pos3")
		end

		it "allows empty positionals via consecutive separators" do
			parser = described_class.new(separator: "||", flags: false, positional: true)
			result = parser.parse("a||||b||")

			expect(result.valid?).to eq(true)
			expect(result.position[1].text).to eq("a")
			expect(result.position[2].text).to eq("")
			expect(result.position[3].text).to eq("b")
			expect(result.position[4].text).to eq("")
		end

		it "respects enclosures to include separators inside a token" do
			parser = described_class.new(separator: "||", flags: false, positional: true)
			result = parser.parse(%q{a||"b||c"||d})

			expect(result.valid?).to eq(true)
			expect(result.position[1].text).to eq("a")
			expect(result.position[2].text).to eq("b||c")
			expect(result.position[3].text).to eq("d")
		end

		it "supports multi-character assignment within segments" do
			parser = described_class.new(separator: "||", assignment: "==", flags: false, positional: true)
			result = parser.parse("a==b||c==d")

			expect(result.valid?).to eq(true)
			expect(result.name["a"].text).to eq("b")
			expect(result.name["c"].text).to eq("d")
			expect(result.position).to eq({})
		end

		it "does not split when separator characters are escaped" do
			parser = described_class.new(separator: "||", flags: false, positional: true)
			result = parser.parse(%q{a\|\|b||c})

			expect(result.valid?).to eq(true)
			expect(result.position[1].text).to eq("a||b")
			expect(result.position[2].text).to eq("c")
		end

		it "does not split when the separator is partially escaped" do
			parser = described_class.new(separator: "||", flags: false, positional: true)
			result = parser.parse(%q{a\||b})

			expect(result.valid?).to eq(true)
			expect(result.position[1].text).to eq("a||b")
			expect(result.position[2]).to eq(nil)
		end
	end
end
