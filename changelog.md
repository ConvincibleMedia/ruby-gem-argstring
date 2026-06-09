# Changelog

## v1.0.0

This version is in progress.

* **Breaking**: ArgString module is now spelled with a capital S.
* **Breaking**: `Argument#value` now returns the raw value text instead of a `Value` token. Full `Value` tokens remain accessible on `Argument#values`. `.values.first.text` is now equivalent to `.value`.
* More control over flags:
  * `flags` configuration parameter can now be a String or Regexp (or array of a mix of them) to specify unambiguously what counts as a flag.
  * When flags are unambiguously specified, detected flags no longer double as positional parameters: they are flags only.
  * Regexp can use a named `flag` capture or prefix/suffix stripping to derive the flag name, otherwise the regex match is used.
* `separator` and `assignment` special characters are no longer required to be a single character in length.
* `separator`, `escape`, `assignment`, `enclosers`, and `flags` can be disabled by settings them to `false` or empty strings/arrays.
* Additional validation and normalisation of configured `separator`, `escape`, `assignment`, `enclosers` and `flags` characters (including uniqueness checks and reserved-character exclusions).

## v0.1.0

Initial release.