`define DRIVER_INTF apb_interface_vh.driver_cb

class apb_driver extends uvm_driver#(apb_sequence_item);
  `uvm_component_utils(apb_driver)

  apb_sequence_item     tx;
  virtual apb_interface apb_interface_vh;

  function new(string name="apb_driver", uvm_component parent=null);
    super.new(name,parent);
  endfunction

  function void build_phase(uvm_phase phase);	//Think of uvm_config_db as a notice board that anyone can pin things on and anyone can read from:
												//The top module pins the interface onto the board with a label (set).
												//The driver and monitor read the board using the same label (get).
    super.build_phase(phase);
    if (!uvm_config_db#(virtual apb_interface)::get(this,"","vif",apb_interface_vh))
      `uvm_fatal("NOVIF","Virtual interface not set for apb_driver")	//In plain words: "Look on the shared notice board for something labelled vif. If you find it, copy it into my variable apb_interface_vh. If you don't find it, stop everything and print an error."
  endfunction

  task run_phase(uvm_phase phase);
    forever begin
      seq_item_port.get_next_item(tx);
      driver_logic();
      seq_item_port.item_done();
    end
  endtask


  task driver_logic();

    // SETUP
    @(apb_interface_vh.driver_cb);
    `DRIVER_INTF.pselx   <= 1;
    `DRIVER_INTF.penable <= 0;
    `DRIVER_INTF.paddr   <= tx.paddr;
    `DRIVER_INTF.pwrite  <= tx.pwrite;
    if (tx.pwrite) `DRIVER_INTF.pwdata <= tx.pwdata;

    // ACCESS
    @(apb_interface_vh.driver_cb);
    `DRIVER_INTF.penable <= 1;

    // wait ready
    while (`DRIVER_INTF.pready !== 1) @(apb_interface_vh.driver_cb);

    // sample read data at completion
    if (!tx.pwrite) tx.prdata = `DRIVER_INTF.prdata;

    tx.pready       = `DRIVER_INTF.pready;
    tx.pslave_error = `DRIVER_INTF.pslave_error;

    // IDLE
    @(apb_interface_vh.driver_cb);
    `DRIVER_INTF.pselx   <= 0;
    `DRIVER_INTF.penable <= 0;

  endtask

endclass
