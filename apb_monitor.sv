`define MONITOR_INTF apb_interface_vh.monitor_cb

class apb_monitor extends uvm_monitor;		//The monitor is the camera of the testbench. 
											//It never drives anything. It watches the wires, and every time an APB transfer completes, it:

											//1.takes a snapshot of the signals into a transaction object,
											//2.records coverage,
											//3.broadcasts the snapshot to the scoreboard.
  `uvm_component_utils(apb_monitor)

  uvm_analysis_port #(apb_sequence_item) mon_port;//its like a broadcast antenna. The monitor calls write(tx) on it and every listener receives the item

  apb_sequence_item      tx;
  virtual apb_interface  apb_interface_vh;

  // Coverage
  covergroup apb_cg;
    option.per_instance = 1;
    cp_addr  : coverpoint tx.paddr  { bins a[] = {[0:7]}; }
    cp_write : coverpoint tx.pwrite { bins WR = {1}; bins RD = {0}; }
    cp_wdata : coverpoint tx.pwdata iff (tx.pwrite)  { bins d[] = {[0:7]}; }
    cp_rdata : coverpoint tx.prdata iff (!tx.pwrite) { bins d[] = {[0:7]}; }
    cp_err   : coverpoint tx.pslave_error { bins OK = {0}; bins ERR = {1}; }
    cx_addr_rw : cross cp_addr, cp_write;
  endgroup

  function new(string name="apb_monitor", uvm_component parent=null);
    super.new(name,parent);
    mon_port = new("mon_port", this);
    apb_cg   = new();
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(virtual apb_interface)::get(this, "", "vif", apb_interface_vh))
      `uvm_fatal("NOVIF", "Virtual interface not set for apb_monitor")
  endfunction

  task run_phase(uvm_phase phase);
    forever begin
      tx = apb_sequence_item::type_id::create("tx");  // ✅ UVM style
      monitor_logic();
    end
  endtask

  task monitor_logic();
    // Wait for transfer completion
    do @(apb_interface_vh.monitor_cb);
    while (!(`MONITOR_INTF.pselx && `MONITOR_INTF.penable && `MONITOR_INTF.pready));		
	/*	Half 1: @(apb_interface_vh.monitor_cb);
This means "wait for the next clock edge." Time moves forward by one clock cycle.

		Half 2: while (!( ... ));
This is the check. Look at it in two layers:

		do ... while (condition) means "repeat while the condition is true." So:
Transfer not finishing yet → !(...) is true → loop again (wait one more clock)
Transfer finishing now → !(...) is false → loop ends, move on to the next line		*/

    tx.paddr        = `MONITOR_INTF.paddr;
    tx.pwrite       = `MONITOR_INTF.pwrite;
    tx.pwdata       = `MONITOR_INTF.pwdata;

    if (!tx.pwrite) tx.prdata = `MONITOR_INTF.prdata;
    else            tx.prdata = '0;

    tx.pready       = `MONITOR_INTF.pready;
    tx.pslave_error = `MONITOR_INTF.pslave_error;

    apb_cg.sample();
    mon_port.write(tx);   // ✅ UVM replaces mailbox put()
  endtask

endclass

