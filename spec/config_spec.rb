# frozen_string_literal: true

require "spec_helper"

RSpec.describe ArgString::Config do
	it "accepts default configuration" do
		config = described_class.new
		rules = config.build_rules
		expect(rules.whitespace_separator?).to eq(true)
		expect(rules.escape_enabled?).to eq(true)
	end

	it "rejects non-sentinel regex separators" do
		expect do
			described_class.new(separator: /\s+/)
		end.to raise_error(ArgString::ConfigurationError)
	end

	it "rejects whitespace string separators" do
		expect do
			described_class.new(separator: " ")
		end.to raise_error(ArgString::ConfigurationError)
	end

	it "rejects newline separators" do
		expect do
			described_class.new(separator: "\n")
		end.to raise_error(ArgString::ConfigurationError)
	end

	it "allows disabling the separator with false" do
		config = described_class.new(separator: false)
		expect(config.separator).to eq(false)
	end

	it "allows disabling the separator with an empty string" do
		config = described_class.new(separator: "")
		expect(config.separator).to eq(false)
	end

	it "rejects nil separators" do
		expect do
			described_class.new(separator: nil)
		end.to raise_error(ArgString::ConfigurationError)
	end

	it "accepts a non-whitespace separator string" do
		config = described_class.new(separator: ",")
		expect(config.build_rules.whitespace_separator?).to eq(false)
	end

	it "accepts multi-character separator strings" do
		config = described_class.new(separator: "||")
		expect(config.separator).to eq("||")
		expect(config.build_rules.whitespace_separator?).to eq(false)
	end

	it "rejects separators containing whitespace characters" do
		expect do
			described_class.new(separator: "| |")
		end.to raise_error(ArgString::ConfigurationError)
	end

	it "rejects invalid duplicates value" do
		expect do
			described_class.new(duplicates: :array)
		end.to raise_error(ArgString::ConfigurationError)
	end

	it "accepts multi-character assignment operators" do
		config = described_class.new(assignment: "==")
		expect(config.assignment).to eq(["=="])
	end

	it "accepts assignment as a single string" do
		config = described_class.new(assignment: "=")
		expect(config.assignment).to eq(["="])
	end

	it "strips assignment operators" do
		config = described_class.new(assignment: " = ")
		expect(config.assignment).to eq(["="])
	end

	it "rejects newline assignment operators" do
		expect do
			described_class.new(assignment: "\n")
		end.to raise_error(ArgString::ConfigurationError)
	end

	it "rejects assignment operators containing whitespace characters" do
		expect do
			described_class.new(assignment: "= =")
		end.to raise_error(ArgString::ConfigurationError)
	end

	it "allows disabling assignment with false" do
		config = described_class.new(assignment: false)
		expect(config.assignment).to eq([])
	end

	it "allows disabling assignment with an empty string" do
		config = described_class.new(assignment: "   ")
		expect(config.assignment).to eq([])
	end

	it "rejects nil assignment values" do
		expect do
			described_class.new(assignment: nil)
		end.to raise_error(ArgString::ConfigurationError)
	end

	it "rejects enclosers missing open/close keys" do
		expect do
			described_class.new(enclosers: [{ open: '"' }])
		end.to raise_error(ArgString::ConfigurationError)
	end

	it "accepts a single encloser hash" do
		config = described_class.new(enclosers: { open: '"', close: '"' })
		expect(config.enclosers.length).to eq(1)
	end

	it "strips encloser values" do
		config = described_class.new(enclosers: { open: " \" ", close: " \" " })
		expect(config.enclosers.first).to eq({ open: '"', close: '"' })
	end

	it "rejects enclosers containing newlines" do
		expect do
			described_class.new(enclosers: { open: "\n", close: '"' })
		end.to raise_error(ArgString::ConfigurationError)
	end

	it "allows disabling enclosers with false" do
		config = described_class.new(enclosers: false)
		expect(config.enclosers).to eq([])
	end

	it "allows disabling enclosers with an empty string" do
		config = described_class.new(enclosers: "   ")
		expect(config.enclosers).to eq([])
	end

	it "allows disabling enclosers with an empty array" do
		config = described_class.new(enclosers: [])
		expect(config.enclosers).to eq([])
	end

	it "rejects nil enclosers" do
		expect do
			described_class.new(enclosers: nil)
		end.to raise_error(ArgString::ConfigurationError)
	end

	it "rejects empty encloser values after stripping" do
		expect do
			described_class.new(enclosers: { open: "   ", close: '"' })
		end.to raise_error(ArgString::ConfigurationError)
	end

	it "rejects character collisions across separator/escape/assignment/enclosers" do
		# '=' used both as assignment and as encloser char should be rejected.
		expect do
			described_class.new(enclosers: [{ open: "=", close: "=" }])
		end.to raise_error(ArgString::ConfigurationError)
	end

	it "rejects assignment operators containing the separator string" do
		expect do
			described_class.new(separator: "||", assignment: "a||b")
		end.to raise_error(ArgString::ConfigurationError)
	end

	it "rejects separators containing an assignment operator" do
		expect do
			described_class.new(separator: "==", assignment: "=")
		end.to raise_error(ArgString::ConfigurationError)
	end

	it "rejects assignment operators containing the escape character" do
		expect do
			described_class.new(escape: "\\", assignment: "a\\b")
		end.to raise_error(ArgString::ConfigurationError)
	end

	it "rejects separators containing the escape character" do
		expect do
			described_class.new(separator: "\\\\", escape: "\\")
		end.to raise_error(ArgString::ConfigurationError)
	end

	it "rejects assignment operators containing another assignment operator" do
		expect do
			described_class.new(assignment: ["==", "==="])
		end.to raise_error(ArgString::ConfigurationError)
	end

	it "rejects duplicate assignment operators" do
		expect do
			described_class.new(assignment: ["==", "=="])
		end.to raise_error(ArgString::ConfigurationError)
	end

	it "allows open==close within an encloser pair" do
		config = described_class.new(enclosers: [{ open: '"', close: '"' }])
		expect(config.enclosers.length).to eq(1)
	end

	it "allows disabling escaping by passing false" do
		config = described_class.new(escape: false)
		expect(config.build_rules.escape_enabled?).to eq(false)
	end

	it "allows disabling escaping by passing an empty string" do
		config = described_class.new(escape: "   ")
		expect(config.build_rules.escape_enabled?).to eq(false)
	end

	it "rejects newline escape strings" do
		expect do
			described_class.new(escape: "\n")
		end.to raise_error(ArgString::ConfigurationError)
	end

	it "rejects nil escape strings" do
		expect do
			described_class.new(escape: nil)
		end.to raise_error(ArgString::ConfigurationError)
	end

	it "allows disabling named args by passing empty assignment array" do
		config = described_class.new(assignment: [])
		expect(config.assignment).to eq([])
	end

	it "accepts flags as a regular expression" do
		expect { described_class.new(flags: /^--/) }.not_to raise_error
	end

	it "accepts flags as a string" do
		expect { described_class.new(flags: "fast") }.not_to raise_error
	end

	it "strips flag string patterns" do
		config = described_class.new(flags: "  fast  ")
		expect(config.build_rules.flag_name_from_candidate("fast")).to eq("fast")
	end

	it "accepts flags as an array of strings and regexes" do
		expect { described_class.new(flags: ["fast", /^--/]) }.not_to raise_error
	end

	it "strips flag string patterns in arrays" do
		config = described_class.new(flags: ["  fast  ", /^--/])
		expect(config.build_rules.flag_name_from_candidate("fast")).to eq("fast")
	end

	it "treats an empty flags array as disabled" do
		config = described_class.new(flags: [])
		expect(config.build_rules.flags_disabled?).to eq(true)
	end

	it "treats an empty flags string as disabled" do
		config = described_class.new(flags: "   ")
		expect(config.build_rules.flags_disabled?).to eq(true)
	end

	it "rejects nil flags" do
		expect do
			described_class.new(flags: nil)
		end.to raise_error(ArgString::ConfigurationError)
	end

	it "rejects flag strings containing the separator" do
		expect do
			described_class.new(separator: ",", flags: "a,b")
		end.to raise_error(ArgString::ConfigurationError)
	end

	it "rejects flag strings containing whitespace when using a whitespace separator" do
		expect do
			described_class.new(flags: "fast mode")
		end.to raise_error(ArgString::ConfigurationError)
	end

	it "rejects flag strings containing the escape character" do
		expect do
			described_class.new(escape: "\\", flags: "a\\b")
		end.to raise_error(ArgString::ConfigurationError)
	end

	it "rejects flag strings containing an assignment operator" do
		expect do
			described_class.new(assignment: "=", flags: "a=b")
		end.to raise_error(ArgString::ConfigurationError)
	end

	it "rejects flag strings containing encloser characters" do
		expect do
			described_class.new(enclosers: { open: '"', close: '"' }, flags: '"a"')
		end.to raise_error(ArgString::ConfigurationError)
	end

	it "rejects duplicate flag strings" do
		expect do
			described_class.new(flags: ["fast", "fast"])
		end.to raise_error(ArgString::ConfigurationError)
	end

	it "rejects flags values that are not boolean or patterns" do
		expect do
			described_class.new(flags: 123)
		end.to raise_error(ArgString::ConfigurationError)
	end

	it "rejects flags arrays containing unsupported values" do
		expect do
			described_class.new(flags: ["fast", 123])
		end.to raise_error(ArgString::ConfigurationError)
	end

	it "rejects flags arrays containing empty strings after stripping" do
		expect do
			described_class.new(flags: ["fast", "   "])
		end.to raise_error(ArgString::ConfigurationError)
	end

	it "rejects flag strings containing newlines" do
		expect do
			described_class.new(flags: "fast\n")
		end.to raise_error(ArgString::ConfigurationError)
	end

	it "supports every permutation of disabled settings for separator/escape/assignment/enclosers/flags" do
		# Exercise all 2^5 combinations to ensure disabling one feature never breaks another.
		features = %i[separator escape assignment enclosers flags]

		(0...(1 << features.length)).each do |mask|
			settings = {}

			settings[:separator] = false if (mask & (1 << features.index(:separator))) != 0
			settings[:escape] = false if (mask & (1 << features.index(:escape))) != 0
			settings[:assignment] = false if (mask & (1 << features.index(:assignment))) != 0
			settings[:enclosers] = false if (mask & (1 << features.index(:enclosers))) != 0
			settings[:flags] = false if (mask & (1 << features.index(:flags))) != 0

			config = described_class.new(**settings)

			rules = config.build_rules

			expect(config.separator == false).to eq(settings.key?(:separator))
			expect(rules.escape_enabled?).to eq(!settings.key?(:escape))
			expect(config.assignment.empty?).to eq(settings.key?(:assignment))
			expect(config.enclosers.empty?).to eq(settings.key?(:enclosers))
			expect(rules.flags_disabled?).to eq(settings.key?(:flags))
		end
	end
end
