# frozen_string_literal: true

require "spec_helper"

RSpec.describe ArgString::Parser do
	context "with whitespace separator (default /\\s/)" do
		it "parses simple positional arguments" do
			parser = described_class.new(flags: false, positional: true)
			result = parser.parse("arg1 arg2 arg3")

			expect(result.valid?).to eq(true)
			expect(result.position[1].text).to eq("arg1")
			expect(result.position[2].text).to eq("arg2")
			expect(result.position[3].text).to eq("arg3")
		end

		it "parses a named argument with tight assignment" do
			parser = described_class.new(flags: false, positional: true)
			result = parser.parse("a=b")

			expect(result.valid?).to eq(true)
			expect(result.name["a"].text).to eq("b")
		end

		it "treats 'a = b' as positional tokens (no named parsing across whitespace)" do
			parser = described_class.new(flags: false, positional: true)
			result = parser.parse("a = b")

			expect(result.valid?).to eq(true)
			expect(result.position[1].text).to eq("a")
			expect(result.position[2].text).to eq("=")
			expect(result.position[3].text).to eq("b")
			expect(result.name).to eq({})
		end

		it "parses enclosed positional token containing spaces" do
			parser = described_class.new(flags: false, positional: true)
			result = parser.parse(%q{"hello world"})

			expect(result.valid?).to eq(true)
			expect(result.position[1].text).to eq("hello world")
			expect(result.position[1].enclosed?).to eq(true)
			expect(result.position[1].enclosure).to eq({ open: '"', close: '"' })
		end

		it "parses enclosed name and value in a named argument" do
			parser = described_class.new(flags: false, positional: true)
			result = parser.parse(%q{"a b"="c d"})

			expect(result.valid?).to eq(true)
			expect(result.name["a b"].text).to eq("c d")
		end

		it "does not treat '=' inside an enclosure as assignment" do
			parser = described_class.new(flags: false, positional: true)
			result = parser.parse(%q{"a=b"})

			expect(result.valid?).to eq(true)
			expect(result.position[1].text).to eq("a=b")
			expect(result.name).to eq({})
		end

		it "allows '=' as a literal positional arg" do
			parser = described_class.new(flags: false, positional: true)
			result = parser.parse("=")

			expect(result.valid?).to eq(true)
			expect(result.position[1].text).to eq("=")
		end

		it "errors on missing value (e.g. 'a=')" do
			parser = described_class.new(flags: false, positional: true)
			result = parser.parse("a=")

			expect(result.valid?).to eq(false)
			expect(result.errors.join(" ")).to match(/Missing value/)
		end

		it "errors on missing name (e.g. '=b')" do
			parser = described_class.new(flags: false, positional: true)
			result = parser.parse("=b")

			expect(result.valid?).to eq(false)
			expect(result.errors.join(" ")).to match(/Missing name/)
		end

		it "errors on multiple assignment operators in a single segment (a=b=c)" do
			parser = described_class.new(flags: false, positional: true)
			result = parser.parse("a=b=c")

			expect(result.valid?).to eq(false)
			expect(result.errors.join(" ")).to match(/Multiple assignment operators/)
		end

		it "errors on unterminated enclosure" do
			parser = described_class.new(flags: false, positional: true)
			result = parser.parse(%q{"unterminated})

			expect(result.valid?).to eq(false)
			expect(result.errors.join(" ")).to match(/Unterminated enclosure/)
		end

		it "unescapes escaped enclosure characters inside an enclosed token" do
			parser = described_class.new(flags: false, positional: true)
			result = parser.parse(%q{key="i use \"quotes\" here"})

			expect(result.valid?).to eq(true)
			expect(result.name["key"].text).to eq(%q{i use "quotes" here})
		end

		it "treats escape before assignment as literal assignment (positional), not named" do
			parser = described_class.new(flags: false, positional: true)
			result = parser.parse(%q{a\=b})

			expect(result.valid?).to eq(true)
			expect(result.position[1].text).to eq("a=b")
			expect(result.name).to eq({})
		end
	end

	context "with a multi-character assignment operator" do
		it "parses named arguments using the operator" do
			parser = described_class.new(assignment: "==", flags: false, positional: true)
			result = parser.parse("a==b")

			expect(result.valid?).to eq(true)
			expect(result.name["a"].text).to eq("b")
		end

		it "ignores the operator when it appears inside an enclosure" do
			parser = described_class.new(assignment: "==", flags: false, positional: true)
			result = parser.parse(%q{"a==b"})

			expect(result.valid?).to eq(true)
			expect(result.position[1].text).to eq("a==b")
			expect(result.name).to eq({})
		end

		it "allows the operator itself as a positional argument" do
			parser = described_class.new(assignment: "==", flags: false, positional: true)
			result = parser.parse("==")

			expect(result.valid?).to eq(true)
			expect(result.position[1].text).to eq("==")
		end

		it "treats escaped operator characters as literal text" do
			parser = described_class.new(assignment: "==", flags: false, positional: true)
			result = parser.parse(%q{a\==b})

			expect(result.valid?).to eq(true)
			expect(result.position[1].text).to eq("a==b")
			expect(result.name).to eq({})
		end

		it "allows operator characters to appear inside values" do
			parser = described_class.new(assignment: "==", flags: false, positional: true)
			result = parser.parse("a===b")

			expect(result.valid?).to eq(true)
			expect(result.name["a"].text).to eq("=b")
		end

		it "errors on multiple operators in a single segment" do
			parser = described_class.new(assignment: "==", flags: false, positional: true)
			result = parser.parse("a==b==c")

			expect(result.valid?).to eq(false)
			expect(result.errors.join(" ")).to match(/Multiple assignment operators/)
		end
	end

	context "with separator disabled" do
		it "treats the entire input as a single argument" do
			parser = described_class.new(separator: false, flags: false, positional: true)
			result = parser.parse("alpha beta gamma")

			expect(result.valid?).to eq(true)
			expect(result.position[1].text).to eq("alpha beta gamma")
			expect(result.position.length).to eq(1)
		end
	end
end
