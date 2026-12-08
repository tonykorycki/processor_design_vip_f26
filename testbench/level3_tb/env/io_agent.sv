// Monitor only for now. A driver and sequencer that set I/O read values
// will be added here when a test needs them.
class io_agent extends uvm_agent;
    `uvm_component_utils(io_agent)

    io_monitor                  mon;
    uvm_analysis_port #(io_txn) ap;
    virtual io_if               vif;    // set by the env

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        mon = io_monitor::type_id::create("mon", this);
    endfunction

    function void connect_phase(uvm_phase phase);
        if (vif == null) `uvm_fatal("NOVIF", "io_agent.vif not set")
        mon.vif = vif;
        ap      = mon.ap;
    endfunction
endclass
