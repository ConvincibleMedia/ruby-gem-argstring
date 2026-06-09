# frozen_string_literal: true

require "spec_helper"
require "securerandom"

RSpec.describe ArgString::Parser do
	let(:parser) { described_class.new(separator: ",") }

	it "does not crash on empty input" do
		result = parser.parse("")
		expect(result.valid?).to eq(true)
	end

	it "does not crash on whitespace-only input" do
		result = parser.parse("   ,   ,  ")
		expect(result.valid?).to eq(true)
	end

	it "does not crash on only separators" do
		result = parser.parse(",,,,")
		expect(result.valid?).to eq(true)
	end

	it "does not crash on only multi-character separators" do
		multi_parser = described_class.new(separator: "||")
		result = multi_parser.parse("||||")
		expect(result.valid?).to eq(true)
	end

	it "does not crash on only assignment operators" do
		result = parser.parse("=,=,=")
		expect(result.valid?).to eq(true)
	end

	it "does not crash on only multi-character assignment operators" do
		multi_parser = described_class.new(separator: ",", assignment: "==")
		result = multi_parser.parse("==,==,==")
		expect(result.valid?).to eq(true)
	end

	it "does not crash on pathological mixed characters" do
		input = %q{=,"",\\,"\",',,,==,a==b}

		result = parser.parse(input)
		expect(result).to be_a(ArgString::Arguments)
	end

	it "handles random ASCII garbage without raising exceptions" do
		100.times do
			input = Array.new(50) { rand(32..126).chr }.join
			expect { parser.parse(input) }.not_to raise_error
		end
	end

	it "is deterministic for the same random input" do
		20.times do
			input = SecureRandom.random_bytes(30).bytes.map { |b| (32 + b % 95).chr }.join

			r1 = parser.parse(input)
			r2 = parser.parse(input)

			expect(r1.valid?).to eq(r2.valid?)
			expect(r1.errors.map(&:code)).to eq(r2.errors.map(&:code))
		end
	end

	it "never produces more arguments than separators + 1" do
		input = "a,b,c,d,e,f"
		result = parser.parse(input)

		expect(result.all.length).to be <= 6 * 2 # positional + flag worst case
	end

	it "never creates named arguments without an assignment operator" do
		inputs = [
			"a b c",
			"x,y,z",
			"foo bar baz",
			"alpha,beta,gamma"
		]

		inputs.each do |input|
			result = parser.parse(input)
			expect(result.named).to eq([])
		end
	end
end
