# frozen_string_literal: true

# version must come first so errors, etc. have a version constant available
require_relative "argstring/version"
require_relative "argstring/errors"
require_relative "argstring/config/validation"
require_relative "argstring/rules/characters"
require_relative "argstring/rules/flags"
require_relative "argstring/rules"
require_relative "argstring/config/normaliser"
require_relative "argstring/config"

require_relative "argstring/models/token"
require_relative "argstring/models/name"
require_relative "argstring/models/value"
require_relative "argstring/models/argument"
require_relative "argstring/models/arguments"

require_relative "argstring/lexer/scanner"
require_relative "argstring/lexer/segmenter"
require_relative "argstring/lexer/assignment_finder"
require_relative "argstring/lexer/token_parser"

require_relative "argstring/parser/arguments_builder"
require_relative "argstring/parser"
