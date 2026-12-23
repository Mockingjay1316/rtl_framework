  /*
  * Copyright (c) 2026 kavsdev
  * SPDX-License-Identifier: Apache-2.0
  */

  `default_nettype none

  module a_tt_um_katomata(
    input  wire [7:0] ui_in,    // Dedicated inputs
    output wire [7:0] uo_out,   // Dedicated outputs
    input  wire [7:0] uio_in,   // IOs: Input path
    output wire [7:0] uio_out,  // IOs: Output path
    output wire [7:0] uio_oe,   // IOs: Enable path (active high: 0=input, 1=output)
    input  wire       ena,      // always 1 when the design is powered, so you can ignore it
    input  wire       clk,      // clock
    input  wire       rst_n     // reset_n - low to reset
  );
  
  // localparam AL_COLOR1 = 6'b110100 ;
  // localparam AL_COLOR2 = 6'b110000 ;
  // localparam BG_COLOR = 6'b000000 ;
  // localparam BG_COLOR = ~AL_COLOR1 ;
  localparam HRES = 640;
  // localparam VRES = 480;
  localparam CELL_WIDTH = 20 ;
  localparam CELL_HEIGHT = 20 ;
  localparam CANVAS_COLS = HRES/CELL_WIDTH; //32
  // localparam CANVAS_ROWS = VRES/CELL_HEIGHT; //24
  localparam BUFFER_INIT = 32'h00010000; //24 
  localparam SPEED = 5'd2;
  localparam MAXFRAME = 10'd100;
  localparam INDICATOR_WIDTH = 4*CELL_WIDTH;
  
    // VGA signals
    wire hsync;
    wire vsync;
    reg [1:0] R;
    reg [1:0] G;
    reg [1:0] B;
    wire video_active;
    wire [9:0] pix_x;
    wire [9:0] pix_y;
    wire vmaxxed;
  
  
    // TinyVGA PMOD
    assign uo_out = {hsync, B[0], G[0], R[0], vsync, B[1], G[1], R[1]};
  
    // Unused outputs assigned to 0.
    assign uio_out = 0;
    assign uio_oe  = 0;
  
    // Suppress unused signals warning
    wire _unused_ok = &{ena, ui_in, uio_in};
  
    reg [4:0] counterv;
    // reg [5:0] counterh_inner;
    // reg [5:0] counterh_outer;
    reg [CANVAS_COLS-1:0] buffer;
    reg [CANVAS_COLS-1:0] buffer2;
    wire [CANVAS_COLS-1:0] next_buffer;

    wire nededge_video_active;
    // wire posedge_vsync;  


    wire [4:0] w_counterh_outer;
    wire [9:0] frame_count;
    wire framecounter_hit;
    wire [4:0] hcountinner_count;
    wire hcountouter_hit;
    wire w_counterh_inner_hit;
    wire w_posedge_vmaxxed;
    reg [7:0] rule_reg;
    reg reverse_reg;

    // wire w_offset_hit;

    a_neg_edge_detect video_active_edge (.clk(clk), .rst_n(rst_n), .signal(video_active), .detected_edge(nededge_video_active));
    a_pos_edge_detect vmaxxed_edge (.clk(clk), .rst_n(rst_n), .signal(vmaxxed), .detected_edge(w_posedge_vmaxxed));
    // a_pos_edge_detect vsync_edge (.clk(clk), .rst_n(rst_n), .signal(vsync), .detected_edge(posedge_vsync));




    a_counter_gen hcountinner (.clk(clk),.rst_n(rst_n),.maxval(5'd19),.enable(video_active),.count(hcountinner_count),.hit(w_counterh_inner_hit));
    a_counter_gen hcountouter (.clk(clk),.rst_n(rst_n),.maxval(5'd31),.enable(w_counterh_inner_hit),.count(w_counterh_outer),.hit(hcountouter_hit));
    // a_counter_gen #(.MAXVAL(CELL_WIDTH))  offsetcounter (.clk(clk),.rst_n(rst_n),.enable(posedge_vsync),.count(offset_count),.hit(w_offset_hit));
    a_counter_gen #(.WIDTH(10))  framecounter (.clk(clk),.rst_n(rst_n),.maxval(MAXFRAME-1'd1),.enable(w_posedge_vmaxxed),.count(frame_count),.hit(framecounter_hit));



    always @ (posedge clk) begin
      if(~rst_n) begin 
        counterv <= 5'd0;
        buffer   <= BUFFER_INIT;
        buffer2  <= 32'd0;
        rule_reg <= 8'd30;
        reverse_reg <= 0;
      end
      else begin
        if(nededge_video_active) begin
          if((pix_y=={5'b0,SPEED})) buffer2 <= buffer;
          if(counterv ==CELL_HEIGHT-1) begin
            counterv <= 0;
            buffer <= next_buffer;

          end 
          else begin
            counterv <= counterv +1; 
          end

        end
        else if ((pix_y==10'd480)&&(pix_x==0) ) begin
          if(frame_count==MAXFRAME-1) begin
            rule_reg <= rule_reg + 1;
            buffer <= BUFFER_INIT;
          end
          else if (frame_count == MAXFRAME/2-1) begin
            buffer <= ~buffer;
            reverse_reg <= ~reverse_reg;
          end
          else begin
            buffer <= buffer2;
          end
          // buffer <= frame_count==10'd99 ? ~buffer2: buffer2; 
          // rule_reg <= frame_count == 10'd199 ? rule_reg+1 : rule_reg;
          counterv <= counterv + SPEED == 5'd20  ? 0 : counterv + SPEED; 
        end
      end
    end
  
    a_hvsync_generator hvsync_gen(
      .clk(clk),
      .reset(~rst_n),
      .hsync(hsync),
      .vsync(vsync),
      .display_on(video_active),
      .hpos(pix_x),
      .vpos(pix_y),
      .vmaxxed(vmaxxed)
    );
  
    a_automata_engine ae(
      .current_buffer(buffer),
      .rule(rule_reg) ,
      .next_buffer(next_buffer)
    );
  
  // initial begin
  //   // buffer = 32'haaaaaaaa;
  //   //  buffer = 32'h00010000;
  //   // counterv = 0;
  //   // counterh = 0;
  // end

  wire [5:0] fg_color1 = reverse_reg?  rule_reg[5:0]:rule_reg[7:2];
  // wire [5:0] bg_color1 = ~rule_reg[5:0];
  // wire [5:0] bg_color1 = {~rule_reg[7]^~rule_reg[6],~rule_reg[5:2], ~rule_reg[1]^~rule_reg[0]};
  wire [5:0] bg_color1 = reverse_reg?  ~rule_reg[5:0]:~rule_reg[7:2];

  wire xborder = pix_x == INDICATOR_WIDTH-1 || pix_x == INDICATOR_WIDTH*2-1 || pix_x == INDICATOR_WIDTH*3-1 
                || pix_x == INDICATOR_WIDTH*4-1 ||pix_x == INDICATOR_WIDTH*5-1 || pix_x == INDICATOR_WIDTH*6-1
                || pix_x == INDICATOR_WIDTH*7-1;

  always @ (*) begin
    if(video_active) begin
      if(pix_y>10'd460) begin

        R = !(xborder) ? rule_reg[3'd7 -w_counterh_outer[4:2]] ? 2'b11 : 2'b00 : 2'b11;
        G = !(xborder) ? rule_reg[3'd7 -w_counterh_outer[4:2]] ? 2'b11 : 2'b00 : 2'b01;
        B = !(xborder) ? rule_reg[3'd7 -w_counterh_outer[4:2]] ? 2'b11 : 2'b00 : 2'b00;
      end
      else if(buffer[w_counterh_outer]) begin
        // R = fg_color1[5:4];
        // G = fg_color1[3:2];
        // B = fg_color1[1:0];    

        R = fg_color1[5:4];
        G = fg_color1[3:2];
        B = fg_color1[1:0];      
      end
      else begin
        R = {bg_color1[5], pix_y[6]};
        G = {pix_y[6],bg_color1[3]};
        B = {bg_color1[1],pix_y[6]}; 
      end
    end
    else begin
    R = 2'b00;
    G = 2'b00;
    B = 2'b00;
    end
  end
    
  
    // assign R = video_active ? (buffer[w_counterh_outer] ? fg_color1[5:4] : bg_color1[5:4]):2'b00 ;
    // assign G = video_active ? (buffer[w_counterh_outer] ? fg_color1[3:2] : bg_color1[3:2]):2'b00 ;
    // assign B = video_active ? (buffer[w_counterh_outer] ? fg_color1[1:0] : bg_color1[1:0]):2'b00 ;

  
    // Suppress unused signals warning
    wire _unused_ok_ = &{w_posedge_vmaxxed,bg_color1[0],bg_color1[4],bg_color1[2],
    framecounter_hit,hcountinner_count,hcountouter_hit};
  
  endmodule
  
  
  module a_automata_engine #(
    parameter CANVAS_COLS =32
  ) (
    input [CANVAS_COLS-1:0]current_buffer,
    input [7:0] rule,
    output reg [CANVAS_COLS-1:0]next_buffer
  );
  
  integer i;
  wire [CANVAS_COLS+2-1:0]padder_buffer = {1'b0,current_buffer,1'b0};
  
  always @(*) begin
  
    for(i=1;i<CANVAS_COLS+1;i++) begin
      case({padder_buffer[i-1],padder_buffer[i],padder_buffer[i+1]})
        3'b111: next_buffer[i-1] = rule[7];
        3'b110: next_buffer[i-1] = rule[6];
        3'b101: next_buffer[i-1] = rule[5];
        3'b100: next_buffer[i-1] = rule[4];
        3'b011: next_buffer[i-1] = rule[3];
        3'b010: next_buffer[i-1] = rule[2];
        3'b001: next_buffer[i-1] = rule[1];
        3'b000: next_buffer[i-1] = rule[0];
      endcase
    end
  
  end
  
  endmodule

  module a_counter_gen #(
    parameter WIDTH = 5,
    parameter [WIDTH-1:0] RESETVAL = 0
  )(
    input clk,
    input rst_n,
    input [WIDTH-1:0] maxval,
    input enable,
    output reg [WIDTH-1:0] count,
    output hit
  );


  always @(posedge clk) begin
    if(~rst_n) count <=RESETVAL;
    else begin
      if(enable) begin
        if(count ==maxval)begin
          count <= RESETVAL;
        end
        else
          count<= count + 1;

      end
    end
  end

  assign hit = count == maxval ? 1:0;

  endmodule

  module a_pos_edge_detect (
    input clk,
    input rst_n,
    input signal,
    output  detected_edge
  );

  reg past_signal;

  always @ (posedge clk) begin
    if(~rst_n) begin
      past_signal <=0;
    end
    else 
      past_signal <= signal;
  end

  assign detected_edge = ~past_signal & signal;

  endmodule

module a_neg_edge_detect (
    input clk,
    input rst_n,
    input signal,
    output  detected_edge
  );

  reg past_signal;

  always @ (posedge clk) begin
    if(~rst_n) begin
      past_signal <=0;
    end
    else 
      past_signal <= signal;
  end

  assign detected_edge = past_signal & ~signal;

  endmodule