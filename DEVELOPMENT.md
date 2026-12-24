# Developing picoruby-polyfill

Where each kind of difference goes, how to trace a difference, and the checks to run before a commit are in CLAUDE.md.

## Layout

This repository is the gem `picoruby-polyfill`. The gem ships `picoruby/lib`, the license files and `README.md`, as listed in `spec.files` of `picoruby-polyfill.gemspec`.

| Part | Runs on | In the gem | Role |
| --- | --- | --- | --- |
| `picoruby/lib/<feature>.rb` | PicoRuby | Yes | Replacements for CRuby's standard library and C extensions. File names match CRuby's feature names |
| `picoruby/lib/picoruby_polyfill.rb`, `picoruby/lib/picoruby_polyfill/` | PicoRuby | Yes | Give a `require` of a gem's C extension the one picoruby-bundler builds into PicoRuby. `picoruby_polyfill.rb` raises `LoadError` on a PicoRuby without `CRubyCoreConvert` or `PosixNative` |
| `test/polyfillability` | CRuby and PicoRuby | No | Polyfillability tests. Run the same code on CRuby and PicoRuby and compare the results |
| `tools` | CRuby | No | Development scripts |

picoruby-bundler (https://github.com/bash0C7/picoruby-bundler) loads the gem on PicoRuby through two entries of `spec.metadata` in the gemspec. In the `.bundle/picoruby/boot.rb` it writes on `bundle install`, it puts the gem's `picoruby_load_path` directory (`picoruby/lib`) in front of `$LOAD_PATH` and requires the `picoruby_require` feature (`picoruby_polyfill`). `picoruby/lib` is not in the gem's `require_paths`, so on CRuby its files are not on `$LOAD_PATH`.

`require "yaml"` loads the psych of CRuby or the psych gem that a `Gemfile.lock` pins, and `picoruby_polyfill/psych_native.rb` stands in for its `psych.so` with `PsychNative` of picoruby-bundler. The C extension and the Ruby files of psych meet at the same methods from 5.3.1 on, so the versions need not be equal; an older psych raises `LoadError`.

The methods and classes that make PicoRuby's core behave as CRuby's are in the mrbgems `picoruby-cruby-core` and `picoruby-posix-native` of picoruby-bundler, compiled into the binary. Their tests are here, since they compare PicoRuby with CRuby as the rest do.

`StdlibOnBuiltin::NAMES` lists the features whose CRuby file is loaded, after the built-in one is required, from the first directory on `$LOAD_PATH` that has it: `time`.

`require "json"` loads the json gem: CRuby's default gem, or the gem a `Gemfile.lock` pins. `json_native.rb` gives it the C extensions `JSON::Ext::Parser` and `JSON::Ext::Generator` from `JsonNative` of picoruby-bundler, which has those of 2.18.0, 2.21.2 and 3.3.2, since the Ruby files and the C extensions of json change together. json 2.18 gets those of 2.18.0, later 2.x those of 2.21.2 and 3.x those of 3.3.2.

The prism gem loads its FFI backend, `lib/prism/ffi.rb`, on every engine but CRuby's. `StdlibOnBuiltin::REPLACEMENTS` makes a `require` of a name ending in `prism/ffi` load `picoruby_polyfill/prism_ffi.rb` instead, on a PicoRuby that defines `PrismNative`. That module is defined by picoruby-bundler's `examples/build_config/host-bundler.rb`, which builds the serialization functions of the Prism inside `mruby-compiler` into PicoRuby. `prism_ffi.rb` is `lib/prism/ffi.rb` with the calls into libprism made to `PrismNative`, and raises the errors of the gem's C extension for options of the wrong type. A PicoRuby without `PrismNative` loads the gem's own `lib/prism/ffi.rb`.

C extensions of gems that picoruby-bundler builds into PicoRuby are loaded through `StdlibOnBuiltin::REPLACEMENTS` too. Where the gem requires its extension, `picoruby_polyfill/<gem>_native.rb` is loaded instead. It checks through `PicorubyPolyfillNativeExtension` (`native_extension.rb`) that the gem has the version the extension was built from, raises `LoadError` otherwise, and calls `load` of the module:

| Module | The `require` it answers |
| --- | --- |
| `HerbNative` | `herb/herb` |
| `NokogiriNative` | `nokogiri/nokogiri` |
| `FiddleNative` | `fiddle/ffi_backend`, which the fiddle gem requires on every engine but CRuby's. `fiddle_native.rb` also defines `Fiddle::FFI.errno`, from which the gem reads `Fiddle.last_error` there |
| `RaccNative` | `racc/cparse`. With another version of racc, the parser runs on racc's runtime written in Ruby |
| `BcryptNative` | `bcrypt_ext` |
| `PsychNative` | `psych.so` |
| `RubyLLNative` | `libll` |
| `OgaNative` | `liboga` |
| `DateNative` | `date_core` |
| `JsonNative` | `json/ext/parser` and `json/ext/generator` |
| `SyslogNative` | `syslog_ext` |
| `Sqlite3Native` | `sqlite3/sqlite3_native` |

The C extensions of date, syslog and sqlite3 define what their gem's Ruby files of other versions call too, so the version is not checked. `PicorubyBundler::EXTENSIONS` tells `Bundler.require` of picoruby-bundler which C extensions are there.

`sqlite3_native.rb` waits for a locked database outside SQLite. A busy handler runs in a callback of C, where a task cannot switch, so a `sleep` there also stopped the thread that held the lock until the time was over. The callback answers `false` at once, and `Statement#step` and `to_a` call the handler of the program and try again. `execute_batch2` still waits in the callback, since its statements before the locked one have run.

`Herb` reads `RUBY_PATCHLEVEL` before that, which `picoruby-cruby-core` defines as 0, the value of a released version, since mruby has no patch level.

The C extension of bindex (`skiptrace/internal/cruby`) takes the bindings of all frames whenever an error is raised, which the development error pages of Rails use. bindex requires it only when `RUBY_ENGINE` is `ruby`. On a PicoRuby that defines `FrameNative`, `picoruby_polyfill/skiptrace_native.rb` is loaded with bindex's `skiptrace/location` instead, and sets `CRubyCoreRaise.on_raise`, which `Kernel#raise` calls. Without bindex no error takes bindings.

A backtrace shows a method of `picoruby/lib` as CRuby shows a method written in C: one line with the file and line of its caller and the label CRuby gives, such as `'Array#map'`. `picoruby_polyfill.rb` adds the directory to `FrameNative.core_paths` for that. To see the frames inside `picoruby/lib` while working on them, call `FrameNative.core_paths.clear` first.

`require "ripper"` loads `picoruby/lib/ripper.rb`, which requires the prism gem and its `prism/translation/ripper/shim`, so that `Ripper` is `Prism::Translation::Ripper`, and adds what CRuby's `Ripper` has and the translation lacks: `Ripper::Version`, `Ripper.dedent_string`, `Ripper.slice`, `Ripper.token_match`, `Ripper::TokenPattern`, `Ripper::Lexer#tokenize`, `Ripper::Lexer::State#==` of two states, the `NONE` of `Ripper.lex_state_name(0)`, the first line given to `Ripper.new`, and the class names without the `Prism::Translation::` prefix. `picoruby/lib/ripper/core.rb`, `lexer.rb`, `filter.rb` and `sexp.rb` require `ripper`. The differences left are the `ripper_unsupported.txt` entries, the `state` of the tokens `Ripper.lex` returns, and the messages of `raise_errors`, which come from prism's parser instead of parse.y.

`nio4r_ext.rb` stands for the C extension of the nio4r gem. It loads the gem's pure Ruby `nio/monitor`, `nio/selector` and `nio/bytebuffer`, makes `NIO::Selector#select` return `nil` when nothing is ready, and gives `NIO::ByteBuffer` `size` in place of `put`, as the C extension does.

`rbconfig` on PicoRuby comes from picoruby-bundler, which writes CRuby's `RbConfig` at `bundle install`. Files here that require `rbconfig` use that one.

## Tests

```
rake test
```

`rake test` builds PicoRuby with `bundler-picoruby`'s build (`Bundler::Picoruby.build`) at the revision that `bundler-picoruby` pins, into `test/cache/picoruby/<revision>`. It builds once and reuses the result, and rebuilds when `bundler-picoruby`'s build config or its `mrbgems` change. `rake picoruby:clean` removes the directories of the other revisions. The binary is `test/cache/picoruby/<revision>/build/host/bin/picoruby`.

```
PICORUBY=<binary> rake test
```

runs the tests on `<binary>` and builds nothing. `<binary>` is a PicoRuby built as described in picoruby-bundler's README.

| Task | What it checks |
| --- | --- |
| `rake test:polyfillability` | Runs each test in `test/polyfillability` on CRuby and PicoRuby, and checks that both exit 0, print no `NG` line and the same standard output, and that every name in `<name>_methods.txt` is checked |

`rake test:polyfillability` runs `bundle install` on this repository's `Gemfile`, which holds this gem and `bundler-picoruby`, and then `test/polyfillability/run.rb`. `run.rb` writes the files of `.bundle/picoruby` for that `Gemfile` with `bundler-picoruby`, as `bundle install` does for an app, and PicoRuby loads `test/polyfillability/setup.rb` before each test, which boots from them and sets up that bundle. To test with a local checkout of picoruby-bundler, run `bundle config set --local local.bundler-picoruby <checkout>`.

`json_common` runs its script in a child interpreter (`RbConfig.ruby` on CRuby, `PICORUBY` on PicoRuby), so that `json/common` is the first json file the process requires. `sqlite3` runs the sqlite3 gem 2.11.0 on both.

`JSON_VERSION=3.3.2 PICORUBY=<binary> ruby test/polyfillability/run.rb json json_common` runs those tests against json 3.3.2 (`gem install json -v 3.3.2`). On CRuby the tests call `gem "json", <version>`; for PicoRuby `run.rb` puts the gem's `lib` on the load path in the generated `bundle.literals`. Without `JSON_VERSION` the tests run the default gem, 2.18.0. The method lists are `json_methods.txt` for 2.18.0 and `json_3.3_methods.txt`, written by `dump_methods.rb`; `json_add` does not run for json 3, which has no `json/add`.

`fiddle` runs only on a PicoRuby that defines `FiddleNative`, which needs libffi. On any other, `run.rb` prints `SKIP <name>: <reason>` in place of `PASS` or `FAIL`, and the task still exits 0. `REQUIRED_CONSTANTS` in `run.rb` names the constant and the reason.

PicoRuby runs each test with the heap size `bundle picoruby exec` gives an app: `PICORUBY_HEAP_SIZE`, or picoruby-bundler's default when it is unset. A PicoRuby on the libc allocator, as picoruby-bundler builds it, ignores the heap size. Each test is stopped after `RUN_TIMEOUT` seconds (default 120). To run some of them, list their names.

```
ruby test/polyfillability/run.rb <name> [<name>...]
```

`run.rb` run directly uses `PICORUBY=<binary>`, or `picoruby` on `PATH` when `PICORUBY` is unset. The binary that `rake test` builds is `test/cache/picoruby/<revision>/build/host/bin/picoruby`.

### Tests in `test/polyfillability`

A test consists of the following files. Adding `<name>` to `NAMES` in `test/polyfillability/run.rb` makes `rake test:polyfillability` run it.

| File | Contents |
| --- | --- |
| `<name>_test.rb` | After `require_relative "check"`, a series of `check(label, expected) { ... }`, `check_raises(label, klass, message)` and `observe(label) { ... }`, ending with `check_finish`. `check` and `check_raises` print `ok <label>` on a match and `NG <label>: ...` otherwise. `observe` prints `ok <label>` and, on the next line, the block's value or the exception it raised, so the comparison of the two outputs checks the value |
| `<name>_methods.txt` | The names of the methods and classes checked, one per line. CRuby's output needs an `ok` line whose label starts with that name as its first word. A list of a CRuby library's API is written by `dump_methods.rb`; a list of the behaviors one fix changes is written with its test |
| `<name>_unsupported.txt` | Names from `<name>_methods.txt` that PicoRuby cannot match, as `<name>: <reason>`. These names need no `ok` line |

Values that vary by OS or machine are printed rather than written as expected values. `run.rb` compares CRuby's and PicoRuby's output line by line. It sets `CRUBY` to the path of CRuby, with which `openssl_ssl_test.rb` starts the TLS server `tls_server.rb`.

`ruby test/polyfillability/dump_methods.rb [<dir>]` writes the API lists from the running CRuby into `test/polyfillability`, or into `<dir>`.

## Tools

| Script | What it does |
| --- | --- |
| `tools/check_no_comments.rb <file>...` | Prints the comment lines in the given Ruby files and exits 1 if there are any |
| `tools/gen_ll_parser.rb <grammar.rll> <output.rb>` | Compiles a ruby-ll grammar with the ruby-ll 2.2.0 compiler and writes the parser without the comments the compiler emits. `test/polyfillability/libll_fixtures/sample_parser.rb` is made from `sample_parser.rll` |
| `tools/rb_api.rb defs\|calls\|call-names\|gvars\|consts <file-or-dir>... [-- <name>...]` | Lists, with Prism, the methods a Ruby file defines, the calls it makes, the global variables it reads, writes and aliases, or the qualified constants it names, limited to the names after `--` (for `consts`, the names that start with one of them). A directory stands for every `.rb` file under it |
| `tools/c_func.rb list\|func\|decls\|calls\|assign\|macro\|preproc <file> [<name>]` | Reads C source with tree-sitter: lists functions, prints one function, or lists declarations, calls, assignments, macros or preprocessor branches. `TREE_SITTER_C` names the grammar library |
| `tools/api_gap.rb <cruby-api> <picoruby-api> <source>...` | For each method name in CRuby's API list that the sources call, prints whether PicoRuby's list has it too, CRuby's owners, and the number of calls with the first one |
| `tools/native_gems.rb <app>...` | Lists the gems in each app's `Gemfile.lock` that have C extensions or a platform |
| `tools/sqlite_virtual_tables.rb <config.json>` | Opens each database the JSON config names with the `sqlite3` command in read-only mode and counts its virtual tables by module |
| `tools/project_survey.rb <repo>...` | Clones each repository (`<owner>/<name>`, or `<name>` under bash0C7) into `tmp/projects`, adds the two lines to its `Gemfile`, and runs `SURVEY_COMMAND` (default: `Bundler.require`) on CRuby and PicoRuby. Writes `tmp/projects/<name>[-<command>].log` |
| `tools/testunit_faults.rb <log> [<marker>]` | Groups the failures, errors and omissions in test-unit output by cause. With a marker, reads the section of the log from that line to the next line starting with `-- ` |

The tools that read code structure use `tools/Gemfile`: `BUNDLE_GEMFILE=tools/Gemfile bundle exec ruby tools/<tool>`.
