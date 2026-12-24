# Developing picoruby-polyfill

Where each kind of difference goes, how to trace a difference, and the checks to run before a commit are in CLAUDE.md.

## Layout

| Part | Role |
| --- | --- |
| `test/polyfillability` | Tests that run the same code on CRuby and PicoRuby and compare the results |
| `tools` | Development scripts |

The gem `picoruby-polyfill` ships its license and README only. The code under test is in PicoRuby and in the mrbgems of picoruby-bundler (https://github.com/bash0C7/picoruby-bundler), and its DEVELOPMENT.md describes it.

A replacement that has to be tried before it has a place goes to `picoruby/lib`, with `spec.metadata = { "picoruby_load_path" => "picoruby/lib" }` in the gemspec. picoruby-bundler puts that directory in front of `$LOAD_PATH` on PicoRuby. CLAUDE.md says when that is allowed.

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

`fiddle` and `ffi` run only on a PicoRuby that defines `FiddleNative` and `FFINative`, which need libffi. On any other, `run.rb` prints `SKIP <name>: <reason>` in place of `PASS` or `FAIL`, and the task still exits 0. `REQUIRED_CONSTANTS` in `run.rb` names the constant and the reason.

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
