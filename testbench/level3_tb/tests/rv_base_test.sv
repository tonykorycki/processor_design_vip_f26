// Shared by every test: config, reset, objection and timeout.
// Subclasses override run_program() and return when the program is done.
class rv_base_test extends uvm_test;
    `uvm_component_utils(rv_base_test)

    rv_cfg        cfg;
    virtual io_if io_vif;

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        cfg = rv_cfg::type_id::create("cfg");
        cfg.from_plusargs();
        if (cfg.imem == "")
            `uvm_fatal("NOPROG", "no program: pass +imem=<instr.mem> and +dmem=<data.mem>")
        if (!uvm_config_db#(virtual io_if)::get(this, "", "io_vif", io_vif))
            `uvm_fatal("NOVIF", "io_vif not set by tb_top")
        uvm_config_db#(rv_cfg)::set(this, "*", "cfg", cfg);
    endfunction

    task run_phase(uvm_phase phase);
        phase.raise_objection(this);
        repeat (cfg.reset_cycles) @(posedge io_vif.clk);
        @(negedge io_vif.clk) io_vif.reset = 1'b0;
        `uvm_info("RUN", $sformatf("reset released, running %s", cfg.imem), UVM_LOW)
        fork
            run_program();
            begin
                repeat (cfg.max_cycles) @(posedge io_vif.clk);
                `uvm_error("TIMEOUT", $sformatf("program did not finish in %0d cycles", cfg.max_cycles))
            end
        join_any
        disable fork;
        phase.drop_objection(this);
    endtask

    virtual task run_program();
        forever @(posedge io_vif.clk);
    endtask
endclass
