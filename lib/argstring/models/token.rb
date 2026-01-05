# frozen_string_literal: true

module Argstring
	class Token
		attr_reader :text, :raw, :enclosed, :enclosure

		# enclosure is a hash {open:, close:} or nil
		def initialize(text:, raw:, enclosed: false, enclosure: nil)
			@text = text
			@raw = raw
			@enclosed = enclosed
			@enclosure = enclosure
		end

		def enclosed?
			@enclosed
		end
	end
end
