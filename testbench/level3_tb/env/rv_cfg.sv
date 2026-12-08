// Settings for one run: interfaces from tb_top, the rest from plusargs.
class rv_cfg extends uvm_object;
    `uvm_object_utils(rv_cfg)

    virtual io_if     io_vif;
    virtual retire_if retire_vif;

    string       imem;                  // +imem=<instr.mem>  (loaded by tb_top)
    string       dmem;                  // +dmem=<data.mem>
    string       spike_trace;           // +spike_trace=<spike.trace>; empty = no Spike check
    int unsigned reset_cycles = 4;
    int unsigned max_cycles   = 200_000; // +max_cycles=N
    logic [31:0] verdict_addr = 32'hC000_0000;

    function new(string name = "rv_cfg");
        super.new(name);
    endfunction

    function void from_plusargs();
        void'($value$plusargs("imem=%s", imem));
        void'($value$plusargs("dmem=%s", dmem));
        void'($value$plusargs("spike_trace=%s", spike_trace));
        void'($value$plusargs("max_cycles=%d", max_cycles));
    endfunction
endclass
