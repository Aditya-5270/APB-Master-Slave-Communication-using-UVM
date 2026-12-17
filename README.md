# APB-Master-Slave-Communication-using-UVM.
this is the code of apb master slave communication verification using UVM 
here we used uvm architecture to develop code

components we have used:
apb_sequence_item
apb_sequencer
apb_sequence
apb_driver
apb_monitor
apb_scoreboard
apb_agent
apb_env
apb_test
apb_interface
apb_dut
apb_tb_top

according to uvm top to down approach:

apb_tb_top
          apb_test
                  apb_sequence
                              apb_sequence_item
                  apb_env            
                          apb_scoreboard
                          apb_agent
                                   apb_sequencer
                                   apb_driver
                                   apb_monitor         
          
          apb_interface
          apb_dut











          
