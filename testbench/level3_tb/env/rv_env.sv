class rv_env extends uvm_env;
    `uvm_component_utils(rv_env)

    rv_cfg          cfg;
    retire_agent    retire_agt;
    io_agent        io_agt;
    verdict_checker verdict;

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        if (!uvm_config_db#(rv_cfg)::get(this, "", "cfg", cfg))
            `uvm_fatal("NOCFG", "rv_env needs a cfg from the test")
        retire_agt = retire_agent::type_id::create("retire_agt", this);
        io_agt     = io_agent::type_id::create("io_agt", this);
        verdict    = verdict_checker::type_id::create("verdict", this);
        retire_agt.vif       = cfg.retire_vif;
        io_agt.vif           = cfg.io_vif;
        verdict.verdict_addr = cfg.verdict_addr;
    endfunction

    function void connect_phase(uvm_phase phase);
        io_agt.ap.connect(verdict.analysis_export);
    endfunction
endclass
