<!---

This file is used to generate your project datasheet. Please fill in the information below and delete any unused
sections.

You can also include images in this folder and reference them in the markdown. Each image must be less than
512 kb in size, and the combined size of all images must be less than 1 MB.
-->
## How it works

This project is a temperature-aware DRAM refresh controller built as a Mealy finite state machine with three states:

- **IDLE** (state 0): a refresh timer counts down.
- **PRE** (state 1): all memory banks are precharged; `ref_cmd` is issued.
- **WAIT** (state 2): the controller waits tRFC (4 cycles) for the refresh to finish.

When the machine is in IDLE, the timer has expired and `busy` is low, it asserts `pre_cmd` in the same clock cycle (a Mealy output) and reloads the timer. The reload value depends on the temperature input: 78 cycles normally (7.8 us at 10 MHz) or 39 cycles when `hot` is high (3.9 us, double refresh rate). If `busy` is high when the timer expires, the refresh is delayed until the memory is free, never skipped.

The `hot` input passes through a two-flip-flop synchronizer before the FSM uses it, so an asynchronous temperature sensor signal cannot cause glitches or metastability on the command outputs.

<img width="975" height="495" alt="image" src="https://github.com/user-attachments/assets/93cf8521-215c-48d8-af21-6600eb877018" />

## How to test

1. Apply a 10 MHz clock and pulse `rst_n` low.
2. With `ui[0]` (hot) and `ui[1]` (busy) low, `uo[0]` (pre_cmd) pulses once every 78 cycles, followed one cycle later by `uo[1]` (ref_cmd).
3. Set `ui[0]` high: after the current interval, the pulses come every 39 cycles.
4. Hold `ui[1]` high across a timer expiry: the pulse waits until `ui[1]` goes low.
5. `uo[3:2]` shows the current state and `uo[4]` the synchronized hot flag.

## External hardware

None required. A switch or button on `ui[0]` and `ui[1]` and a logic analyzer or LEDs on `uo[0]`-`uo[4]` are enough to observe it. In a real system `ui[0]` would come from a temperature comparator.

