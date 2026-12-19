module b_cla_tb ();

    logic [31:0] a;
    logic [31:0] b;
    logic [32:0] z;

    b_cla dut (
        .a(a),
        .b(b),
        .z(z)
    );

    initial begin
        $dumpfile("b_cla_tb.vcd");
        $dumpvars(0, dut);

        #1;
        for(int i=0; i < 20000; i++) begin
            a = $urandom();
            b = $urandom();
            #1;
            assert (z == a + b) else $error("Wrong with a = %d, b = %d. Was: %d, expected: %d", a, b, z, a+b);
            $display("%d", i);
        end

        $finish;
    end

endmodule // b_cla_tb
