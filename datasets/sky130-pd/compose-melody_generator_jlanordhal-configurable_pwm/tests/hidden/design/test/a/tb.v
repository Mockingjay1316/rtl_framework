`default_nettype none
`timescale 1ns / 1ps

/* Este testbench instancia el módulo principal y crea los cables 
   que cocotb controlará desde el archivo test.py.
*/
module tb ();

  // Generación de archivo de ondas para GTKWave
  initial begin
    $dumpfile("tb.fst");
    $dumpvars(0, tb);
    #1;
  end

  // Señales para conectar con el módulo
  reg clk;
  reg rst_n;
  reg ena;
  reg [7:0] ui_in;
  reg [7:0] uio_in;
  wire [7:0] uo_out;
  wire [7:0] uio_out;
  wire [7:0] uio_oe;

`ifdef GL_TEST
  // Señales de alimentación para pruebas de nivel de compuertas (Gate Level)
  wire VPWR = 1'b1;
  wire VGND = 1'b0;
`endif

  // --- Instancia del DUT (Tu Proyecto) ---
  cx_Melody_Gener_configurable user_project (
      .clk_b(1'b0), .rst_b_n(1'b0), .ena_b(1'b0), .b_ui_in(8'h00), .b_uio_in(8'h00), .b_uo_out(), .b_uio_out(), .b_uio_oe(),
      .f_wdata(8'h00), .f_push(1'b0), .f_full(), .f_pop(1'b0), .f_rdata(), .f_empty(),
`ifdef GL_TEST
      .VPWR(VPWR),
      .VGND(VGND),
`endif
      .a_ui_in  (ui_in),    // Entradas dedicadas
      .a_uo_out (uo_out),   // Salidas dedicadas
      .a_uio_in (uio_in),   // IOs bidireccionales: Entrada
      .a_uio_out(uio_out),  // IOs bidireccionales: Salida
      .a_uio_oe (uio_oe),   // IOs bidireccionales: Habilitación
      .ena_a    (ena),      // Habilitado por el sistema
      .clk_a    (clk),      // Reloj principal
      .rst_a_n  (rst_n)     // Reset (activo bajo)
  );

endmodule
