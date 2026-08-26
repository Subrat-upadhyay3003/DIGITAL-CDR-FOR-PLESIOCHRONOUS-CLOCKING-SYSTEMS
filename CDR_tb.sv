`timescale 1ns/1ps

module tb_cdr_top;

    //========================================================
    // DUT inputs
    //========================================================

    reg  DataIn;
    reg  MasterClk;
    reg  Rst;

    //========================================================
    // DUT outputs
    //========================================================

    wire       DataOut;
    wire       DataClk;
    wire       Lock;
    wire [3:0] Sel;

    //========================================================
    // DUT
    //========================================================

    cdr_top dut (
        .DataIn   (DataIn),
        .MasterClk(MasterClk),
        .Rst      (Rst),

        .DataOut  (DataOut),
        .DataClk  (DataClk),
        .Lock     (Lock),
        .Sel      (Sel)
    );

    //========================================================
    // Master Clock
    // 4 GHz
    // T = 250 ps
    //========================================================

    initial begin
        MasterClk = 1'b0;
        forever #0.125 MasterClk = ~MasterClk;
    end

    //========================================================
    // Reset
    //========================================================

    initial begin
        Rst     = 1'b1;
        DataIn  = 1'b0;

        #1;

        Rst = 1'b0;

        #1;

        Rst = 1'b1;
    end

    //========================================================
    // 1-Gb/s NRZ Data
    // Bit period = 1 ns
    //========================================================

    task send_bit;
        input bit_value;
        begin
            DataIn = bit_value;
            #1;
        end
    endtask

    //========================================================
    // Test stimulus
    //========================================================

    initial begin

        DataIn = 1'b0;

        // Wait for reset
        #3;

        // ---------------------------------------------------
        // 10101010 pattern
        // ---------------------------------------------------

        send_bit(1'b1);
        send_bit(1'b0);
        send_bit(1'b1);
        send_bit(1'b0);
        send_bit(1'b1);
        send_bit(1'b0);
        send_bit(1'b1);
        send_bit(1'b0);

        // ---------------------------------------------------
        // 11001100 pattern
        // ---------------------------------------------------

        send_bit(1'b1);
        send_bit(1'b1);
        send_bit(1'b0);
        send_bit(1'b0);
        send_bit(1'b1);
        send_bit(1'b1);
        send_bit(1'b0);
        send_bit(1'b0);

        // ---------------------------------------------------
        // PRBS-like pattern
        // ---------------------------------------------------

        send_bit(1'b1);
        send_bit(1'b0);
        send_bit(1'b0);
        send_bit(1'b1);
        send_bit(1'b1);
        send_bit(1'b0);
        send_bit(1'b1);
        send_bit(1'b1);
        send_bit(1'b0);
        send_bit(1'b1);
        send_bit(1'b0);
        send_bit(1'b0);
        send_bit(1'b1);
        send_bit(1'b0);
        send_bit(1'b1);
        send_bit(1'b1);

        #5;

        $finish;

    end

    //========================================================
    // Monitor
    //========================================================

    always @(posedge DataClk) begin
        $display(
            "Time=%0t ns | DataIn=%b | DataOut=%b | Sel=%d | Lock=%b | DataClk=%b",
            $realtime,
            DataIn,
            DataOut,
            Sel,
            Lock,
            DataClk
        );
    end

endmodule
