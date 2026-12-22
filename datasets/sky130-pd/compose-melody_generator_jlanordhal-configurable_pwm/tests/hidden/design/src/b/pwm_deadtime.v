`timescale 1ns / 1ps

// ==========================================
// Individual Dead-Time Control Unit
// ==========================================

module b_deadtime_unit (
    input wire clk,
    input wire rst_n,
    input wire enable,
    input wire raw_pwm,
    input wire [7:0] dead_time,

    output reg pwm_out,
    output reg pwm_out_n
);

    reg [7:0] dt_counter;
    reg previous_raw;
    reg active;

    always @(posedge clk or negedge rst_n)
    begin
        if (!rst_n)
        begin
            pwm_out      <= 1'b0;
            pwm_out_n    <= 1'b0;
            dt_counter   <= 8'd0;
            previous_raw <= 1'b0;
            active       <= 1'b0;
        end

        else if (!enable)
        begin
            pwm_out      <= 1'b0;
            pwm_out_n    <= 1'b0;
            dt_counter   <= 8'd0;
            previous_raw <= 1'b0;
            active       <= 1'b0;
        end

        // Detect switching transition
        else if (!active ||
                 (raw_pwm != previous_raw))
        begin
            active       <= 1'b1;
            previous_raw <= raw_pwm;

            if (dead_time == 8'd0)
            begin
                pwm_out    <= raw_pwm;
                pwm_out_n  <= ~raw_pwm;
                dt_counter <= 8'd0;
            end

            else
            begin
                pwm_out    <= 1'b0;
                pwm_out_n  <= 1'b0;
                dt_counter <= dead_time;
            end
        end

        // Dead-time countdown
        else if (dt_counter > 8'd1)
        begin
            dt_counter <= dt_counter - 1'b1;

            pwm_out   <= 1'b0;
            pwm_out_n <= 1'b0;
        end

        // Dead time completed
        else
        begin
            dt_counter <= 8'd0;

            pwm_out   <= raw_pwm;
            pwm_out_n <= ~raw_pwm;
        end
    end

endmodule


// ==========================================
// Three-Channel PWM Generator
// ==========================================

module b_pwm_deadtime (
    input wire clk,
    input wire rst_n,
    input wire enable,

    input wire [7:0] divider,

    input wire [7:0] duty_a,
    input wire [7:0] duty_b,
    input wire [7:0] duty_c,

    input wire [7:0] phase_a,
    input wire [7:0] phase_b,
    input wire [7:0] phase_c,

    input wire [7:0] dead_time,

    output wire pwm_a,
    output wire pwm_a_n,

    output wire pwm_b,
    output wire pwm_b_n,

    output wire pwm_c,
    output wire pwm_c_n
);

    reg [7:0] prescaler;
    reg [7:0] counter;

    wire [7:0] count_a;
    wire [7:0] count_b;
    wire [7:0] count_c;

    wire raw_a;
    wire raw_b;
    wire raw_c;

    // Programmable prescaler
    always @(posedge clk or negedge rst_n)
    begin
        if (!rst_n)
            prescaler <= 8'd0;

        else if (!enable)
            prescaler <= 8'd0;

        else if (prescaler >= divider)
            prescaler <= 8'd0;

        else
            prescaler <= prescaler + 1'b1;
    end

    // Shared PWM counter
    always @(posedge clk or negedge rst_n)
    begin
        if (!rst_n)
            counter <= 8'd0;

        else if (!enable)
            counter <= 8'd0;

        else if (prescaler >= divider)
            counter <= counter + 1'b1;
    end

    // Independent phase control
    assign count_a = counter - phase_a;
    assign count_b = counter - phase_b;
    assign count_c = counter - phase_c;

    // Raw PWM generation
    assign raw_a = (count_a < duty_a);
    assign raw_b = (count_b < duty_b);
    assign raw_c = (count_c < duty_c);

    // Channel A dead-time control
    b_deadtime_unit DT_A (
        .clk(clk),
        .rst_n(rst_n),
        .enable(enable),
        .raw_pwm(raw_a),
        .dead_time(dead_time),
        .pwm_out(pwm_a),
        .pwm_out_n(pwm_a_n)
    );

    // Channel B dead-time control
    b_deadtime_unit DT_B (
        .clk(clk),
        .rst_n(rst_n),
        .enable(enable),
        .raw_pwm(raw_b),
        .dead_time(dead_time),
        .pwm_out(pwm_b),
        .pwm_out_n(pwm_b_n)
    );

    // Channel C dead-time control
    b_deadtime_unit DT_C (
        .clk(clk),
        .rst_n(rst_n),
        .enable(enable),
        .raw_pwm(raw_c),
        .dead_time(dead_time),
        .pwm_out(pwm_c),
        .pwm_out_n(pwm_c_n)
    );

endmodule