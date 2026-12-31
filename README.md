# io-nonblock

The `io-nonblock` gem adds three methods to `IO` that read and change an IO's non-blocking mode (its `O_NONBLOCK` flag): `IO#nonblock?`, `IO#nonblock=` and `IO#nonblock`.

## Installation

The `io-nonblock` gem is a [default gem](https://docs.ruby-lang.org/en/master/standard_library_md.html): it ships with Ruby, so `require "io/nonblock"` works without installing anything.

To use a newer version than the one that ships with your Ruby, add it to your Gemfile:

```ruby
gem "io-nonblock"
```

Then run `bundle install`. To install it outside Bundler, run `gem install io-nonblock`.

### Requirements

These requirements apply only to installing a newer version, not to the version that ships with Ruby.

On CRuby, the standard Ruby interpreter, installing the gem compiles a C extension. It needs:

- Ruby 3.0 or later.
- A C compiler.
- A platform with the `O_NONBLOCK` file flag, such as Linux or macOS. On a platform without it, the installation fails.

JRuby and TruffleRuby have their own `io/nonblock`. On them the gem installs without building anything and has no effect: `require "io/nonblock"` always loads the interpreter's own version.

## Usage

### Check and set the mode

```ruby
require "io/nonblock"

_r, w = IO.pipe
w.nonblock = false
w.nonblock? #=> false
w.nonblock = true
w.nonblock? #=> true
```

### Set the mode for a block

`IO#nonblock` puts the IO in non-blocking mode, yields it, and restores the previous mode when the block exits. `IO#nonblock(false)` runs the block in blocking mode instead.

```ruby
require "io/nonblock"

_r, w = IO.pipe
w.nonblock = false

w.nonblock do
  w.nonblock? #=> true
  w.nonblock(false) do
    w.nonblock? #=> false
  end
end
w.nonblock?   #=> false
```

### Restore blocking mode before exiting

Ruby's `*_nonblock` methods, such as `IO#write_nonblock`, put an IO in non-blocking mode and leave it there. In a terminal, standard input, output and error usually share one open file with the shell and the programs it runs next. The `O_NONBLOCK` flag belongs to that open file, not to the Ruby process. So setting the flag through `STDOUT` also makes reads from the terminal non-blocking, and the flag stays set after Ruby exits. The next program to read the terminal can then fail with "Resource temporarily unavailable".

Before Ruby exits, clear the flag on each standard stream you called a `*_nonblock` method on:

```ruby
require "io/nonblock"

END { STDOUT.nonblock = false }
STDOUT.write_nonblock("foo\n")
```

## Documentation

The API documentation for `IO#nonblock`, `IO#nonblock=` and `IO#nonblock?` is on the `IO` page: https://docs.ruby-lang.org/en/master/IO.html#method-i-nonblock.

## Development

After checking out the repository, run `bundle install` to install dependencies. Then run `bundle exec rake test` to build the extension and run the tests.

To install the gem built from your checkout, run `bundle exec rake install`.

Maintainers release a new version in three steps:

1. Run `bundle exec rake bump` to increment the patch version. Run `bundle exec rake bump:minor` or `bundle exec rake bump:major` to increment the minor or major version. The task updates the version in `io-nonblock.gemspec` and commits it.
2. Run `bundle exec rake tag` to create a tag named `v` followed by the version, such as `v0.3.3`.
3. Push the commit and the tag to https://github.com/ruby/io-nonblock, for example with `git push origin master v0.3.3`.

Pushing the tag starts a GitHub Actions workflow that publishes the gem to [rubygems.org](https://rubygems.org/gems/io-nonblock) and creates a GitHub release.

## Contributing

Bug reports and pull requests are welcome on GitHub at https://github.com/ruby/io-nonblock.

## Security

Report security issues privately to the Ruby security team, as described at https://www.ruby-lang.org/en/security/. Use GitHub issues for other bugs.

## License

The gem is open source. You can use it under either the Ruby License, in [`COPYING`](https://github.com/ruby/io-nonblock/blob/master/COPYING), or the 2-Clause BSD License, in [`BSDL`](https://github.com/ruby/io-nonblock/blob/master/BSDL), at your option.
