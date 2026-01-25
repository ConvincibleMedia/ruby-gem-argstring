# Argstring

Parse a single-line string into a structured set of sub-strings representing **positional arguments, named arguments and flags**.

* Configurable argument separator (e.g. space, comma, `||`)
* Configurable assignment operators (e.g. `=`, `:`, `==`)
* Quoted / enclosed tokens (e.g. `"a b"`, `{a, b}`)
* Escaping (e.g. `"a \" b"`)
* Duplicate named argument handling (e.g. `a=1 a=2 a=3`)


## Basic usage

```ruby
require 'argstring'

parser = Argstring::Parser.new
result = parser.parse('arg1 foo=bar "a b"=c')

result.valid?           # => true
result.position[1].text # => "arg1"
result.name["foo"].text # => "bar"
result.name["a b"].text # => "c"
```

### Take note

**Everything stays as strings.** No type coercion takes place, so `a=1` is a named argument `a` with the string value `"1"`. If you want to interpret values as other types you can handle that in your own further processing step. You might want to use the [InferType](https://rubygems.org/gems/infer-type) gem.

**Argstring doesn't validate the argument pattern** to some schema. It is only concerned with splitting a string into arguments following basic rules. Whether those arguments are of the right signature for some purpose is outside of its scope.


## Argument types

Argstring recognises three kinds of arguments: positional, named and flag.

### Positional arguments

```
arg1 arg2 arg3
```

Each positional argument:

* is indexed starting at **1**
* is available via `result.position[index]`
* is also optionally treated as a flag (see below)

Example:

```ruby
result.position[1].text # => "arg1"
```

### Named arguments

```
key=value
```

* `key` and `value` are always strings
* assignment operator (`=`) can be configured

Example:

```ruby
foo=bar
"a b"="c d"
```

Access via:

```ruby
result.name["foo"].text #=> "bar"
result.name["a b"].text #=> "c d"
```

### Flags

By default, **every positional argument is also treated as a flag**:

```
param1 param2
```

Results in:

```ruby
{ "param1" => true, "param2" => true, 1 => "param1", 2 => "param2" }
```

Access via:

```ruby
result.flag["param1"] # => true
```

This behaviour of positionals doubling as flags can be adjusted by configuration. You can also make positional/flag classification unambiguous by providing flag patterns. When `flags` is a `Regexp`/`String` (or an array of them), each positional token is tested against the pattern(s). If any match, the token becomes a flag and is removed from the positional list.

Flag name extraction rules for regex patterns:

* If the regex has a named capture group called `flag`, that capture value becomes the candidate flag.
* If the regex is anchored to the start (`^` or `\A`) or end (`$`, `\z`, `\Z`) of the token, the matched prefix/suffix is removed and the remainder becomes the candidate flag.
* Otherwise, the whole regex match becomes the candidate flag.
* The candidate flag is stripped of surrounding whitespace; if the result is empty, the argument is removed entirely (no flag set and not positional).

Examples:

```ruby
parser = Argstring::Parser.new(flags: /^--/)
result = parser.parse("activate --robot 17 --fast")

result.position[1].text # => "activate"
result.position[2].text # => "17"
result.flag["robot"]    # => true
result.flag["fast"]     # => true
```

```ruby
parser = Argstring::Parser.new(flags: ["easy", "fast", /^--/])
result = parser.parse("activate robot fast 17 powerful --now")

result.position[1].text # => "activate"
result.position[2].text # => "robot"
result.position[3].text # => "17"
result.position[4].text # => "powerful"
result.flag["fast"]     # => true
result.flag["now"]      # => true
```


## Configuration

You can override the default configuration to modify how the arg string is parsed:

``` ruby
parser = Argstring::Parser.new(
	separator: /\s/,
	escape: "\\",
	assignment: ["="],
	enclosers: [{open: '"', close: '"' }, {open: "'", close: "'"}],
	duplicates: :last,
	flags: true,
	positional: true
)
```

### `separator`

* Defines how arguments are split.
* `/\s/` splits on whitespace (collapsed).
* A non-whitespace string (e.g. `","` or `"||"`) splits only on that string, allows empty arguments, ignores surrounding whitespace, and permits spaces inside arguments without enclosure (see below).
* `false` or an empty string disables splitting (the whole input becomes a single argument); `nil` is invalid.
* Separator strings cannot contain whitespace or newline characters.

### `assignment`

* A string or an array of strings used to assign a named argument.
* Strings are stripped; whitespace and newline characters are not allowed.
* `false`, an empty string, or an empty array disables named arguments; `nil` is invalid.

### `escape`

* Specify the single character that is the escape character.
* The string is stripped; newline characters are not allowed.
* `false` or an empty string disables escaping; `nil` is invalid.

### `enclosers`

* A hash or array of hashes each with keys `open` and `close`, providing the characters that can be used to enclose (quote) part of the string, forcing it to be treated as a single token.
* Encloser strings are stripped; newline characters are not allowed.
* `false`, an empty string, or an empty array disables enclosers; `nil` is invalid.

### `duplicates`

* Controls which value text is effective as `Argument#value` when a named argument appears multiple times: `:last` or `:first`.
* Regardless, all values are preserved in `Argument#values`.

### `positional`

* Controls whether positional arguments are recorded and indexed.

### `flags`

* `true`: positional arguments also emit boolean flags using their value as the flag name.
* `false`: flags are disabled.
* `Regexp`/`String` (or an array of them): any positional token matching a pattern becomes a flag and is removed from the positional list. The regex is applied to the candidate token in isolation. Regex flag names follow the extraction rules above.
* String patterns are stripped when configuring; newline characters are not allowed. An empty string or empty array disables flags; `nil` is invalid.
* Flag strings must not include the separator, escape, assignment, or encloser characters.
* If `flags` is true and `positional` is false then non-named arguments are always flags.
* If `flags` uses patterns and `positional` is false then only matching non-named arguments are emitted as flags.
* Separator, escape, assignment, encloser, and flag strings must be mutually unique (open==close within an encloser pair is the only exception). Separator/escape/assignment/encloser strings must not overlap or contain one another.


## Result object

`Parser#parse` returns an `Argstring::Arguments` instance.


### Core properties

```ruby
result.valid?     # boolean
result.errors     # array of error messages
result.all        # all Argument objects in encounter order
```

### Filtered collections

```ruby
result.positional # positional Argument objects
result.named      # named Argument objects
result.flags      # flag Argument objects
```

### Convenience accessors

```ruby
result.position[1]    # => Value of first positional argument
result.name["foo"]    # => Value of named 'foo' argument
result.flag["bar"]    # => true if flag was set
```


## Argument objects

Each argument is represented by an `Argument` instance:

```ruby
arg.kind        # :positional | :named | :flag
arg.position    # integer (positional only)
arg.name        # Name token (named/flag only)
arg.value       # raw string value
arg.values      # array of Value tokens
```

`Argument#value` returns the effective value text; use `Argument#values` to access Value tokens and their metadata.

### Token metadata

`Name` and `Value` tokens expose:

```ruby
token.text      # the parsed string value
token.raw       # the part of the original arg string that was parsed
token.enclosed? # was this token enclosed (e.g. in quotes)
token.enclosure # { open: "..", close: ".."} or nil: details of the enclosure if it was enclosed
```


## Enclosures (e.g. quotes)

Enclosures allow tokens to contain separators, whitespace, or assignment operators.

Default enclosers:

```ruby
"double quotes"
'single quotes'
```

Examples:

```
"a b"
key="c d"
'a=b'
'contains "double quotes" here'
```

Note that an unterminated enclosure will cause a parsing failure.


## Escaping

Default escape character:

```ruby
escape: "\\" # a single backslash
```

You can escape enclosure markers, assignment operators and the escape character itself. You can't escape whitespace if it's used as the argument separator.

Examples:

```
a\=b           # => positional "a=b" rather than named
"a \"quote\""  # => value: a "quote"
```


## Separators

The separator determines **how arguments are split**. Only separators create new arguments.

### Whitespace separator (default)

```ruby
separator: /\s/
```

* Any whitespace splits arguments
* Runs of whitespace are collapsed
* Whitespace **cannot** appear inside tokens unless enclosed

Examples:

```
a b c        # => 3 positional arguments
a=b c=d      # => 2 named arguments
a b=c        # => positional "a", named "b"
```

Important behaviors:

```
a = b        # => positional "a", positional "=", positional "b"
"a b"=c      # => named "a b"
"a b = c"    # => a single positional argument with the value "a b = c"
```

### Non-whitespace separator (e.g. comma or double-pipe)

```ruby
separator: ","
```

* Arguments are split only on the separator string
* Whitespace **around segments is ignored**
* Whitespace **around assignment operators is ignored**
* Whitespace inside segments is preserved

Examples:

```
a,b,c              # => 3 positional
a, b , c           # => same
a=b,c=d            # => 2 named
a = b , c = d      # => same as above
```


## Assignment operators

By default:

```ruby
assignment: ["="]
```

You may supply multiple operators:

```ruby
assignment: ["=", ":"]
```

Rules:

* At most **one assignment operator per argument**
* Assignment operators inside enclosures are ignored
* Assignment operators can be escaped


## Duplicate named arguments

Controlled via:

```ruby
duplicates: :last   # default
```

Options:

* `:last`: last value wins
* `:first`: first value wins

Regardless of mode:

* all values are preserved in `Argument#values`
* `Argument#value` is the effective value text

Example:

```
a=1 a=2 a=3
```

```ruby
arg = result.named.first
arg.value        # => "3"   (with :last)
arg.values.map(&:text) # => ["3", "2", "1"]
```
