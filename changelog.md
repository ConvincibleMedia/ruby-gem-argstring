# Changelog

## v0.2.0

* More control over flags:
  * `flag` configuration parameter can now be a String or Regexp (or array of them) to specify unambiguously what counts as a flag.
  * When flags are unambiguously specified, detected flags no longer double as positional parameters: they are flags only.
  * Regexp can be used to specify a prefix, suffix or pattern that identifies an argument that is a flag.
* Additional validation and normalisation of configured `separator`, `escape`, `assignment`, `enclosers` and `flags` characters.
* `escape: nil` disables the escape character.

## v0.1.0

Initial release.
