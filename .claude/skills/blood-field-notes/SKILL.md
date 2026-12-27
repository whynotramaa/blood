---
name: blood-field-notes
description: Practical notes for writing Blood (blood-lang) code in this repository. Covers installing the compiler in a fresh container, the working loop, project templates that pass, and places where the official docs and the 0.0.19 compiler disagree. Use together with the `blood` skill whenever a task creates, edits, runs or debugs `.blood` files or a `package.blood`.
---

# Blood field notes

Read the `blood` skill first. It is the upstream reference, copied without changes. This file adds what turned up when the 0.0.19 compiler was run on Linux x86-64 in December 2026. When either file and the compiler disagree, believe the compiler.

## Start of a session

```sh
sh .claude/skills/blood-field-notes/scripts/setup.sh /usr/local/bin
```

This installs the pinned version into `~/.blood` with a checksum check and links `blood` into the directory you pass. It does nothing if that version is already there. Set `BLOOD_VERSION` to use another one. The upstream installer's own "latest" lookup can fail with a 403 behind a proxy, so the script always names a version.

If the source would help, clone `https://github.com/anomalyco/blood` outside this repository. `std/`, `pkg/*/README.md` and `bench/everyday/` are the best things to read.

## Bloodshot (film studio)

[Bloodshot](https://github.com/anomalyco/bloodshot) makes films in Blood. To install it on Ubuntu 24.04 x86-64, as root:

```sh
bash .claude/skills/blood-field-notes/scripts/setup-bloodshot.sh /usr/local/bin
```

This installs the `bloodshot` CLI (viewer and updates only), a source checkout in `~/anomalyco/bloodshot` (set `BLOODSHOT_DIR` to move it) and the libraries it needs. Films are built from the checkout:

```sh
export BLOOD_CC=clang-20 PATH="$HOME/.local/opt/ffmpeg-8.1/bin:$PATH"
./scripts/bloodshot verify copper_relay
./scripts/bloodshot render copper_relay target/relay.mp4
```

- Read `skills/bloodshot/SKILL.md` in the checkout before writing a film. Its links only work from there.
- Bloodshot needs Blood 0.0.23 and keeps its own copy in `.toolchain/`. Elsewhere `blood` stays at the version pinned above; inside the checkout it downloads and runs 0.0.23, because `workspace.blood` pins it. Build films with `./scripts/bloodshot`, which also sets up the native libraries.
- With no GPU, `copper_relay` (150 frames, 1080p) rendered at about 2.8 frames a second on 4 cores.

## The loop

```
 write the signature       fn f(x: T) -> U needs { S } fails { E }
        |
 look up std/pkg names     blood map --sig 'std.VecDeque*'
        |
 write code and a test
        |
 blood test                repeat until it passes
        |
 blood check               covers code no test reaches, such as main
 blood lint FILE...
 blood build -o ./app
```

- Never guess an API name. `sql.sqlite.Options` looks right and does not exist (it is `OpenOptions`). Look first with `blood map --sig 'pkg.*'` or `blood show NAME`.
- `blood map` and `blood show` need the project to parse. With a syntax error or an unbound name in the tree they print that error and nothing else. Look names up from a clean project, or search the source clone.
- With packages installed, a bare `blood lint` also reports on the packages. Name your own files.
- One mistake can hide others. A call that fails with two error types may name only one at a time, so fix, rerun and repeat.
- `blood test` stops at a refused definition but still runs the other tests. `refused=1` is a compile error, `failed=1` is a real failure.
- For a failing property test, use the printed `--replay` token. The `reduced:` line is the smallest input found.
- HTTP plus SQLite took about 20 seconds for the first test and 45 for the first release build on 4 cores. A small program takes about a second.

## Templates

Each folder under `templates/` was checked and tested. Copy one, then rename the package and the namespace.

| Folder | Shows |
|---|---|
| `ledger` | File CLI: parsing with line-numbered errors, `Map` totals, JSON, exit codes, `MemFs` test, property test |
| `greet` | `@derive(cli.Command)` flags and help, output checked with `Stdio.Capture` |
| `notes` | JSON API on SQLite: `@derive(http.Api)`, a `sql.Db` layer, domain errors mapped to HTTP status, loopback test, the caps and grants these packages need |
| `language` | Traits, generics, recursive enums, linear types, refined types, contracts, `for ... else` |

Run `blood pkg lock` after copying `notes`.

## Where the docs and the compiler differ

| The docs say or suggest | What 0.0.19 does |
|---|---|
| `dyn Shape` appears in closure type examples | Refused: there are no trait objects yet. Use a closed `enum`, a `<T: Trait>` parameter, or a `service` with layers |
| Clang 16+ is enough | True for native builds. With Clang 18, wasm builds fail on `getelementptr nuw`. Use Clang 19 or newer: `BLOOD_CC=clang-19 BLOOD_WASM_LD=wasm-ld-19` |
| `wasm32-wasip1` supports `Stdio` | A plain `main` that writes to stdout failed to link with `undefined symbol: write`. `--target wasm32-unknown-unknown --emit cdylib` with `@export` did work |

An `@export` function also needs its C name in the manifest: `ffi: Ffi { symbols: ["add_sq"] }`.

## Habits from other languages that fail here

| Habit | In Blood |
|---|---|
| `Some(1)`, `x as u64`, `let mut x` | `.Some(1)`, `x.to_u64()`, `let x: u64 = 1` |
| `a + "b"` | `"${a}b"`, or `s.push("b")` |
| `a + b` with `u32` and `u64` | Convert one side. Only comparisons and shift counts widen |
| `v.push(s[0..1])` into a `Vec<str>` | `v.push(s[0..1].clone())`: a slice is a view |
| `.to_owned()` on a `str` from `split` | Those are already owned. Use `.clone()`, or nothing |
| `fn f(x: S) -> S { x }` | `move x: S`, or return `x.clone()` |
| `let w = v[0]`, then `v.push(..)`, then use `w` | `v[0].clone()`, or finish with `w` first |
| `move v[0]` | `v.swap_remove(0)?`, or `std.mem.take(mut v[0])` |
| `for k in map` | `m.for_each { k, v => .. }`, or `for k in m.keys_view()` |
| Storing a closure in a `let` | Pass it directly at the call |
| `if xs.any { x => .. } { .. }` | `if xs.any({ x => .. }) { .. }` |
| `loop (i = 0) { if done { break i } }` | Every path must end in `break` or `continue(i + 1)` |
| `(opt ?? []).len()` | Give the `[]` a type first: `let none: Vec<u64> = []` |
| `impl http.Status for sql.Error` | Refused when neither belongs to you. Declare your own error and convert at the layer |

Unsigned subtraction traps when it goes below zero, in release builds too. Compare first, or use `checked_sub` or `saturating_sub`.

## Worth reaching for

These come from the checked examples on [blood-lang.org](https://blood-lang.org/llms.txt), which were run here on 0.0.19. Fetch `https://blood-lang.org/NAME.blood.txt` for the full source. A session's network settings may need to allow that host.

| Need | Use | Example |
|---|---|---|
| Prove that a small state machine never reaches a bad state | `verify.Model` with `try_explore`, then assert `.Proved`. Put `verify` in `test_deps` | `airlock` |
| Test what happens when a write fails | `provide { std.sim.SimDisk, std.sys.SimFs, .. }` and `std.sim.Disk.faults(.{ eio_at: 2, space: 0 })` | `examples` |
| Generate random actions for a property test | `@derive(std.Draw)` on the action enum, then `random.draw<Action>()` | `shrinking` (fails on purpose) |
| Match a small range with no `_` arm | `type Month = u8 where self >= 1 && self <= 12`. A guard such as `if n >= 1 && n <= 12` narrows a plain `u8` | `refinements` |
| Return a borrow with no lifetime syntax | `fn longer(x: str, y: str) -> view str` | `examples` |
| Run tasks together, race them, or cap how many run | `all`, `race`, `race_ok`, `scope(max_concurrency = 2)` | `concurrency` |
| Rename or omit JSON fields | `@std.Json(rename: "target")`, `@std.Json(omit_empty: true)` | `derive-json` |
| CLI with a program name and version | `cli.try_parse_env_as<Args>("name", "0.1.0")?` | `orbit` |
| Store structs as columns | `@derive(Copy, std.SoA)`, then `Star.SoA.new()` | `derive-soa` |

## Design defaults

- Put logic in pure functions. Let `main` do only wiring, messages and exit codes.
- Ask for the narrowest service (`std.sys.Fs`, not `Host`). `Host` belongs in `main`.
- Give each module its own small error `enum`. Convert foreign errors at the boundary by naming the cases you expect.
- Test through services (`MemFs`, `Clock.Fixed`, `Stdio.Capture`, `sql.sqlite.Memory`, `http.Call.Loopback`) before reaching for real files or sockets.
- Write a property test when a law is easy to state, such as a round trip or a preserved total.
- Use `std.SecureMap` for keys that come from users or the network.
- Blood is pre-alpha and its crypto and TLS are unaudited. Say so when a task heads for production, and put a proxy such as Caddy in front for TLS.

## Updating

The `blood` skill was copied from upstream commit `2ce11feb79cfe370f4844052270ef270abc9ef38`. To move to a new release, change the version in `scripts/setup.sh`, copy `skills/blood/{SKILL.md,references,examples}` from that release's tag, run `blood test` in every template, and recheck the table of differences above.
