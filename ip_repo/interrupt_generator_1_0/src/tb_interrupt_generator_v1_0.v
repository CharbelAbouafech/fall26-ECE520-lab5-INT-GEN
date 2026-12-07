`timescale 1 ns / 1 ps

//////////////////////////////////////////////////////////////////////////////
// Testbench: tb_interrupt_generator_v1_0
// AXI-Lite testbench for the full Interrupt Generator IP.
// axi_write / axi_read tasks are the ones from the course repository;
// axi_read now also saves the value in rd_data so it can be checked.
//
// Register map checked:
//   0x00 FPGA_REV_REG  RO   0x5200_0004
//   0x04 INT_EN_REG    RW
//   0x08 INT_CLR_REG   W1C  (self-clears)
//   0x0C INT_STAT_REG  RO   (= int_out)
//   0x10 GEN_INT_REG   WO   (self-clears)
//   0x14 SW_RST_REG    WO   (1-clock sw_rst pulse, always reads 0)
//////////////////////////////////////////////////////////////////////////////

module tb_interrupt_generator_v1_0();

localparam AXI_CLK_PERIOD = 20; // 20 ns -> 50 MHz

localparam FPGA_REV_REG = 32'h00;
localparam INT_EN_REG   = 32'h04;
localparam INT_CLR_REG  = 32'h08;
localparam INT_STAT_REG = 32'h0C;
localparam GEN_INT_REG  = 32'h10;
localparam SW_RST_REG   = 32'h14;

parameter integer C_S00_AXI_DATA_WIDTH	= 32;
parameter integer C_S00_AXI_ADDR_WIDTH	= 6;

reg                                 s00_axi_aclk;
reg                                 s00_axi_aresetn;
reg [C_S00_AXI_ADDR_WIDTH-1:0]      s00_axi_awaddr;
reg [2:0]                           s00_axi_awprot;
reg                                 s00_axi_awvalid;
wire                                s00_axi_awready;
reg [C_S00_AXI_DATA_WIDTH-1:0]      s00_axi_wdata;
reg [(C_S00_AXI_DATA_WIDTH/8)-1:0]  s00_axi_wstrb;
reg                                 s00_axi_wvalid;
wire                                s00_axi_wready;
wire [1:0]                          s00_axi_bresp;
wire                                s00_axi_bvalid;
reg                                 s00_axi_bready;
reg [C_S00_AXI_ADDR_WIDTH-1:0]      s00_axi_araddr;
reg [2:0]                           s00_axi_arprot;
reg                                 s00_axi_arvalid;
wire                                s00_axi_arready;
wire [C_S00_AXI_DATA_WIDTH-1:0]     s00_axi_rdata;
wire [1:0]                          s00_axi_rresp;
wire                                s00_axi_rvalid;
reg                                 s00_axi_rready;

wire                                int_out;

reg  [31:0]                         rd_data;      // last value read by axi_read
integer                             errors = 0;

interrupt_generator_v1_0 DUT
(
    .int_out(int_out),

    .s00_axi_aclk(s00_axi_aclk),
    .s00_axi_aresetn(s00_axi_aresetn),
    .s00_axi_awaddr(s00_axi_awaddr),
    .s00_axi_awprot(s00_axi_awprot),
    .s00_axi_awvalid(s00_axi_awvalid),
    .s00_axi_awready(s00_axi_awready),
    .s00_axi_wdata(s00_axi_wdata),
    .s00_axi_wstrb(s00_axi_wstrb),
    .s00_axi_wvalid(s00_axi_wvalid),
    .s00_axi_wready(s00_axi_wready),
    .s00_axi_bresp(s00_axi_bresp),
    .s00_axi_bvalid(s00_axi_bvalid),
    .s00_axi_bready(s00_axi_bready),
    .s00_axi_araddr(s00_axi_araddr),
    .s00_axi_arprot(s00_axi_arprot),
    .s00_axi_arvalid(s00_axi_arvalid),
    .s00_axi_arready(s00_axi_arready),
    .s00_axi_rdata(s00_axi_rdata),
    .s00_axi_rresp(s00_axi_rresp),
    .s00_axi_rvalid(s00_axi_rvalid),
    .s00_axi_rready(s00_axi_rready)
);

// Internal signals, shown in the waveform and used by the monitors below
wire sw_rst  = DUT.interrupt_generator_v1_0_S00_AXI_inst.sw_rst;
wire sys_rst = DUT.interrupt_generator_v1_0_S00_AXI_inst.sys_rst;
wire gen_int = DUT.interrupt_generator_v1_0_S00_AXI_inst.generate_int;
wire int_clr = DUT.interrupt_generator_v1_0_S00_AXI_inst.int_clr;

initial begin
    s00_axi_aclk = 1'b0;
    forever #(AXI_CLK_PERIOD / 2) s00_axi_aclk = ~s00_axi_aclk;
end

initial begin
    s00_axi_aresetn = 1'b0;
    repeat (5) @(posedge s00_axi_aclk);

    s00_axi_aresetn = 1'b1;
    @(posedge s00_axi_aclk);
end

// ---------------------------------------------------------------------------
// Pulse-width monitors: sw_rst, generate_int and int_clr must each be high
// for EXACTLY one clock every time they fire.
// ---------------------------------------------------------------------------
integer sw_rst_pulses = 0;
integer sw_rst_len, gen_len, clr_len;

always @(posedge s00_axi_aclk) begin
    if (sw_rst) begin
        sw_rst_len = 0;
        while (sw_rst) begin
            sw_rst_len = sw_rst_len + 1;
            @(posedge s00_axi_aclk);
        end
        sw_rst_pulses = sw_rst_pulses + 1;
        if (sw_rst_len != 1) begin
            $display("[%g] FAIL: sw_rst was high for %0d clocks (expected 1)", $time, sw_rst_len);
            errors = errors + 1;
        end else
            $display("[%g] PASS: sw_rst pulse is exactly 1 clock", $time);
    end
end

always @(posedge s00_axi_aclk) begin
    if (gen_int) begin
        gen_len = 0;
        while (gen_int) begin
            gen_len = gen_len + 1;
            @(posedge s00_axi_aclk);
        end
        if (gen_len != 1) begin
            $display("[%g] FAIL: generate_int was high for %0d clocks (expected 1)", $time, gen_len);
            errors = errors + 1;
        end
    end
end

always @(posedge s00_axi_aclk) begin
    if (int_clr) begin
        clr_len = 0;
        while (int_clr) begin
            clr_len = clr_len + 1;
            @(posedge s00_axi_aclk);
        end
        if (clr_len != 1) begin
            $display("[%g] FAIL: int_clr was high for %0d clocks (expected 1)", $time, clr_len);
            errors = errors + 1;
        end
    end
end

// ---------------------------------------------------------------------------
// Check helpers
// ---------------------------------------------------------------------------
task check_read;
    input [31:0]     reg_addr;
    input [31:0]     expected;
    input [8*48-1:0] msg;
begin
    axi_read(reg_addr);
    if (rd_data !== expected) begin
        $display("[%g] FAIL: %0s: read 0x%08h, expected 0x%08h", $time, msg, rd_data, expected);
        errors = errors + 1;
    end else
        $display("[%g] PASS: %0s", $time, msg);
end
endtask

task check_int_out;
    input            expected;
    input [8*48-1:0] msg;
begin
    if (int_out !== expected) begin
        $display("[%g] FAIL: %0s: int_out = %b, expected %b", $time, msg, int_out, expected);
        errors = errors + 1;
    end else
        $display("[%g] PASS: %0s", $time, msg);
end
endtask

// ---------------------------------------------------------------------------
// Test sequence
// ---------------------------------------------------------------------------
initial begin
    s00_axi_awaddr = 0;

    s00_axi_bready = 0;

    s00_axi_wvalid = 0;
    s00_axi_awvalid = 0;
    s00_axi_awprot = 0;
    s00_axi_arvalid = 0;
    s00_axi_wdata = 0;
    s00_axi_wstrb = 4'hF;
    s00_axi_rready = 0;
    s00_axi_araddr = 0;
    s00_axi_arprot = 0;

    repeat (10) @(posedge s00_axi_aclk);

    // --- 1. FPGA Revision Register (RO) --------------------------------
    check_read(FPGA_REV_REG, 32'h5200_0004, "FPGA_REV_REG = 0x52000004");
    axi_write(FPGA_REV_REG, 32'hFFFF_FFFF);
    check_read(FPGA_REV_REG, 32'h5200_0004, "FPGA_REV_REG is read-only");

    // --- 2. Interrupt Enable Register (RW, bit 0 only) -----------------
    check_read(INT_EN_REG, 32'h0, "INT_EN_REG resets to 0");
    axi_write(INT_EN_REG, 32'hFFFF_FFFF);
    check_read(INT_EN_REG, 32'h1, "INT_EN_REG reserved bits read 0");

    // --- 3. Generate an interrupt --------------------------------------
    axi_write(GEN_INT_REG, 32'h0000_0001);
    repeat (3) @(posedge s00_axi_aclk);
    check_int_out(1'b1, "int_out high after GEN_INT");
    check_read(INT_STAT_REG, 32'h1, "INT_STAT_REG = 1 (interrupt pending)");
    check_read(GEN_INT_REG,  32'h0, "GEN_INT_REG self-cleared");

    // INT_STAT_REG is read-only: writing 0 must not clear the interrupt
    axi_write(INT_STAT_REG, 32'h0000_0000);
    check_read(INT_STAT_REG, 32'h1, "INT_STAT_REG is read-only");

    // --- 4. Clear the interrupt ----------------------------------------
    axi_write(INT_CLR_REG, 32'h0000_0001);
    repeat (3) @(posedge s00_axi_aclk);
    check_int_out(1'b0, "int_out low after INT_CLR");
    check_read(INT_STAT_REG, 32'h0, "INT_STAT_REG = 0 after clear");
    check_read(INT_CLR_REG,  32'h0, "INT_CLR_REG self-cleared");

    // --- 5. Interrupts disabled: GEN_INT must not raise int_out --------
    axi_write(INT_EN_REG, 32'h0000_0000);
    axi_write(GEN_INT_REG, 32'h0000_0001);
    repeat (3) @(posedge s00_axi_aclk);
    check_int_out(1'b0, "no interrupt when INT_EN = 0");
    check_read(INT_STAT_REG, 32'h0, "INT_STAT_REG = 0 when disabled");

    // --- 6. Software Reset Register ------------------------------------
    // Raise an interrupt, then clear it with SW_RST instead of INT_CLR
    axi_write(INT_EN_REG, 32'h0000_0001);
    axi_write(GEN_INT_REG, 32'h0000_0001);
    repeat (3) @(posedge s00_axi_aclk);
    check_int_out(1'b1, "interrupt pending before SW_RST");

    axi_write(SW_RST_REG, 32'h0000_0001);
    repeat (3) @(posedge s00_axi_aclk);
    check_int_out(1'b0, "SW_RST cleared int_out");
    check_read(INT_STAT_REG, 32'h0, "INT_STAT_REG = 0 after SW_RST");
    check_read(SW_RST_REG,   32'h0, "SW_RST_REG always reads 0");
    // SW_RST resets only the interrupt_generator, not the AXI registers
    check_read(INT_EN_REG,   32'h1, "INT_EN_REG kept after SW_RST");

    // Writing 0 to SW_RST has no effect (no pulse)
    axi_write(SW_RST_REG, 32'h0000_0000);
    repeat (3) @(posedge s00_axi_aclk);
    if (sw_rst_pulses != 1) begin
        $display("[%g] FAIL: writing 0 to SW_RST_REG made a pulse", $time);
        errors = errors + 1;
    end else
        $display("[%g] PASS: writing 0 to SW_RST_REG has no effect", $time);

    // The IP still works after a software reset
    axi_write(GEN_INT_REG, 32'h0000_0001);
    repeat (3) @(posedge s00_axi_aclk);
    check_int_out(1'b1, "new interrupt works after SW_RST");
    axi_write(INT_CLR_REG, 32'h0000_0001);
    repeat (3) @(posedge s00_axi_aclk);
    check_int_out(1'b0, "cleared again");

    // --- 7. Unused register space reads 0 ------------------------------
    axi_write(32'h0000_0018, 32'hDEAD_BEEF);
    check_read(32'h0000_0018, 32'h0, "unused offset 0x18 reads 0");

    repeat (5) @(posedge s00_axi_aclk);
    if (errors == 0)
        $display("AXI-Lite test completed: ALL PASSED");
    else
        $display("AXI-Lite test completed: %0d FAILURE(S)", errors);
    $finish;
end

task axi_write;
    input [31:0] reg_addr;
    input [31:0] reg_data;
begin
    s00_axi_awprot = 3'b000;
    s00_axi_wstrb = 4'hF;
    s00_axi_bready = 1'b0;

    @(posedge s00_axi_aclk);
    s00_axi_awaddr = reg_addr;
    s00_axi_awvalid = 1'b1;

    s00_axi_wdata = reg_data;
    s00_axi_wvalid = 1'b1;
    s00_axi_bready = 1;

    while (!(s00_axi_awready && s00_axi_wready))
        @(posedge s00_axi_aclk);

    @(posedge s00_axi_aclk);
    s00_axi_awvalid = 1'b0;
    s00_axi_wvalid = 1'b0;

    while (!s00_axi_bvalid)
        @(posedge s00_axi_aclk);

    @(posedge s00_axi_aclk);
    s00_axi_bready = 1'b0;

    $display ("[%g] AXI_WRITE Addr: 0x%08h | Value: 0x%08h", $time, reg_addr, reg_data);
end
endtask

task axi_read;
    input [31:0] reg_addr;
    reg [31:0] reg_value;
begin

    s00_axi_arprot = 3'b000;
    s00_axi_rready = 1'b0;

    @(posedge s00_axi_aclk);
    s00_axi_araddr = reg_addr;
    s00_axi_arvalid = 1'b1;

    while (!s00_axi_arready)
        @(posedge s00_axi_aclk);

    @(posedge s00_axi_aclk);
    s00_axi_arvalid = 1'b0;

    s00_axi_rready = 1'b1;

    while (!s00_axi_rvalid)
        @(posedge s00_axi_aclk);
    reg_value = s00_axi_rdata;
    rd_data   = s00_axi_rdata;

    @(posedge s00_axi_aclk);
    s00_axi_rready = 1'b0;

    $display ("[%g] AXI_READ Addr: 0x%08h | Value: 0x%08h", $time, reg_addr, reg_value);
end
endtask

endmodule
