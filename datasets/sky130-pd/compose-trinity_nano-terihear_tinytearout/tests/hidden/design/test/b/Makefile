# Generated: runs the block's own cocotb test against the integration macro.
SIM ?= icarus
TOPLEVEL_LANG ?= verilog
SRC_DIR = $(PWD)/../../src
PROJECT_SOURCES = cx_top.v cx_async_fifo.v a/tt_um_trinity_nano.v a/gf16_mul.v a/gf16_add.v a/gf16_dot4.v a/trinity_gf16_tile.v a/trinity_friend_foe.v a/sacred_constants_rom.v a/crown47_rom.v a/crown47_rom_8bit.v a/phi_anchor_post.v a/lucas_rom.v a/hwrng_lfsr.v a/restraint_ctrl.v a/tri_token_accumulator.v a/gf_formats.v a/gf4_add.v a/gf8_add.v a/gf12_add.v a/gf20_add.v a/gf24_add.v a/gf32_add.v a/gf64_add.v a/gf128_add.v a/gf256_add.v a/int4_quantizer.v a/int8_quantizer.v a/nf4_quantizer.v a/fp8_e4m3_quantizer.v a/fp8_e5m2_quantizer.v a/posit16_quantizer.v a/avs_controller_96.v a/tri_mant_mul.v a/fbb_active_path.v a/purkinje_thermal_gate.v a/lane_l_precheck.v a/sparse_skip.v a/lut_npu_81_entry.v a/subth_clk.v a/holo_mux_x4.v a/dfs_gate.v a/sparse_mask.v a/stoch_round.v a/null_pe.v a/spec_exit.v a/drowsy_ret.v a/gf16_to_fp16.v a/gf16_to_posit16.v a/phi_d2d_lite.v a/phi_mesh_bridge.v b/project.v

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
