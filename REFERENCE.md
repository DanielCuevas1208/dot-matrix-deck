# Dot Matrix Deck reference

[Back to the README](README.md)

- [Why it exists](#why-it-exists)
- [Architecture](#architecture)
- [Timing model](#timing-model)
- [Audio slice](#audio-slice)
- [Verified hardware](#verified-hardware)
- [Debugger slice](#debugger-slice)
- [Window slice](#window-slice)
- [Run a ROM](#run-a-rom)
- [Save files](#save-files)
- [Generate fixtures](#generate-fixtures)
- [Project layout](#project-layout)

## Why it exists

This project is a workbench for learning the Game Boy hardware.
Every part of the machine is small and inspectable.
You can step through the CPU, read the trace, and watch frames render.

The bundled demo ROM shows the core working end to end.
It draws a title, scrolls the background, and bounces a dot.
It prints PASS over the serial port.
A build step verifies that output in one command.

## Architecture

The core splits into small modules with one job each.

- `src/cpu.zig` executes the SM83 instruction set.
- `src/bus.zig` routes memory between the devices.
- `src/timer.zig` models divider edges, delayed reloads, and interrupts.
- `src/apu.zig` models channel 2, a square wave, length, and volume envelope.
- `src/ppu.zig` renders graphics, the window layer, scanline modes, and STAT edges.
- `src/cartridge.zig` loads ROM-only, MBC1, MBC2, MBC3, and MBC5 images.
  It banks memory and drives the MBC3 real-time clock.
  Battery-backed carts keep RAM in a `.sav` file.
- `src/dma.zig` copies pages into OAM with the correct timing.
- `src/serial.zig` turns link-port bytes into test verdicts.
- `src/joypad.zig` reports button state through the FF00 register.
- `src/debugger.zig` adds breakpoints, stepping, and register inspection.
- `src/emulator.zig` ties the core together and connects two serial ports.
- `src/headless.zig` runs a ROM without a window.
- `src/main.zig` and `src/frontend.zig` form the SDL2 frontend.
- `tools/gbasm.zig` assembles SM83 test ROMs.
- `tools/apu_demo.zig` renders a deterministic PCM WAV fixture.
- `src/debugger_demo.zig` verifies breakpoints on the bundled demo ROM.

The frontend logic stays free of SDL2.
Unit tests cover that logic in headless builds.

The joypad uses the real register semantics.
The select bits are active-low.
A cleared bit selects a column.
The register returns the stored select bits when read.
The bus raises the joypad interrupt on a visible falling edge.
The joypad ROM checks register reads and active-low column selection.
The timer ROM checks delayed overflow reload and the timer interrupt flag.
The joypad tests cover both columns, combined reads, stored select bits, and held-key selection.
CI runs the joypad and timer ROMs as separate headless checks.
The link demo connects two emulator instances through the same serial API.
The audio demo uses the same bus register path as the emulator core.

## Timing model

The CPU advances devices in T-cycles.
The timer counts falling edges from the divider signal.
An overflow reloads TIMA after four T-cycles.
The PPU runs modes 2, 3, 0, and 1 across 456 T-cycles.
The window layer uses an internal line counter when `LY >= WY`.
STAT requests use rising edges from enabled mode and coincidence sources.
The APU advances with CPU and DMA cycles.
The channel frame sequencer clocks length at 256 Hz and envelopes at 64 Hz.

## Audio slice

Channel 2 uses the Game Boy square-wave registers.
The core exposes these registers through the memory bus.

| Register | Behavior |
| --- | --- |
| `FF16` NR21 | Bits 7–6 select duty; bits 5–0 load a 64-step length counter |
| `FF17` NR22 | Bits 7–4 set volume; bit 3 sets direction; bits 2–0 set envelope period |
| `FF18` NR23 | Stores the low frequency byte |
| `FF19` NR24 | Stores frequency bits, length enable, and trigger |
| `FF26` NR52 | Controls master power and reports channel 2 status |

The DAC disables when NR22 bits 7–3 are zero.
The envelope clocks at 64 Hz and changes volume at its selected period.
Period zero holds the current volume.
The frequency timer uses `(2048 - frequency) * 4` CPU cycles.
The renderer converts CPU cycles to 44.1 kHz with integer arithmetic.
The WAV output uses centered signed 16-bit mono samples.

## Verified hardware

The release includes evidence for each new hardware path.

| Surface | Evidence |
| --- | --- |
| `FF00` joypad | Active-low selection, stored bits, pressed keys, and interrupt edges |
| `FF46` DMA | 160-byte OAM transfer and CPU blocking |
| Cartridge banks | MBC1, MBC2, MBC3, and MBC5 fixture ROMs |
| Battery RAM | Deterministic save-file round-trip |
| Timer | Divider edges, delayed reload, and IF bit 2 |
| PPU timing | Scanline modes and STAT edge requests |
| PPU window | WX/WY placement, internal line counter, and stripe pixels |
| Serial link | Two ROMs exchange bytes through connected emulator instances |
| APU channel 2 | Register transitions, duty samples, envelope steps, and WAV output |
| Debugger | Breakpoint pause, single-step, register report, and SDL2 overlay |

## Debugger slice

The debugger module sits beside the emulator core.
It does not change CPU semantics.
It reads the same registers the core already exposes.

Headless workflows use `Debugger.continueExecution` and `Debugger.step`.
The demo build sets a breakpoint at `$0150` in `fixtures/roms/demo.gb`.
That address is the demo init routine.
The demo steps once, checks `LD A,$00`, and runs until the serial port prints PASS.

The SDL2 frontend draws an optional overlay.
Press **D** to show registers and the current instruction.
Press **S** to execute one instruction while the overlay is visible.
Press **P** to pause or resume.

## Window slice

The window layer uses FF4A `WY`, FF4B `WX`, and LCDC bit 5.
The core draws the window above the background on each visible scanline.
The internal line counter advances only when `LY >= WY`.
It resets when the LCD turns on and at the start of each frame.

Run the window fixture.

```text
zig build run-headless -Dsdl2=off -- fixtures/roms/window.gb --expect pass
```

Sample output:

```text
Serial output:
PASS
Verdict: pass
```

The ROM sets `WY=72` and maps two window tile rows.
Unit tests check dark and light pixels on lines 76 and 84.

## Run a ROM

Run a ROM without a window.

```text
zig build run-headless -- path/to/rom.gb
```

Useful options are `--max-cycles N`, `--trace`, `--expect pass|fail|any`, `--load-save <path>`, and `--save <path>`.
The runner prints serial output and returns the verdict code.

Run a ROM in the SDL2 frontend.

```text
zig build run -- path/to/rom.gb
```

The built-in key map uses Z for A, X for B, Enter for Start, and Shift for Select.
Arrows move the d-pad.
P pauses, R resets, F fast-forwards, and ESC quits.
See "Key bindings" below to change the map.

## Save files

Battery-backed cartridges keep their external RAM in a `.sav` file.
The windowed frontend loads the file next to the ROM at start.
It writes the file back when you quit.
The headless runner keeps the files explicit.

```text
zig build run-headless -Dsdl2=off -- fixtures/roms/sram.gb --save /tmp/sram.sav
zig build run-headless -Dsdl2=off -- fixtures/roms/sram.gb --load-save /tmp/sram.sav
```

Sample output from the second run:

```text
Loaded save data.
Serial output:
PASS
Verdict: pass
```

The save file stores the external RAM bytes only.
It matches the RAM size from the cartridge header.
The MBC3 real-time clock state is not persisted.

## Generate fixtures

Regenerate the bundled ROMs from their assembly sources.

```text
zig build fixtures -Dsdl2=off
```

Each `.asm` file in `fixtures/asm` becomes a `.gb` image in `fixtures/roms`.
The round-trip tests keep those images in sync.
The suite ships twelve ROMs:

- `demo` renders the title and prints PASS.
- `dma` copies a page into OAM and checks the result.
- `joypad` checks FF00 select bits and active-low column reads.
- `link-a` and `link-b` exchange marker bytes through a connected cable.
- `banking` switches MBC1 banks and checks each marker.
- `mbc2` switches MBC2 banks and checks the internal RAM.
- `mbc3` switches MBC3 banks, RAM banks, and the real-time clock.
- `mbc5` switches MBC5 banks and RAM banks.
- `sram` enables battery-backed RAM and verifies the save file round-trip.
- `timer` waits for a TIMA overflow and checks the timer interrupt flag.
- `window` renders the window layer with `WY=72` and checks serial PASS.

Generate the audio fixture with the headless demo.

```text
zig build run-apu-demo -Dsdl2=off
```

The command rewrites `fixtures/audio/square-channel.wav` with stable bytes.

## Project layout

- `src/` holds the emulator core and frontend.
- `tools/` holds the assembler and audio demo.
- `fixtures/` holds ROM sources, ROM images, and the WAV fixture.
- `.github/workflows/` holds the CI pipeline.
