# Generated: runs the block's own cocotb test against the integration macro.
SIM ?= icarus
TOPLEVEL_LANG ?= verilog
SRC_DIR = $(PWD)/../../src
PROJECT_SOURCES = cx_top.v cx_async_fifo.v a/tt_um_cellular_alchemist.v a/iz_neuron.v a/hebbian.v a/hopfield.v b/tt_um_trinity_nano.v b/gf16_mul.v b/gf16_add.v b/gf16_dot4.v b/trinity_gf16_tile.v b/trinity_friend_foe.v b/sacred_constants_rom.v b/crown47_rom.v b/crown47_rom_8bit.v b/phi_anchor_post.v b/lucas_rom.v b/hwrng_lfsr.v b/restraint_ctrl.v b/tri_token_accumulator.v b/gf_formats.v b/gf4_add.v b/gf8_add.v b/gf12_add.v b/gf20_add.v b/gf24_add.v b/gf32_add.v b/gf64_add.v b/gf128_add.v b/gf256_add.v b/int4_quantizer.v b/int8_quantizer.v b/nf4_quantizer.v b/fp8_e4m3_quantizer.v b/fp8_e5m2_quantizer.v b/posit16_quantizer.v b/avs_controller_96.v b/tri_mant_mul.v b/fbb_active_path.v b/purkinje_thermal_gate.v b/lane_l_precheck.v b/sparse_skip.v b/lut_npu_81_entry.v b/subth_clk.v b/holo_mux_x4.v b/dfs_gate.v b/sparse_mask.v b/stoch_round.v b/null_pe.v b/spec_exit.v b/drowsy_ret.v b/gf16_to_fp16.v b/gf16_to_posit16.v b/phi_d2d_lite.v b/phi_mesh_bridge.v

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
MODULE = test
include $(shell cocotb-config --makefiles)/Makefile.sim
