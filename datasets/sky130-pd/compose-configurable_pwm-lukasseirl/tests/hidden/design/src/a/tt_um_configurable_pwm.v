`timescale 1ns / 1ps

module a_tt_um_configurable_pwm (
    input  wire [7:0] ui_in,
    output wire [7:0] uo_out,

    input  wire [7:0] uio_in,
    output wire [7:0] uio_out,
    output wire [7:0] uio_oe,

    input  wire ena,
    input  wire clk,
    input  wire rst_n
);

    // Configuration registers
    reg enable;
    reg [1:0] mode;

    reg [7:0] divider;

    reg [7:0] duty_a;
    reg [7:0] duty_b;
    reg [7:0] duty_c;

    reg [7:0] phase_a;
    reg [7:0] phase_b;
    reg [7:0] phase_c;

    reg [7:0] dead_time;

    // Configuration interface
    wire [3:0] address;
    wire write_enable;

    assign address      = uio_in[3:0];
    assign write_enable = uio_in[4];

    // PWM output signals
    wire pwm_a;
    wire pwm_a_n;

    wire pwm_b;
    wire pwm_b_n;

    wire pwm_c;
    wire pwm_c_n;

    // Delayed enable allows mode registration
    reg enable_delayed;

    wire core_enable;

    assign core_enable =
        ena && enable && enable_delayed;

    always @(posedge clk or negedge rst_n)
    begin
        if (!rst_n)
            enable_delayed <= 1'b0;

        else if (!ena)
            enable_delayed <= 1'b0;

        else
            enable_delayed <= enable;
    end

    // Configuration register bank
    always @(posedge clk or negedge rst_n)
    begin
        if (!rst_n)
        begin
            enable    <= 1'b0;
            mode      <= 2'b00;

            divider   <= 8'd0;

            duty_a    <= 8'd128;
            duty_b    <= 8'd128;
            duty_c    <= 8'd128;

            phase_a   <= 8'd0;
            phase_b   <= 8'd85;
            phase_c   <= 8'd171;

            dead_time <= 8'd20;
        end

        else if (!ena)
        begin
            enable <= 1'b0;
        end

        else if (write_enable)
        begin

            // Control register
            if (address == 4'h0)
            begin
                enable <= ui_in[0];

                // Mode can change only when disabled
                if (!enable)
                    mode <= ui_in[2:1];
            end

            // Configuration updates allowed
            // only while PWM is disabled
            else if (!enable)
            begin
                case (address)

                    4'h1:
                        divider <= ui_in;

                    4'h2:
                        duty_a <= ui_in;

                    4'h3:
                        duty_b <= ui_in;

                    4'h4:
                        duty_c <= ui_in;

                    4'h5:
                        phase_a <= ui_in;

                    4'h6:
                        phase_b <= ui_in;

                    4'h7:
                        phase_c <= ui_in;

                    4'h8:
                        dead_time <= ui_in;

                    default:
                    begin
                        // Reserved address
                    end

                endcase
            end
        end
    end

    // Reuse Stage 7 multi-mode PWM core
    a_pwm_multimode PWM_CORE (
        .clk(clk),
        .rst_n(rst_n),
        .enable(core_enable),

        .mode(mode),

        .divider(divider),

        .duty_a(duty_a),
        .duty_b(duty_b),
        .duty_c(duty_c),

        .phase_a(phase_a),
        .phase_b(phase_b),
        .phase_c(phase_c),

        .dead_time(dead_time),

        .pwm_a(pwm_a),
        .pwm_a_n(pwm_a_n),

        .pwm_b(pwm_b),
        .pwm_b_n(pwm_b_n),

        .pwm_c(pwm_c),
        .pwm_c_n(pwm_c_n)
    );

    // Dedicated output pin mapping
    assign uo_out[0] = pwm_a;
    assign uo_out[1] = pwm_a_n;

    assign uo_out[2] = pwm_b;
    assign uo_out[3] = pwm_b_n;

    assign uo_out[4] = pwm_c;
    assign uo_out[5] = pwm_c_n;

    // Enable status
    assign uo_out[6] = rst_n && core_enable;

    // Reserved output
    assign uo_out[7] = 1'b0;

    // All bidirectional pins used as inputs
    assign uio_out = 8'b00000000;
    assign uio_oe  = 8'b00000000;

endmodule