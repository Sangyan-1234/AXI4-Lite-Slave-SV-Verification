`timescale 1ns/1ps

module tb_axi4_lite;
    logic ACLK = 0, ARESETn = 0;
    logic [3:0]  AWADDR = 0, ARADDR = 0;
    logic        AWVALID = 0, AWREADY, WVALID = 0, WREADY, BVALID, BREADY = 0;
    logic [31:0] WDATA = 0, RDATA;
    logic [3:0]  WSTRB = 4'hF;
    logic [1:0]  BRESP, RRESP;
    logic        ARVALID = 0, ARREADY, RVALID, RREADY = 0;

    always #5 ACLK = ~ACLK;

    axi4_lite_slave dut (.*);

    // Reference Model & Scoreboard
    logic [31:0] ref_mem [0:3];
    int errors = 0;

    task automatic axi_write(input logic [3:0] addr, input logic [31:0] data);
        @(posedge ACLK);
        AWADDR <= addr; AWVALID <= 1;
        WDATA  <= data; WVALID  <= 1; WSTRB <= 4'hF;
        BREADY <= 1;
        wait (AWREADY && WREADY);
        @(posedge ACLK);
        AWVALID <= 0; WVALID <= 0;
        wait (BVALID);
        ref_mem[addr[3:2]] = data;
        @(posedge ACLK);
        BREADY <= 0;
    endtask

    task automatic axi_read(input logic [3:0] addr);
        @(posedge ACLK);
        ARADDR <= addr; ARVALID <= 1; RREADY <= 1;
        wait (ARREADY);
        @(posedge ACLK);
        ARVALID <= 0;
        wait (RVALID);
        if (RDATA !== ref_mem[addr[3:2]]) begin
            $display("ERROR: Addr %0h | Got %0h | Exp %0h", addr, RDATA, ref_mem[addr[3:2]]);
            errors++;
        end
        @(posedge ACLK);
        RREADY <= 0;
    endtask

    initial begin
        $dumpfile("axi4_lite.vcd");
        $dumpvars(0, tb_axi4_lite);
        repeat(3) @(posedge ACLK);
        ARESETn = 1;

        for (int i = 0; i < 4; i++) begin
            axi_write(i*4, 32'hDEAD_0000 + i);
            axi_read(i*4);
        end

        if (errors == 0) $display("==== AXI4-LITE VERIFICATION PASSED (0 ERRORS) ====");
        else             $display("==== AXI4-LITE VERIFICATION FAILED (%0d ERRORS) ====", errors);
        $finish;
    end
endmodule
