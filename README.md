# picoruby-polyfill

The tests that compare PicoRuby, built with [picoruby-bundler](https://github.com/bash0C7/picoruby-bundler), with CRuby, and the issues on what still differs.

This gem held replacements for parts of CRuby's standard library and C extensions. It has no code any more: PicoRuby's own gems and the mrbgems of picoruby-bundler have taken the place of all of it. An app does not need the gem. Take the line `gem "picoruby-polyfill"` out of its `Gemfile`, and run `bundle install` and `bundle picoruby build`. A `Gemfile` that keeps the line works as well.

## Known limitations

PicoRuby built with picoruby-bundler behaves differently from CRuby here. The linked issues have the causes.

| On PicoRuby | Issue |
| --- | --- |
| A `String` is in UTF-8 or BINARY only. `encode` and `force_encoding` raise for other encodings such as Shift_JIS, except that `encode` to UTF-16, UTF-32, ISO-8859-1 and Windows-1252 returns the bytes as BINARY and `encode` from them works, and `File.read(path, encoding: "Shift_JIS:UTF-8")` returns the bytes unconverted without an error. The mail gem sends in UTF-8, but cannot decode a received mail in ISO-2022-JP | [#30](https://github.com/bash0C7/picoruby-polyfill/issues/30) |
| A UTF-8 and a BINARY `String` of the same bytes are equal, also as keys of a `Hash` | [#19](https://github.com/bash0C7/picoruby-polyfill/issues/19) |
| `to_enum` without a size block for a method of a core class, as in `[1].to_enum(:each)`, has a `size`, which is `nil` on CRuby | [#35](https://github.com/bash0C7/picoruby-polyfill/issues/35) |
| A seed of `Random` or `srand` gives another sequence of numbers than on CRuby, the same on each run | [#36](https://github.com/bash0C7/picoruby-polyfill/issues/36) |
| The message of a system call error does not name the C function (`@ rb_sysopen`) | [#36](https://github.com/bash0C7/picoruby-polyfill/issues/36) |
| `Ractor` is not defined | [#20](https://github.com/bash0C7/picoruby-polyfill/issues/20) |
| `TracePoint` is not defined, so power_assert does not load | [#14](https://github.com/bash0C7/picoruby-polyfill/issues/14) |
| The debug gem does not load | [#15](https://github.com/bash0C7/picoruby-polyfill/issues/15) |
| An encoding comment and a `# frozen_string_literal: true` comment in a source file have no effect, and `Coverage` measures nothing. barby and prawn do not run | [#38](https://github.com/bash0C7/picoruby-polyfill/issues/38) |
| `IO::Buffer` is not defined | [#25](https://github.com/bash0C7/picoruby-polyfill/issues/25) |
| A `Time` has microseconds, not nanoseconds | [#4](https://github.com/bash0C7/picoruby-polyfill/issues/4) |
| `Thread`, `StringIO`, `Pathname`, `bigdecimal`, `digest`, `etc`, `openssl` and `zlib` are PicoRuby's built-in ones and lack parts of CRuby's: `openssl` has digests, HMAC, PBKDF2 and AES in CBC and GCM and a TLS 1.2 client, but no TLS server, client certificates or public keys | [#34](https://github.com/bash0C7/picoruby-polyfill/issues/34) |
| Some messages of errors raised in mruby's C code differ | [#21](https://github.com/bash0C7/picoruby-polyfill/issues/21) |
| `Prism.parse_stream` and `Prism::StringQuery` are not defined | The README of `picoruby-prism` in PicoRuby |
| ffi cannot run a callback on a thread that a C library started, and ends the process with a message | |

## License

MIT (`LICENSE`).
