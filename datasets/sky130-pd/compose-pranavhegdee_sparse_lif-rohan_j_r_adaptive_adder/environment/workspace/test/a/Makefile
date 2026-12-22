# Generated: runs the block's own cocotb test against the integration macro.
SIM ?= icarus
TOPLEVEL_LANG ?= verilog
SRC_DIR = $(PWD)/../../src
PROJECT_SOURCES = cx_top.v cx_async_fifo.v a/project.v a/input_sync.v a/config_store.v a/weight_mux.v a/prio_encoder.v a/spike_latch.v a/membrane_file.v a/neuron_alu.v a/threshold_cmp.v a/control_fsm.v a/output_reg.v a/diag_counters.v b/project.sv b/carry_chain.sv b/exact_adder.sv b/approx_adder.sv b/adaptive_classifier.sv b/adaptive_adder.sv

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
