`timescale 1ns/1ps

module axi4_lite_slave #(
    parameter ADDR_WIDTH = 4,
    parameter DATA_WIDTH = 32
)(
    input  logic                  ACLK,
    input  logic                  ARESETn,
    // Write Address Channel
    input  logic [ADDR_WIDTH-1:0] AWADDR,
    input  logic                  AWVALID,
    output logic                  AWREADY,
    // Write Data Channel
    input  logic [DATA_WIDTH-1:0] WDATA,
    input  logic [3:0]            WSTRB,
    input  logic                  WVALID,
    output logic                  WREADY,
    // Write Response Channel
    output logic [1:0]            BRESP,
    output logic                  BVALID,
    input  logic                  BREADY,
    // Read Address Channel
    input  logic [ADDR_WIDTH-1:0] ARADDR,
    input  logic                  ARVALID,
    output logic                  ARREADY,
    // Read Data Channel
    output logic [DATA_WIDTH-1:0] RDATA,
    output logic [1:0]            RRESP,
    output logic                  RVALID,
    input  logic                  RREADY
);
    logic [DATA_WIDTH-1:0] slv_reg [0:3];
    integer i;

    // Write Logic
    always_ff @(posedge ACLK or negedge ARESETn) begin
        if (!ARESETn) begin
            AWREADY <= 0; WREADY <= 0; BVALID <= 0; BRESP <= 2'b00;
            for (i = 0; i < 4; i = i + 1) slv_reg[i] <= 32'd0;
        end else begin
            if (~AWREADY && AWVALID && WVALID && ~BVALID) begin
                AWREADY <= 1;
                WREADY  <= 1;
                for (int b = 0; b < 4; b++)
                    if (WSTRB[b]) slv_reg[AWADDR[3:2]][b*8 +: 8] <= WDATA[b*8 +: 8];
                BVALID <= 1;
                BRESP  <= 2'b00; // OKAY
            end else begin
                AWREADY <= 0;
                WREADY  <= 0;
                if (BVALID && BREADY) BVALID <= 0;
            end
        end
    end

    // Read Logic
    always_ff @(posedge ACLK or negedge ARESETn) begin
        if (!ARESETn) begin
            ARREADY <= 0; RVALID <= 0; RRESP <= 2'b00; RDATA <= 32'd0;
        end else begin
            if (~ARREADY && ARVALID && ~RVALID) begin
                ARREADY <= 1;
                RDATA   <= slv_reg[ARADDR[3:2]];
                RVALID  <= 1;
                RRESP   <= 2'b00; // OKAY
            end else begin
                ARREADY <= 0;
                if (RVALID && RREADY) RVALID <= 0;
            end
        end
    end
endmodule
