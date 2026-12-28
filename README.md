# Dot Matrix Deck

Run a Game Boy test ROM headlessly and inspect how CPU instructions, timers, memory, and pixel output interact. Dot Matrix Deck is written in Zig.

See the [hardware roadmap](ROADMAP.md) for coverage and verification commands.

[Detailed reference](REFERENCE.md) · [Architecture](REFERENCE.md#architecture) · [Timing model](REFERENCE.md#timing-model)

[Development plan and acceptance checks](DIRECTION.md)

## Requirements

You need Zig 0.16 or later.

The headless build needs no other tools.
The windowed frontend needs the SDL2 development library.
On Windows, the build searches common MSYS2 and vcpkg prefixes.
You can set `SDL2_DIR` to an SDL2 prefix.
You can also pass `-Dsdl2=<prefix>` on the build line.

## Setup

Fetch the source.

```text
git clone https://github.com/DanielCuevas1208/dot-matrix-deck.git
cd dot-matrix-deck
```

Build the headless tools.

```text
zig build -Dsdl2=off
```

Build the windowed frontend when SDL2 is installed.

```text
zig build
```

## Run the demo

Run the bundled demo and check its verdict.

```text
zig build run-demo -Dsdl2=off
```

Sample output:

```text
Serial output:
DOT MATRIX DECK
PASS
Verdict: pass
```

Check the joypad fixture separately.

```text
zig build run-headless -Dsdl2=off -- fixtures/roms/joypad.gb --expect pass
```

It prints `PASS` under `Serial output` and ends with `Verdict: pass`.

Run the serial link demo.

```text
zig build run-link-demo -Dsdl2=off
```

Sample output:

```text
Serial link demo:
A received: B
B received: A
Verdict: pass
```

Render the square-channel audio fixture.

```text
zig build run-apu-demo -Dsdl2=off
```

Sample output:

```text
APU square-channel demo:
Wrote fixtures/audio/square-channel.wav
Samples: 11025
First samples: 30720, 30720, 30720, 30720
Verdict: pass
```

The fixture contains 0.25 seconds of mono, signed 16-bit PCM at 44.1 kHz.

Run the debugger demo.

```text
zig build run-debugger-demo -Dsdl2=off
```

Sample output:

```text
Debugger demo:
Breakpoint: $0150
After step: PC $0152 A $00
Serial: PASS
Verdict: pass
```

## Key bindings

The key map is configurable.
Create a file named `dmd.keys.conf` in the working directory.
The frontend loads it at start.
The repository ships a `dmd.keys.conf` that matches the built-in map.

Each line maps one logical key to one or more physical keys.
Each line overrides one logical key.
Omitted keys keep the built-in bindings.

```text
a = z
select = left shift, right shift
```

Physical keys use SDL scancode names.
Examples are `z`, `return`, `up`, and `left shift`.
Lines that start with `#` are comments.
Blank lines are ignored.

Pass `--keys <path>` to load another file.

```text
zig build run -- path/to/rom.gb --keys my-keys.conf
```

## Test

Run the whole suite.

```text
zig build test -Dsdl2=off
```

The suite covers the core, the assembler, and the bundled ROMs.
It also runs the blargg CPU suite when you add the ROMs.

```text
zig build test-blargg -Dsdl2=off
```

Add the blargg `cpu_instrs` ROMs under `fixtures/blargg` first.

Run every bundled ROM through the headless runner.

```text
zig build test-fixtures -Dsdl2=off
```

The current suite reports 185 deterministic tests and 12 bundled ROMs on Zig 0.16.
CI repeats the suite on Ubuntu and Windows.

The CI job also regenerates the WAV fixture and checks its committed bytes.

## Limitations

Hardware coverage is incomplete.
Only channel 2 has audio output.
The SDL2 frontend does not play audio yet.
The overlay does not set breakpoints from the keyboard yet.
Serial links complete at byte boundaries and do not model individual bit clocks.
The core starts at the post-boot state.
It does not emulate the boot ROM.
The MBC3 clock advances with the emulated cycle count.
It does not follow the host clock.
Save files store external RAM only.
The MBC3 real-time clock state does not persist.

## License

This project is licensed under the MIT License.
See the LICENSE file for details.
