// Settings for one run, filled from plusargs.
class rv_cfg extends uvm_object;
    `uvm_object_utils(rv_cfg)

    string       imem;                  // +imem=<instr.mem>  (loaded by tb_top)
    string       dmem;                  // +dmem=<data.mem>
    int unsigned reset_cycles = 4;
    int unsigned max_cycles   = 200_000; // +max_cycles=N

    function new(string name = "rv_cfg");
        super.new(name);
    endfunction

    function void from_plusargs();
        void'($value$plusargs("imem=%s", imem));
        void'($value$plusargs("dmem=%s", dmem));
        void'($value$plusargs("max_cycles=%d", max_cycles));
    endfunction
endclass
