# frozen_string_literal: true

require "spec_helper"

RSpec.describe Argstring::Config do
	it "accepts default configuration" do
		config = described_class.new
		expect(config.whitespace_separator?).to eq(true)
		expect(config.escape_enabled?).to eq(true)
	end

	it "rejects non-sentinel regex separators" do
		expect do
			described_class.new(separator: /\s+/)
		end.to raise_error(Argstring::ConfigurationError)
	end

	it "rejects whitespace string separators" do
		expect do
			described_class.new(separator: " ")
		end.to raise_error(Argstring::ConfigurationError)
	end

	it "rejects newline separators" do
		expect do
			described_class.new(separator: "\n")
		end.to raise_error(Argstring::ConfigurationError)
	end

	it "accepts a non-whitespace single-character separator" do
		config = described_class.new(separator: ",")
		expect(config.whitespace_separator?).to eq(false)
	end

	it "rejects multi-character separator strings" do
		expect do
			described_class.new(separator: ",,")
		end.to raise_error(Argstring::ConfigurationError)
	end

	it "rejects invalid duplicates value" do
		expect do
			described_class.new(duplicates: :array)
		end.to raise_error(Argstring::ConfigurationError)
	end

	it "rejects assignment operators that are not single characters" do
		expect do
			described_class.new(assignment: "==")
		end.to raise_error(Argstring::ConfigurationError)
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
		end.to raise_error(Argstring::ConfigurationError)
	end

	it "rejects empty assignment operators after stripping" do
		expect do
			described_class.new(assignment: "   ")
		end.to raise_error(Argstring::ConfigurationError)
	end

	it "rejects enclosers missing open/close keys" do
		expect do
			described_class.new(enclosers: [{ open: '"' }])
		end.to raise_error(Argstring::ConfigurationError)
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
		end.to raise_error(Argstring::ConfigurationError)
	end

	it "rejects empty encloser values after stripping" do
		expect do
			described_class.new(enclosers: { open: "   ", close: '"' })
		end.to raise_error(Argstring::ConfigurationError)
	end

	it "rejects character collisions across separator/escape/assignment/enclosers" do
		# '=' used both as assignment and as encloser char should be rejected.
		expect do
			described_class.new(enclosers: [{ open: "=", close: "=" }])
		end.to raise_error(Argstring::ConfigurationError)
	end

	it "allows open==close within an encloser pair" do
		config = described_class.new(enclosers: [{ open: '"', close: '"' }])
		expect(config.enclosers.length).to eq(1)
	end

	it "allows disabling escaping by passing nil" do
		config = described_class.new(escape: nil)
		expect(config.escape_enabled?).to eq(false)
	end

	it "rejects empty escape strings after stripping" do
		expect do
			described_class.new(escape: "   ")
		end.to raise_error(Argstring::ConfigurationError)
	end

	it "rejects newline escape strings" do
		expect do
			described_class.new(escape: "\n")
		end.to raise_error(Argstring::ConfigurationError)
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
		expect(config.flag_name_from_candidate("fast")).to eq("fast")
	end

	it "accepts flags as an array of strings and regexes" do
		expect { described_class.new(flags: ["fast", /^--/]) }.not_to raise_error
	end

	it "strips flag string patterns in arrays" do
		config = described_class.new(flags: ["  fast  ", /^--/])
		expect(config.flag_name_from_candidate("fast")).to eq("fast")
	end

	it "treats an empty flags array as disabled" do
		config = described_class.new(flags: [])
		expect(config.flags_disabled?).to eq(true)
	end

	it "rejects flag strings containing the separator" do
		expect do
			described_class.new(separator: ",", flags: "a,b")
		end.to raise_error(Argstring::ConfigurationError)
	end

	it "rejects flag strings containing whitespace when using a whitespace separator" do
		expect do
			described_class.new(flags: "fast mode")
		end.to raise_error(Argstring::ConfigurationError)
	end

	it "rejects flag strings containing the escape character" do
		expect do
			described_class.new(escape: "\\", flags: "a\\b")
		end.to raise_error(Argstring::ConfigurationError)
	end

	it "rejects flag strings containing an assignment operator" do
		expect do
			described_class.new(assignment: "=", flags: "a=b")
		end.to raise_error(Argstring::ConfigurationError)
	end

	it "rejects flag strings containing encloser characters" do
		expect do
			described_class.new(enclosers: { open: '"', close: '"' }, flags: '"a"')
		end.to raise_error(Argstring::ConfigurationError)
	end

	it "rejects duplicate flag strings" do
		expect do
			described_class.new(flags: ["fast", "fast"])
		end.to raise_error(Argstring::ConfigurationError)
	end

	it "rejects flags values that are not boolean or patterns" do
		expect do
			described_class.new(flags: 123)
		end.to raise_error(Argstring::ConfigurationError)
	end

	it "rejects flags arrays containing unsupported values" do
		expect do
			described_class.new(flags: ["fast", 123])
		end.to raise_error(Argstring::ConfigurationError)
	end

	it "rejects empty flag strings after stripping" do
		expect do
			described_class.new(flags: "   ")
		end.to raise_error(Argstring::ConfigurationError)
	end

	it "rejects flags arrays containing empty strings after stripping" do
		expect do
			described_class.new(flags: ["fast", "   "])
		end.to raise_error(Argstring::ConfigurationError)
	end

	it "rejects flag strings containing newlines" do
		expect do
			described_class.new(flags: "fast\n")
		end.to raise_error(Argstring::ConfigurationError)
	end
end
