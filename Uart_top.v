`timescale 1ns/1ps

module Uart_top;

    reg        clk;
    reg        rst;
    reg  [7:0] data_in;
    reg        wr_en;
    reg        rdy_clr;

    wire       tx_enb;     
    wire       rx_enb;      
    wire       tx;         
    wire       busy;        
    wire       rdy;         
    wire [7:0] dout;        

   
    // BAUD RATE GENERATOR INSTANTIATION
    
    baud_rate_generator u_baud (
        .clk    (clk),
        .tx_enb (tx_enb),
        .rx_enb (rx_enb)
    );

    // TRANSMITTER INSTANTIATION
    
    transmitter u_tx (
        .clk     (clk),
        .rst     (rst),
        .wr_enb  (wr_en),
        .enb     (tx_enb),
        .data_in (data_in),
        .tx      (tx),
        .busy    (busy)
    );

    // RECEIVER INSTANTIATION
   
    receiver u_rx (
        .clk     (clk),
        .rst     (rst),
        .rx      (tx),
        .rdy_clr (rdy_clr),
        .clk_en  (rx_enb),
        .rdy     (rdy),
        .data_out(dout)
    );

    // CLOCK: 50 MHz → period = 20 ns
   
    initial clk = 0;
    always #10 clk = ~clk;

    // TASK: send_byte
   
    task send_byte;
        input [7:0] din;
        begin
            @(negedge clk);
            data_in = din;
            wr_en   = 1'b1;
            @(negedge clk);
            wr_en   = 1'b0;
        end
    endtask

    // TASK: clear_ready
 
    task clear_ready;
        begin
            @(negedge clk);
            rdy_clr = 1'b1;
            @(negedge clk);
            rdy_clr = 1'b0;
        end
    endtask

    // RESET SEQUENCE
  
    initial begin
        {rst, data_in, wr_en, rdy_clr} = 0;
       
        @(negedge clk); rst = 1'b1;
        repeat(5) @(negedge clk);
        rst = 1'b0;
        $display("[%0t] Reset released", $time);
    end


    // TESTING
   
    integer pass_count;
    integer fail_count;

    task check_received;
        input [7:0] expected;
        begin
            if (dout === expected) begin
                $display("  PASS: expected=0x%02h  got=0x%02h", expected, dout);
                pass_count = pass_count + 1;
            end else begin
                $display("  FAIL: expected=0x%02h  got=0x%02h", expected, dout);
                fail_count = fail_count + 1;
            end
        end
    endtask

    initial begin
        pass_count = 0;
        fail_count = 0;

        repeat(10) @(negedge clk);

        // ------------------------------------------------
        $display("\n====== TEST 1: Send 0x41 (A) ======");
        send_byte(8'h41);
        wait(!busy);   
        wait(rdy);     
        $display("[%0t] Received: 0x%02h", $time, dout);
        check_received(8'h41);
        clear_ready;

       
        repeat(20) @(negedge clk);

       
        $display("\n====== TEST 2: Send 0x55 (U) ======");
        send_byte(8'h55);
        wait(!busy);
        wait(rdy);
        $display("[%0t] Received: 0x%02h", $time, dout);
        check_received(8'h55);
        clear_ready;

        repeat(20) @(negedge clk);

       
        $display("\n====== TEST 3: Send 0xFF ======");
        send_byte(8'hFF);
        wait(!busy);
        wait(rdy);
        $display("[%0t] Received: 0x%02h", $time, dout);
        check_received(8'hFF);
        clear_ready;

        repeat(20) @(negedge clk);

       
        $display("\n====== TEST 4: Send 0x00 ======");
        send_byte(8'h00);
        wait(!busy);
        wait(rdy);
        $display("[%0t] Received: 0x%02h", $time, dout);
        check_received(8'h00);
        clear_ready;

        repeat(20) @(negedge clk);

        $display("\n====== TEST 5: Send 0xA5 ======");
        send_byte(8'hA5);
        wait(!busy);
        wait(rdy);
        $display("[%0t] Received: 0x%02h", $time, dout);
        check_received(8'hA5);
        clear_ready;

        repeat(20) @(negedge clk);

        $display("\n============================================");
        $display("  RESULTS: %0d PASSED  |  %0d FAILED",
                  pass_count, fail_count);
        $display("============================================\n");
        $finish;
    end

    
    initial begin
        #15000000;
        $display("WATCHDOG: Simulation timeout!");
        $finish;
    end

   
    initial begin
        $dumpfile("uart_sim.vcd");
        $dumpvars(0, Uart_top);
    end

endmodule