module apb_slave #(
  parameter int addr_width = 3,  // match your TB (3 bits)
  parameter int data_width = 3   // match your TB (3 bits)
)(
  input  logic                   pclk,
  input  logic                   presetn,      // ACTIVE LOW reset

  input  logic [addr_width-1:0]  paddr,
  input  logic [data_width-1:0]  pwdata,
  output logic [data_width-1:0]  prdata,

  input  logic                   pwrite,
  input  logic                   pselx,
  input  logic                   penable,

  output logic                   pready,
  output logic                   pslave_error
);

  // no wait states (keep as-is)
  assign pready       = 1'b1;
  assign pslave_error = 1'b0;

  // transfer completion condition (ACCESS phase)
  wire xfer = pselx && penable && pready;

  integer i;

`ifdef TWO_SLAVE
  // ----------------------------------------------------
  // TWO "LOGICAL SLAVES" using 2 memory banks
  // paddr[addr_width-1] selects bank (slave)
  // Remaining bits select local address inside bank
  // For addr_width=3:
  //   bank_sel = paddr[2] -> 0/1
  //   local    = paddr[1:0] -> 0..3
  // ----------------------------------------------------

  localparam int LOCAL_AW = (addr_width > 1) ? (addr_width-1) : 1;
  logic                    bank_sel;
  logic [LOCAL_AW-1:0]     local_addr;

  assign bank_sel   = paddr[addr_width-1];
  assign local_addr = paddr[LOCAL_AW-1:0];

  // Each slave gets half of address space
  logic [data_width-1:0] mem_s0 [0:(1<<LOCAL_AW)-1];
  logic [data_width-1:0] mem_s1 [0:(1<<LOCAL_AW)-1];

  always_ff @(posedge pclk or negedge presetn) begin
    if (!presetn) begin
      prdata <= '0;
      for (i = 0; i < (1<<LOCAL_AW); i++) begin
        mem_s0[i] <= '0;
        mem_s1[i] <= '0;
      end
    end else begin
      if (xfer) begin
        if (pwrite) begin
          if (!bank_sel) mem_s0[local_addr] <= pwdata;
          else           mem_s1[local_addr] <= pwdata;
        end else begin
          if (!bank_sel) prdata <= mem_s0[local_addr];
          else           prdata <= mem_s1[local_addr];
        end
      end
    end
  end

`else
  // ----------------------------------------------------
  // ONE SLAVE (your original behavior)
  // ----------------------------------------------------
  logic [data_width-1:0] mem [0:(1<<addr_width)-1];

  always_ff @(posedge pclk or negedge presetn) begin
    if (!presetn) begin
      prdata <= '0;
      for (i = 0; i < (1<<addr_width); i++) begin
        mem[i] <= 8'h0F; // keep your init (note: data_width is 3, value truncates)
      end
    end else begin
      if (xfer) begin
        if (pwrite) begin
          mem[paddr] <= pwdata;  //Write: mem[paddr] <= pwdata   This takes the data on the pwdata wire and stores it in the box numbered paddr. For example, with paddr = 5 and pwdata = 3, you get mem[5] = 3.
        end else begin
          prdata <= mem[paddr];  //Read: prdata <= mem[paddr]; This takes the value stored in box paddr and puts it on the prdata output wire so the master can see it. For example, with paddr = 5, you get prdata = mem[5] = 3.
        end
      end
    end
  end
`endif

endmodule

