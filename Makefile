SIM = verilator
TOPLEVEL_LANG = verilog
VERILOG_SOURCES = $(CURDIR)/frame_builder.sv

# design's top module (old and new cocotb names)
TOPLEVEL = frame_builder
COCOTB_TOPLEVEL = frame_builder

# Python test file, without .py (old and new names)
MODULE = test_frame_builder
COCOTB_TEST_MODULES = test_frame_builder

EXTRA_ARGS += --trace --public-flat-rw -Wno-fatal

include $(shell cocotb-config --makefiles)/Makefile.sim