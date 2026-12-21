# Generated: runs the block's own cocotb test against the integration macro.
SIM ?= icarus
TOPLEVEL_LANG ?= verilog
SRC_DIR = $(PWD)/../../src
PROJECT_SOURCES = cx_top.v cx_async_fifo.v a/constants.vh a/one_bit_alu.v a/full_adder.v a/full_subtractor.v a/multiplexer.v a/and_gate.v a/enable_gate.v a/inverter_gate.v a/or_gate.v a/xor_gate.v a/top_level_alu_control.v a/eight_bit_alu.v a/tt_um_strasti.v b/project.v b/bin_to_decimal.v b/counter_v2.v b/dual_7_seg.v b/pushbutton_processor.v b/scoreboard_top.v b/display_controller.v

ifneq ($(GATES),yes)
SIM_BUILD = sim_build/rtl
VERILOG_SOURCES += $(addprefix $(SRC_DIR)/,$(PROJECT_SOURCES))
COMPILE_ARGS += -I$(SRC_DIR)/a -I$(SRC_DIR)/b
else
SIM_BUILD = sim_build/gl
COMPILE_ARGS += -DGL_TEST -DFUNCTIONAL -DUSE_POWER_PINS -DSIM -DUNIT_DELAY=\#1
VERILOG_SOURCES += $(PDK_ROOT)/sky130A/libs.ref/sky130_fd_sc_hd/verilog/primitives.v
VERILOG_SOURCES += $(PDK_ROOT)/sky130A/libs.ref/sky130_fd_sc_hd/verilog/sky130_fd_sc_hd.v
VERILOG_SOURCES += $(PWD)/gate_level_netlist.v
endif

VERILOG_SOURCES += $(PWD)/tb.v
TOPLEVEL = tb
COCOTB_TEST_MODULES = test
include $(shell cocotb-config --makefiles)/Makefile.sim
