// Asynchronous FIFO with gray-coded pointers and two-flop synchronizers (Cummings-style).
// Written for the composition generator; SPDX-License-Identifier: Apache-2.0
`default_nettype none
module cx_async_fifo #(
    parameter DW = 8,
    parameter AW = 2           // depth = 2**AW
) (
    input  wire          wclk,
    input  wire          wrst_n,
    input  wire          winc,
    input  wire [DW-1:0] wdata,
    output reg           wfull,
    input  wire          rclk,
    input  wire          rrst_n,
    input  wire          rinc,
    output wire [DW-1:0] rdata,
    output reg           rempty
);
  reg [DW-1:0] mem [0:(1<<AW)-1];
  reg [AW:0] wbin, wgray, rbin, rgray;
  reg [AW:0] rq1_wgray, rq2_wgray;  // write pointer synchronized into the read domain
  reg [AW:0] wq1_rgray, wq2_rgray;  // read pointer synchronized into the write domain

  wire [AW:0] wbin_next  = wbin + {{AW{1'b0}}, (winc & ~wfull)};
  wire [AW:0] wgray_next = (wbin_next >> 1) ^ wbin_next;
  wire [AW:0] rbin_next  = rbin + {{AW{1'b0}}, (rinc & ~rempty)};
  wire [AW:0] rgray_next = (rbin_next >> 1) ^ rbin_next;

  always @(posedge wclk) if (winc & ~wfull) mem[wbin[AW-1:0]] <= wdata;
  assign rdata = mem[rbin[AW-1:0]];

  always @(posedge wclk or negedge wrst_n)
    if (!wrst_n) begin wbin <= 0; wgray <= 0; wq1_rgray <= 0; wq2_rgray <= 0; wfull <= 1'b0; end
    else begin
      wbin <= wbin_next; wgray <= wgray_next;
      wq1_rgray <= rgray; wq2_rgray <= wq1_rgray;
      wfull <= (wgray_next == {~wq2_rgray[AW:AW-1], wq2_rgray[AW-2:0]});
    end

  always @(posedge rclk or negedge rrst_n)
    if (!rrst_n) begin rbin <= 0; rgray <= 0; rq1_wgray <= 0; rq2_wgray <= 0; rempty <= 1'b1; end
    else begin
      rbin <= rbin_next; rgray <= rgray_next;
      rq1_wgray <= wgray; rq2_wgray <= rq1_wgray;
      rempty <= (rgray_next == rq2_wgray);
    end
endmodule
