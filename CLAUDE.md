# picoruby-polyfill

Usage is in README.md; the layout and the shape of tests are in DEVELOPMENT.md. Read both in full before starting work.

## Goal

This repository holds the tests that compare PicoRuby with CRuby and the issues on what differs. It is also the last resort for a stand-in with which a gem or an app can be tried on PicoRuby before the hurdle is lowered where it belongs. There is no such stand-in now, and it is meant to stay that way: patches kept outside PicoRuby are hard to maintain, and Ruby code loaded at boot does not fit a microcontroller.

The goal, the bar and the order in which to clear a hurdle are under "Goal" and "How to clear a hurdle" in the [CLAUDE.md of picoruby-bundler](https://github.com/bash0C7/picoruby-bundler/blob/main/CLAUDE.md). Read them first. Code comes here only when every earlier step has been ruled out for now.

- When adding code, write in the commit message body what it is there to try, why each earlier step does not do for now, and the condition under which it is removed.
- When that condition is met, or the trial is over, remove the code together with its tests.
- Remove a replacement when PicoRuby's built-in gem is enough for the gems and apps in use. It does not have to match CRuby in every detail.
- Do not make fixes tailored to a particular gem or framework. Fix the behavior that differs, and keep to the part that gems call.

Fix a difference when a gem, an app or a test that someone wants to run fails because of it. When nothing is known to fail, do not work on it: record it in an issue with the reason, close the issue as not planned, and reopen it when a real failure turns up. A difference that a user of the gem can run into and that stays gets a line in "Known limitations" of README.md with a link to its issue. Remove the line when the difference is fixed.

## Where changes go

The table is for a difference that the order above leaves here. Edit only this repository, and picoruby-bundler for an mrbgem. Do not patch the checkout of PicoRuby or mruby, or an installed gem; the CLAUDE.md of picoruby-bundler says how a fix is proposed to them. How the polyfill is put on `$LOAD_PATH` and required belongs to picoruby-bundler.

| Kind of difference | Place |
| --- | --- |
| A CRuby standard library or C extension is missing | The gem PicoRuby has for it, with an mrbgem in picoruby-bundler that adds what is missing. Without such a gem, an mrbgem that builds the C extension of the CRuby gem. `picoruby/lib/<feature>.rb` here only as the last resort |
| A core class or method behaves differently | An mrbgem in picoruby-bundler: `picoruby-cruby-core`, or `picoruby-posix-native` for files, IO and processes. The test is here |
| C code that PicoRuby's build leaves out, or C functions no built-in gem exposes to Ruby | An mrbgem in picoruby-bundler, added by its `examples/build_config/host-bundler.rb` |
| The VM semantics or the compiler differs | `corrections.rb` of `picoruby-core-gaps` in picoruby-bundler, when a gem or an app fails because of it. Otherwise an issue in this repository |
| A built-in gem's C code differs | An issue in this repository. The test is skipped with the reason and the issue number in `<name>_unsupported.txt` |

## Tracing a difference

- Run the same probe on CRuby and PicoRuby and show the difference in their output before fixing it.
- Follow the source that decides the behavior line by line and find the line that causes it. With `<picoruby>` as a PicoRuby checkout, the main places are:
  - Ruby parts of PicoRuby's built-in gems: `<picoruby>/mrbgems/<gem>/mrblib`
  - mruby's VM: `<picoruby>/mrbgems/picoruby-mruby/lib/mruby/src/vm.c`
  - PicoRuby's compiler: `<picoruby>/mrbgems/mruby-compiler/src/codegen.c`
- In a control experiment, change one variable only.
- Probes and stand-ins (stubs, swapped constants) used only to investigate one difference go in `tmp/` and are never used as the fix. Tools that also serve other investigations go in `tools/` and are committed.

## Tests

- Every fix comes with a test in the shape described under "Tests" in DEVELOPMENT.md.
- As more polyfill code loads at boot, tests with little heap headroom start to fail. Run the whole suite after adding polyfill code.

## Before a commit

- Run the whole suite with `rake test`, which builds PicoRuby at the revision `bundler-picoruby` pins into `test/cache/picoruby/<revision>` once, reuses it, and rebuilds when the build config changes. `rake picoruby:clean` removes other revisions, and `PICORUBY=<binary> rake test` uses that binary instead. The only SKIPs allowed are those with a reason in `<name>_unsupported.txt`, and those of a test in `REQUIRED_CONSTANTS` on a binary that lacks its constant.
- Write no comments in code. Put the reasons in the commit message body. Pass the changed Ruby files to `ruby tools/check_no_comments.rb <file>...` and confirm `0 comments`.
- Write development tools in Ruby. Read code structure with Prism.
