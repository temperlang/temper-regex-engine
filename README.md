# Temper Regex Engine

A regex engine in temper.

It's a backtracking NFA that explores each state at each position at most once
per search. When a pattern has no anchors, a DFA also answers `found` on its
own and ends other searches early when nothing matches. It works on backends
without regex engines in them (like lua).

## Testing

```bash
temper test
```

runs the tests in `nfa/test` on every backend. They build patterns from
regex literals, so they need no other library.

The Lua scripts in `scripts/` run on a Lua build. `scripts/test.lua` also
parses patterns with
[temper-regex-parser](https://github.com/temperlang/temper-regex-parser),
so build both libraries in one work root: a directory holding a checkout of
each, beside each other.

```bash
cd regex  # holds temper-regex-engine/ and temper-regex-parser/
temper build -b lua
export LUA_PATH="temper.out/lua/?.lua;temper.out/lua/?/init.lua"
lua temper-regex-engine/scripts/test.lua
lua temper-regex-engine/scripts/test-bytes.lua
```

Benchmarks run the same way:

```
$ lua temper-regex-engine/scripts/bench.lua
::found
Temper: 306.05
Opt: 396.2

::find
Temper: 38.51
Opt: 43.41

::replace
Temper: 33.04
Opt: 32.89

::split
Temper: 42.57
Opt: 49.07
```

## Example bundling for Temper

First install luamin into this directory.

```bash
npm install luamin@1.0.4
```

Then you can run the following. The bundle has only the modules
`TemperRegexNFA` needs, not the bench or tests.

```bash
temper build -b lua

lua bundler.lua bundle.lua \
    temper.out/lua/temper-regex-engine/ctype.lua \
    temper.out/lua/temper-regex-engine/dfa/dfa.lua \
    temper.out/lua/temper-regex-engine/dfa/javascript.lua \
    temper.out/lua/temper-regex-engine/dfa/lua.lua \
    temper.out/lua/temper-regex-engine/nfa/engine.lua \
    temper.out/lua/temper-regex-engine/nfa/matcher.lua \
    temper.out/lua/temper-regex-engine/nfa/nfa.lua \
    temper.out/lua/temper-regex-engine/nfa/stack.lua \
    temper.out/lua/temper-regex-engine/nfa/state.lua \
    temper.out/lua/temper-regex-engine/regex.lua \
    temper.out/lua/temper-regex-engine/util.lua

node scripts/minify.mjs bundle.lua bundle.min.lua
```

Temper's Lua backend uses the result as
`crates/temper-be-lua/runtime/temper-core/regex/runtime.lua`, which
`temper.regexformatter_regexformat` in its `temper-core/init.lua` loads.
Build with the Temper that will bundle it, since the bundle calls its
`temper-core` functions.
