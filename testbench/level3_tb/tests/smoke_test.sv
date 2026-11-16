// Runs one program until it stores its verdict to I/O register 0:
// 1 = pass, (n<<1)|1 = failed in test n.
class smoke_test extends rv_base_test;
    `uvm_component_utils(smoke_test)

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    task run_program();
        int unsigned cycles = 0;
        do begin
            @(negedge io_vif.clk);
            cycles++;
        end while (!(io_vif.we && io_vif.addr[5:2] == 0));
        if (io_vif.wdata == 32'd1)
            `uvm_info("VERDICT", $sformatf("program passed after %0d cycles", cycles), UVM_LOW)
        else
            `uvm_error("VERDICT", $sformatf("program failed: verdict 0x%08h (test #%0d)",
                                            io_vif.wdata, io_vif.wdata >> 1))
    endtask
endclass

// Checks the fail path: must end in TEST FAILED and a nonzero exit.
class error_test extends smoke_test;
    `uvm_component_utils(error_test)

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    task run_program();
        super.run_program();
        `uvm_error("FORCED", "deliberate error from error_test")
    endtask
endclass
