`timescale 1ns / 1ps

module a_pwm_multimode (
    input wire clk,
    input wire rst_n,
    input wire enable,

    input wire [1:0] mode,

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

    wire [7:0] effective_phase_a;
    wire [7:0] effective_phase_b;
    wire [7:0] effective_phase_c;

    wire [7:0] effective_dead_time;

    wire core_a;
    wire core_a_n;

    wire core_b;
    wire core_b_n;

    wire core_c;
    wire core_c_n;

    reg [1:0] active_mode;

    wire core_enable;

    // Update operating mode only while disabled
    always @(posedge clk or negedge rst_n)
    begin
        if (!rst_n)
            active_mode <= 2'b00;

        else if (!enable)
            active_mode <= mode;
    end

    // Disable core if mode changes while enabled
    assign core_enable =
        enable && (mode == active_mode);

    // Phase control
    assign effective_phase_a =
        (active_mode == 2'b00) ? 8'd0 : phase_a;

    assign effective_phase_b =
        (active_mode == 2'b00) ? 8'd0 : phase_b;

    assign effective_phase_c =
        (active_mode == 2'b00) ? 8'd0 : phase_c;

    // Dead time enabled only in Mode 3
    assign effective_dead_time =
        (active_mode == 2'b11) ? dead_time : 8'd0;

    // Reuse Stage 6 PWM core
    a_pwm_deadtime PWM_CORE (
        .clk(clk),
        .rst_n(rst_n),
        .enable(core_enable),

        .divider(divider),

        .duty_a(duty_a),
        .duty_b(duty_b),
        .duty_c(duty_c),

        .phase_a(effective_phase_a),
        .phase_b(effective_phase_b),
        .phase_c(effective_phase_c),

        .dead_time(effective_dead_time),

        .pwm_a(core_a),
        .pwm_a_n(core_a_n),

        .pwm_b(core_b),
        .pwm_b_n(core_b_n),

        .pwm_c(core_c),
        .pwm_c_n(core_c_n)
    );

    // Normal PWM outputs
    assign pwm_a = rst_n && core_enable && core_a;
    assign pwm_b = rst_n && core_enable && core_b;
    assign pwm_c = rst_n && core_enable && core_c;

    // Complementary outputs enabled
    // only in Mode 2 and Mode 3
    assign pwm_a_n =
        rst_n && core_enable &&
        active_mode[1] && core_a_n;

    assign pwm_b_n =
        rst_n && core_enable &&
        active_mode[1] && core_b_n;

    assign pwm_c_n =
        rst_n && core_enable &&
        active_mode[1] && core_c_n;

endmodule