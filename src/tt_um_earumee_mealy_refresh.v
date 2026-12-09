/*
 * Tiny Tapeout top module: temperature-aware DRAM refresh controller
 * SPDX-License-Identifier: Apache-2.0
 */
`default_nettype none

module tt_um_earumee_mealy_refresh (
    input  wire [7:0] ui_in,    // Dedicated inputs
    output wire [7:0] uo_out,   // Dedicated outputs
    input  wire [7:0] uio_in,   // IOs: Input path
    output wire [7:0] uio_out,  // IOs: Output path
    output wire [7:0] uio_oe,   // IOs: Enable path (active high: 0=input, 1=output)
    input  wire       ena,      // always 1 when the design is powered, so you can ignore it
    input  wire       clk,      // clock
    input  wire       rst_n     // reset_n - low to reset
);
    wire       pre_cmd, ref_cmd, hot_sync;
    wire [1:0] state;

    refresh_ctrl ctrl (
        .clk(clk),
        .rst(~rst_n),
        .hot_raw(ui_in[0]),
        .busy(ui_in[1]),
        .pre_cmd(pre_cmd),
        .ref_cmd(ref_cmd),
        .state_out(state),
        .hot_sync(hot_sync)
    );

    assign uo_out  = {3'b000, hot_sync, state, ref_cmd, pre_cmd};
    assign uio_out = 8'b0;
    assign uio_oe  = 8'b0;

    // List all unused inputs to prevent warnings
    wire _unused = &{ena, ui_in[7:2], uio_in, 1'b0};
endmodule

