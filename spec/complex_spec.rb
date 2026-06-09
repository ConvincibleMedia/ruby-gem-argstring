# frozen_string_literal: true

require "spec_helper"

RSpec.describe ArgString::Parser do
	it "parses a realistic mixed argument string with whitespace separator" do
		parser = described_class.new

		input = %q{
			input.txt
			mode=fast
			threads=4
			"output file.txt"
			debug
		}

		result = parser.parse(input)

		expect(result.valid?).to eq(true)

		expect(result.position[1].text).to eq("input.txt")
		expect(result.position[2].text).to eq("output file.txt")
		expect(result.position[3].text).to eq("debug")

		expect(result.name["mode"].text).to eq("fast")
		expect(result.name["threads"].text).to eq("4")

		expect(result.flag["debug"]).to eq(true)
	end

	it "parses a complex comma-separated string with spaces, flags and names" do
		parser = described_class.new(separator: ",")

		input = %q{
			source file.txt,
			mode = safe,
			threads = 8,
			verbose,
			"log, file.txt"
		}

		result = parser.parse(input)

		expect(result.valid?).to eq(true)

		expect(result.position[1].text).to eq("source file.txt")
		expect(result.position[2].text).to eq("verbose")
		expect(result.position[3].text).to eq("log, file.txt")

		expect(result.name["mode"].text).to eq("safe")
		expect(result.name["threads"].text).to eq("8")

		expect(result.flag["verbose"]).to eq(true)
	end

	it "parses mixed positionals, flags, named args, and multiple enclosures" do
		parser = described_class.new

		input = %q{
			alpha
			beta=two
			"gamma delta"
			"key with spaces"="value with spaces"
			flaggy
			path="C:\\\Program Files\\\App"
			note="he said \"hello\""
		}

		result = parser.parse(input)

		expect(result.valid?).to eq(true)

		expect(result.position[1].text).to eq("alpha")
		expect(result.position[2].text).to eq("gamma delta")
		expect(result.position[3].text).to eq("flaggy")

		expect(result.name["beta"].text).to eq("two")
		expect(result.name["key with spaces"].text).to eq("value with spaces")
		expect(result.name["path"].text).to eq(%q{C:\Program Files\App})
		expect(result.name["note"].text).to eq(%q{he said "hello"})

		expect(result.flag["alpha"]).to eq(true)
		expect(result.flag["gamma delta"]).to eq(true)
		expect(result.flag["flaggy"]).to eq(true)
	end

	it "treats '=' as literal positional when separated by whitespace" do
		parser = described_class.new

		input = %q{a = b c=d "="}

		result = parser.parse(input)

		expect(result.valid?).to eq(true)

		expect(result.position[1].text).to eq("a")
		expect(result.position[2].text).to eq("=")
		expect(result.position[3].text).to eq("b")

		expect(result.name["c"].text).to eq("d")

		expect(result.position[4].text).to eq("=")
		expect(result.position[4].enclosed?).to eq(true)
	end

	it "handles escaped assignment so it remains positional" do
		parser = described_class.new(flags: false, positional: true)

		input = %q{a\=b "c\=d" e=f}

		result = parser.parse(input)

		expect(result.valid?).to eq(true)

		expect(result.position[1].text).to eq("a=b")
		expect(result.position[2].text).to eq("c=d")
		expect(result.name["e"].text).to eq("f")
	end

	it "fails on assignment chains within a single segment" do
		parser = described_class.new

		result = parser.parse(%q{a=b=c})

		expect(result.valid?).to eq(false)
		expect(result.errors.map(&:code)).to include(:multiple_assignment)
	end

	it "supports duplicates=:first and duplicates=:last on complex mixed string" do
		input = %q{
			a=1 a=2
			x
			a=3
			"y z"
			a=4
		}

		first_parser = described_class.new(duplicates: :first, flags: false, positional: false)
		last_parser = described_class.new(duplicates: :last, flags: false, positional: false)

		first_result = first_parser.parse(input)
		last_result = last_parser.parse(input)

		expect(first_result.valid?).to eq(true)
		expect(last_result.valid?).to eq(true)

		expect(first_result.name["a"].text).to eq("1")
		expect(first_result.named.first.values.map(&:text)).to eq(%w[1 2 3 4])

		expect(last_result.name["a"].text).to eq("4")
		expect(last_result.named.first.values.map(&:text)).to eq(%w[4 3 2 1])
	end
	
	it "handles repeated named arguments with duplicates=:last" do
		parser = described_class.new(duplicates: :last)

		result = parser.parse("a=1 a=2 a=3")

		expect(result.valid?).to eq(true)
		expect(result.name["a"].text).to eq("3")

		arg = result.named.first
		expect(arg.values.map(&:text)).to eq(%w[3 2 1])
	end

	it "handles repeated named arguments with duplicates=:first" do
		parser = described_class.new(duplicates: :first)

		result = parser.parse("a=1 a=2 a=3")

		expect(result.valid?).to eq(true)
		expect(result.name["a"].text).to eq("1")

		arg = result.named.first
		expect(arg.values.map(&:text)).to eq(%w[1 2 3])
	end

	it "handles deeply enclosed values with escaped characters" do
		parser = described_class.new

		input = %q{
			key="a \"quoted\" value with \\\\ backslash"
		}

		result = parser.parse(input)

		expect(result.valid?).to eq(true)
		expect(result.name["key"].text).to eq(%q{a "quoted" value with \ backslash})
	end
end
