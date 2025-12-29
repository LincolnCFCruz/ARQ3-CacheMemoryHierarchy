# VHDL files
SRCDIR = src
FILES = $(SRCDIR)/cache_4way_associative.vhd

# Testbench
TESTDIR = test
TESTFILES = $(TESTDIR)/cache_4way_associative_tb.vhd

SUFFIX = _out# Suffix of files created using -e option
MODULE = cache_4way_associative_tb# Show wave of this module
STOPTIME = 206ns

# Run
RUN_FLAGS = --stop-time=$(STOPTIME) --vcd=$(MODULE).vcd

# GHDL command
GHDL_CMD = ghdl
GHDL_FLAGS = -fexplicit --ieee=synopsys

all: | ghdl-compile ghdl-simulate show

ghdl-compile: $(FILES) $(TESTFILES)
	$(GHDL_CMD) -a $(GHDL_FLAGS) $(FILES) $(TESTFILES)
clean:
	rm *.o work-obj93.cf *.vcd
ghdl-simulate:
	$(GHDL_CMD) -e -o $(MODULE)
show:
	$(GHDL_CMD) -r $(MODULE) $(RUN_FLAGS)
	gtkwave $(MODULE).vcd
