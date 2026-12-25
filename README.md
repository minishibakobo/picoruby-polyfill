# picoruby-polyfill

This repository has done its work and is archived. Everything is in [picoruby-bundler](https://github.com/bash0C7/picoruby-bundler).

It began as a gem with replacements for the parts of CRuby's standard library and C extensions that PicoRuby lacked. PicoRuby's own gems and the mrbgems of picoruby-bundler have taken the place of all of them.

| What was here | Where it is |
| --- | --- |
| The replacements | The binary that `bundle picoruby build` makes |
| The tests that compare PicoRuby with CRuby | `test/core` of picoruby-bundler |
| Known limitations | [README of picoruby-bundler](https://github.com/bash0C7/picoruby-bundler#known-limitations) |
| The issues on what still differs | [picoruby-bundler #11 to #22](https://github.com/bash0C7/picoruby-bundler/issues?q=is%3Aissue). The old ones stay here to read |

If your `Gemfile` has `gem "picoruby-polyfill"`, take the line out and run `bundle install`. A `Gemfile` that keeps it works as well: the gem is empty.

## License

MIT (`LICENSE`).
