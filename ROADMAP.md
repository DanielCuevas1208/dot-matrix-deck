# Roadmap

This document tracks what the project delivers and what remains.

## Release 0.2

Release 0.2 makes the emulator a usable workbench. It adds input,
DMA, cartridge banking, an assembler, save data, and bundled test ROMs.
The listed 0.2 scope is complete.

### Done

- SM83 CPU with the full 256-opcode set and the CB prefix group.
- Memory bus with WRAM, HRAM, and hardware I/O registers.
- Timer with DIV, TIMA, TMA, and TAC.
- PPU with background maps, tile data, and sprite rendering.
- Cartridge support for ROM-only, MBC1, MBC2, MBC3, and MBC5 images.
- OAM DMA with cycle-accurate CPU blocking.
- Headless ROM runner with cycle caps, traces, and verdicts.
- Joypad device with active-low column selection and visible falling-edge interrupts.
- MBC3 real-time clock with halt, latch, and BCD seconds.
- Battery-backed RAM saves for the headless runner and the windowed frontend.
- SDL2 windowed frontend with a DMG-style shell and pause controls.
- Configurable key bindings for the windowed frontend via a `dmd.keys.conf` file.
- SM83 assembler with labels, data directives, and expressions.
- Bundled demo, DMA, joypad, banking, MBC2, MBC3, MBC5, and SRAM ROMs that report PASS.
- Deterministic unit tests for every core module.
- Continuous integration on Ubuntu and Windows.

### Release evidence

- `zig build test -Dsdl2=off` checks 158 deterministic tests.
- `zig build run-demo -Dsdl2=off` checks the bundled demo verdict.
- `zig build run-headless -Dsdl2=off -- fixtures/roms/joypad.gb --expect pass` checks FF00 behavior.
- `zig build run-headless -Dsdl2=off -- fixtures/roms/timer.gb --expect pass` checks timer overflow behavior.

### Continued by Release 0.3

The timing work continues in the release below.

## Release 0.3: timing slice

The timing slice is complete.
It makes timer edges, delayed reloads, scanline modes, and STAT requests observable.

### Done

- Timer increments from divider falling edges at all four TAC frequencies.
- DIV and TAC writes apply their falling-edge effects.
- TIMA overflow exposes zero during the four-cycle reload delay.
- Writing TIMA cancels a pending overflow reload.
- PPU mode timing covers the 456 T-cycles in each scanline.
- STAT requests use rising edges for mode and LYC coincidence sources.
- Bundled timer ROM checks the overflow interrupt flag.
- The suite reports 158 deterministic tests.

## Release 0.4: connectivity slice

The connectivity slice is complete.
It adds a deterministic byte-level link between two emulator instances.

### Done

- Public `Emulator.connectSerial` and `disconnectSerial` APIs.
- Internal-clock and armed external-clock byte exchanges.
- Paired ROM fixtures that verify both received marker bytes.
- A headless link demo with a readable pass verdict.
- CI coverage for every bundled ROM and the link demo.

### Release evidence

- `zig build test-fixtures -Dsdl2=off` checks 11 bundled ROM verdicts.
- `zig build run-link-demo -Dsdl2=off` checks both received marker bytes.

## Release 0.5: audio slice

Status: complete.

### Milestone: `apu-square-channel`

User-visible outcome: the headless workbench renders one deterministic Game Boy audio channel.

Bounded deliverable: implement channel 2 registers, duty timing, length control, volume envelope, and WAV rendering.

Acceptance criteria:

- Implement one square-wave channel with documented register and envelope behavior.
- Render a headless WAV fixture before adding live playback.
- Test register transitions and sample values with deterministic checks.

### Done

- Added `src/apu.zig` with channel 2 register masks and NR52 power state.
- Advanced the APU through CPU and DMA cycles on the memory bus.
- Added integer-clock 44.1 kHz signed PCM rendering.
- Added the 0.25-second `fixtures/audio/square-channel.wav` fixture.
- Added a headless audio demo with a readable pass verdict.

### Release evidence

- `zig build test -Dsdl2=off` checks 170 deterministic tests.
- `zig build run-apu-demo -Dsdl2=off` regenerates the WAV fixture.
- CI compares the regenerated WAV bytes with the committed fixture.

## Release 0.6: debugger slice

Status: complete.

### Milestone: `debugger-breakpoints`

User-visible outcome: inspect CPU execution from a reproducible headless debugger session.

Bounded deliverable: add address breakpoints, stepping, register inspection, and an optional SDL2 overlay.

Acceptance criteria:

- Pause at an address breakpoint in a bundled ROM.
- Resume execution and report CPU registers.
- Expose the same state in the optional overlay.

### Done

- Added `src/debugger.zig` with breakpoints, stepping, register inspection, and disassembly.
- Added deterministic unit tests for breakpoint pause, resume, and memory reads.
- Added `src/debugger_demo.zig` for the bundled demo ROM at `$0150`.
- Wired the SDL2 overlay with register text, instruction text, and step keys.

### Release evidence

- `zig build test -Dsdl2=off` checks 178 deterministic tests.
- `zig build run-debugger-demo -Dsdl2=off` pauses at `$0150` and resumes to PASS.

## Release 0.7: window slice

Status: complete.

### Milestone: `ppu-window-edge-cases`

User-visible outcome: render the Game Boy window layer with the correct internal line counter.

Bounded deliverable: model window pixels, line progression, and a bundled ROM fixture.

Acceptance criteria:

- Increment the window line only when the window draws a visible line.
- Reset the line counter at frame start and when the LCD turns on.
- Verify the result with a bundled headless ROM and pixel checks.

### Done

- Render the window above the background using WX, WY, and the LCDC window map bit.
- Advance `window_line` only when `LY >= WY` and the window is enabled.
- Reset `window_line` at frame start and when the LCD powers on.
- Added `fixtures/asm/window.asm` with a `WY=72` stripe layout.
- Added PPU unit tests and a fixture integration test for window pixels.

### Release evidence

- `zig build test -Dsdl2=off` checks 185 deterministic tests.
- `zig build test-fixtures -Dsdl2=off` runs twelve bundled ROMs.
- `zig build run-headless -Dsdl2=off -- fixtures/roms/window.gb --expect pass` checks serial PASS.

## Release 0.8: live audio slice

Status: complete.

### Milestone: `apu-live-playback`

User-visible outcome: hear channel 2 audio in the SDL2 window.

Bounded deliverable: stream rendered samples through SDL2 audio while the emulator runs.

Acceptance criteria:

- Play the square wave when NR52 enables channel 2.
- Keep headless WAV tests passing.
- Document the latency trade-off in the README.

### Done

- Added `src/audio_stream.zig` with a mono ring buffer for SDL2 playback.
- Emitted PCM samples from `Apu.tick` at the same 44.1 kHz rate as the WAV fixture.
- Opened an SDL2 audio device from the windowed frontend with a `--no-audio` switch.
- Added deterministic tests for the stream and live APU sampling.

### Release evidence

- `zig build test -Dsdl2=off` checks 191 deterministic tests.
- `zig build run-apu-demo -Dsdl2=off` keeps the committed WAV fixture stable.
- `zig build run -- <rom.gb>` plays channel 2 when the ROM enables the APU.

## Future milestones

### Milestone: `debugger-overlay-breakpoints`

Status: planned.

User-visible outcome: set and clear address breakpoints from the SDL2 overlay.

Bounded deliverable: wire keyboard input to the debugger module while the overlay is visible.

Acceptance criteria:

- Add a breakpoint at the current PC from the overlay.
- Remove the newest breakpoint with a second key.
- Keep headless debugger tests passing.

Verification: `zig build test -Dsdl2=off` and `zig build run-debugger-demo -Dsdl2=off`.

### Milestone: `apu-channel-1-registers`

Status: planned.

User-visible outcome: hear pulse channel 1 with sweep from ROMs that use NR10 through NR14.

Bounded deliverable: model channel 1 sweep and length, and mix it into the live stream and WAV demo.

Acceptance criteria:

- Document NR10 sweep behavior with deterministic register tests.
- Add a headless WAV fixture or extend the demo for channel 1 output.
- Keep channel 2 WAV bytes and existing APU tests passing.

Verification: `zig build test -Dsdl2=off` and `zig build run-apu-demo -Dsdl2=off`.

## Known limits

- The core starts at the post-boot state. Boot ROM emulation is out of scope.
- Live audio uses a fixed SDL2 buffer. Fast forward can drain or overrun the ring buffer.
- The SDL2 overlay shows registers but does not set breakpoints from the keyboard yet.
- Only channel 2 has audio output.
- Save files store external RAM only. The MBC3 real-time clock state is not persisted.
- Serial links complete at byte boundaries. Bit-level clock timing is not modeled.
