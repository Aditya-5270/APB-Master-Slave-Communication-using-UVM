
<img width="1874" height="2112" alt="uvm_architecture (2)" src="https://github.com/user-attachments/assets/28bbaa70-ecf4-41e0-99da-052767a970c7" />
<img width="2688" height="1512" alt="project detailde architecture" src="https://github.com/user-attachments/assets/5b81ae35-e9f2-4dcd-8a87-ba55b3ed63c0" />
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

//monitor added successfully!
//scoreboard added successfully
//agent added successfully
//env added successfully
//test added successfully
//tb_top added successfully
//top.svh added successfully
//apb_assert_checker added successfully





          










          
