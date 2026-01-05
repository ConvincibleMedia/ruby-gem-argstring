# frozen_string_literal: true

module Argstring
	class ConfigurationError < StandardError; end

	# Structured parse error.
	class ParseError
		attr_reader :code, :message, :raw

		# code: symbol identifying the error type
		# message: human-readable explanation
		# raw: raw input or segment associated with the error (may be nil)
		def initialize(code:, message:, raw: nil)
			@code = code
			@message = message
			@raw = raw
		end

		def to_s
			return @message unless @raw
			"#{@message} (#{@raw.inspect})"
		end
	end
end
