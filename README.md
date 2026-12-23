# picoruby-polyfill

Replacements for parts of CRuby's standard library and C extensions, and methods that make PicoRuby's core classes behave as CRuby's, so that pure Ruby gems written for CRuby run on PicoRuby unchanged. It is loaded by the Bundler plugin [picoruby-bundler](https://github.com/bash0C7/picoruby-bundler).

This gem is temporary. It lets you try gems on PicoRuby now, and its parts are removed as PicoRuby, mrbgems and other gems take their place.

## Installing

Add these lines after the `source` line of your app's `Gemfile`, then run `bundle install` on CRuby.

```ruby
plugin "bundler-picoruby", git: "https://github.com/bash0C7/picoruby-bundler"
gem "picoruby-polyfill", git: "https://github.com/bash0C7/picoruby-polyfill"
```

Building PicoRuby and running your app on it are described in the README of picoruby-bundler. On CRuby, this gem changes nothing.

`require "prism"` and `require "ripper"` need a PicoRuby built with picoruby-bundler's `examples/build_config/host-bundler.rb`, and the prism gem pinned to the version of the Prism in that PicoRuby, as the README of picoruby-bundler describes. `Ripper` is the prism gem's `Prism::Translation::Ripper`.

## Usage

```
bundle picoruby polyfills
```

lists the files that picoruby-bundler and this gem put in front of PicoRuby's `$LOAD_PATH`, and for each one the files of your gems and of the standard library it takes the place of.

## Known limitations

PicoRuby behaves differently from CRuby here even with this gem. The linked issues have the causes.

| On PicoRuby | Issue |
| --- | --- |
| A `String` is in UTF-8 or BINARY only. `encode` and `force_encoding` raise for other encodings such as Shift_JIS, except that `encode` to UTF-16 and UTF-32 returns the bytes as BINARY and `encode` from them works, and `File.read(path, encoding: "Shift_JIS:UTF-8")` returns the bytes unconverted without an error | [#30](https://github.com/bash0C7/picoruby-polyfill/issues/30) |
| A UTF-8 and a BINARY `String` of the same bytes are equal, also as keys of a `Hash` | [#19](https://github.com/bash0C7/picoruby-polyfill/issues/19) |
| `rescue` with a module that defines `===` does not catch the error, so rspec prints "0 failures" for a failing example | [#8](https://github.com/bash0C7/picoruby-polyfill/issues/8) |
| A call to a private method with a receiver raises `NoMethodError` and does not call `method_missing` | [#29](https://github.com/bash0C7/picoruby-polyfill/issues/29) |
| A method defined at the top level is public | [#33](https://github.com/bash0C7/picoruby-polyfill/issues/33) |
| `Ractor` is not defined | [#20](https://github.com/bash0C7/picoruby-polyfill/issues/20) |
| `TracePoint` is not defined, so power_assert does not load | [#14](https://github.com/bash0C7/picoruby-polyfill/issues/14) |
| The debug gem does not load | [#15](https://github.com/bash0C7/picoruby-polyfill/issues/15) |
| `accept_nonblock`, `recv_nonblock` and `recvfrom_nonblock` of a socket raise `Errno::EAGAIN` instead of `IO::EAGAINWaitReadable`, and do not take `exception: false` | [#26](https://github.com/bash0C7/picoruby-polyfill/issues/26) |
| `IO::Buffer` is not defined | [#25](https://github.com/bash0C7/picoruby-polyfill/issues/25) |
| A `Time` has microseconds, not nanoseconds | [#4](https://github.com/bash0C7/picoruby-polyfill/issues/4) |
| `Thread`, `StringIO`, `Pathname`, `bigdecimal`, `digest`, `etc`, `openssl` and `zlib` are PicoRuby's built-in ones and lack parts of CRuby's: `openssl` has digests, HMAC, PBKDF2 and AES in CBC and GCM and a TLS 1.2 client, but no TLS server, client certificates or public keys | [#34](https://github.com/bash0C7/picoruby-polyfill/issues/34) |
| Some messages of errors raised in mruby's C code differ | [#21](https://github.com/bash0C7/picoruby-polyfill/issues/21) |
| Some settings and options of sqlite3 differ | [#22](https://github.com/bash0C7/picoruby-polyfill/issues/22) |

## License

MIT (`LICENSE`), except for the following.

Two files under the MIT license of the prism gem (`LICENSE.prism`):

- `picoruby/lib/picoruby_polyfill/prism_ffi.rb`, derived from `lib/prism/ffi.rb` of [prism](https://github.com/ruby/prism) 2.1.0
- `picoruby/lib/picoruby_polyfill/prism_ripper_sexp.rb`, derived from `lib/prism/translation/ripper/sexp.rb` of prism 2.1.0

Two files under the Mozilla Public License 2.0 (`LICENSE.MPL-2.0`):

- `picoruby/lib/liboga.rb`, derived from the lexer of [oga](https://github.com/yorickpeterse/oga) 3.4
- `picoruby/lib/libll.rb`, derived from the driver of [ruby-ll](https://github.com/yorickpeterse/ruby-ll) 2.1.4

This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0. If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.
