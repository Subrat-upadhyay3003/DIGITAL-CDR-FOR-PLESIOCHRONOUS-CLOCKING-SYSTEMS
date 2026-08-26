module negselbuffer (
    input  logic       sel,
    input  logic       data_clk,
    input  logic       rst,
    output logic       sel_d
);

    logic delay1, delay2;

    always_ff @(posedge data_clk or negedge rst) begin
        if (!rst) begin
            delay1 <= 1'b0;
            delay2 <= 1'b0;
        end
        else begin
            delay1 <= sel;
            delay2 <= delay1;
        end
    end

    assign sel_d = delay2;

endmodule

module nphases (
    input  logic        MasterClk,
    input  logic        Rst,
    output logic [15:0] NPhases
);

    always_ff @(posedge MasterClk or negedge Rst) begin
        if (!Rst) begin
            NPhases[0]  <= 1'b0;
            NPhases[2]  <= 1'b0;
            NPhases[4]  <= 1'b0;
            NPhases[6]  <= 1'b0;
            NPhases[8]  <= 1'b0;
            NPhases[10] <= 1'b0;
            NPhases[12] <= 1'b0;
            NPhases[14] <= 1'b0;
        end
        else begin
            NPhases[0]  <= 1'b1;
            NPhases[2]  <= NPhases[1];
            NPhases[4]  <= NPhases[3];
            NPhases[6]  <= NPhases[5];
            NPhases[8]  <= NPhases[7];
            NPhases[10] <= NPhases[9];
            NPhases[12] <= NPhases[11];
            NPhases[14] <= NPhases[13];
        end
    end

    always_ff @(negedge MasterClk or negedge Rst) begin
        if (!Rst) begin
            NPhases[1]  <= 1'b0;
            NPhases[3]  <= 1'b0;
            NPhases[5]  <= 1'b0;
            NPhases[7]  <= 1'b0;
            NPhases[9]  <= 1'b0;
            NPhases[11] <= 1'b0;
            NPhases[13] <= 1'b0;
            NPhases[15] <= 1'b0;
        end
        else begin
            NPhases[1]  <= NPhases[0];
            NPhases[3]  <= NPhases[2];
            NPhases[5]  <= NPhases[4];
            NPhases[7]  <= NPhases[6];
            NPhases[9]  <= NPhases[8];
            NPhases[11] <= NPhases[10];
            NPhases[13] <= NPhases[12];
            NPhases[15] <= NPhases[14];
        end
    end

endmodule

module clocksel (
    input  logic [15:0] NPhases,
    input  logic [3:0]  Sel_d,

    output logic        WindowClk,
    output logic [15:0] NPhasesSamp
);

    always_comb begin

        WindowClk = NPhases[Sel_d];

        // Sampling phases
        NPhasesSamp = NPhases;

    end

endmodule


module dualedgeff (
    input  logic        DataIn,
    input  logic [15:0] NPhasesSamp,
    input  logic        MasterClk,
    input  logic        Rst,
    output logic [9:0]  Samples
);

    integer i;

    always_ff @(posedge MasterClk or negedge Rst) begin
        if (!Rst) begin
            Samples <= 10'b0;
        end
        else begin
            for (i = 0; i < 10; i = i + 1) begin
                if (NPhasesSamp[i])
                    Samples[i] <= DataIn;
            end
        end
    end

endmodule



module digicorrelator (
    input  logic [9:0] d,
    output logic [4:0] sum,
    output logic       updown
);

    logic [2:0] l_b;
    logic [2:0] m_b;

    always_comb begin

        sum = d[0] + d[1] + d[2] + d[3] + d[4] +
              d[5] + d[6] + d[7] + d[8] + d[9];

        l_b = d[0] + d[1] + d[2] + d[3] + d[4];

        m_b = d[5] + d[6] + d[7] + d[8] + d[9];

        if (m_b > l_b)
            updown = 1'b1;
        else
            updown = 1'b0;

    end

endmodule


module clk2xgen (
    input  logic clk1x,
    input  logic resclk,
    input  logic res,
    output logic clk2x
);

    always_ff @(posedge clk1x or negedge res) begin

        if (!res)
            clk2x <= 1'b0;

        else
            clk2x <= ~clk2x;

    end

endmodule


module MotherControl (
    input  logic        DataClk,
    input  logic        rst,

    input  logic [4:0]  Sum,
    input  logic        UpDown,

    output logic signed [3:0] Sel,
    output logic        DataOut,
    output logic        Lock
);

    typedef enum logic [1:0] {
        WAIT_EDGE = 2'b00,
        TRACK_1   = 2'b01,
        TRACK_0   = 2'b10,
        ACQ       = 2'b11
    } state_t;

    state_t state, next_state;

    always_ff @(posedge DataClk or negedge rst) begin
        if (!rst)
            state <= WAIT_EDGE;
        else
            state <= next_state;
    end

    always_comb begin

        // Defaults
        next_state = state;
        Sel        = 4'sd0;
        DataOut    = 1'b0;
        Lock       = 1'b0;

        case (state)

            WAIT_EDGE: begin

                case (Sum)

                    5'd0, 5'd1: begin
                        Sel        = 4'sd0;
                        DataOut    = 1'b0;
                        Lock       = 1'b0;
                        next_state = TRACK_0;
                    end

                    5'd2: begin
                        if (!UpDown)
                            Sel = -4'sd2;
                        else
                            Sel = 4'sd2;

                        next_state = ACQ;
                    end

                    5'd3: begin
                        if (!UpDown)
                            Sel = -4'sd3;
                        else
                            Sel = 4'sd3;

                        next_state = ACQ;
                    end

                    5'd4: begin
                        Sel        = 4'sd4;
                        next_state = ACQ;
                    end

                    5'd5: begin
                        if (!UpDown)
                            Sel = 4'sd3;
                        else
                            Sel = -4'sd3;

                        DataOut    = 1'b1;
                        Lock       = 1'b1;
                        next_state = ACQ;
                    end

                    5'd6: begin
                        if (!UpDown)
                            Sel = 4'sd2;
                        else
                            Sel = -4'sd2;

                        next_state = ACQ;
                    end

                    default: begin
                        Sel        = 4'sd0;
                        DataOut    = 1'b0;
                        Lock       = 1'b0;
                        next_state = TRACK_1;
                    end

                endcase
            end

            TRACK_1: begin

                if (Sum <= 5'd1) begin
                    Sel        = 4'sd0;
                    DataOut    = 1'b0;
                    Lock       = 1'b1;
                    next_state = ACQ;
                end

                else if (Sum == 5'd5) begin
                    if (!UpDown)
                        Sel = 4'sd3;
                    else
                        Sel = -4'sd3;

                    DataOut    = 1'b1;
                    Lock       = 1'b1;
                    next_state = ACQ;
                end

                else begin
                    if (!UpDown)
                        Sel = -4'sd2;
                    else
                        Sel = 4'sd2;

                    next_state = ACQ;
                end
            end

            TRACK_0: begin

                if (Sum <= 5'd1) begin
                    Sel        = 4'sd0;
                    DataOut    = 1'b0;
                    Lock       = 1'b1;
                    next_state = TRACK_0;
                end

                else if (Sum == 5'd5) begin
                    if (!UpDown)
                        Sel = 4'sd3;
                    else
                        Sel = -4'sd3;

                    DataOut    = 1'b1;
                    Lock       = 1'b1;
                    next_state = ACQ;
                end

                else begin
                    if (!UpDown)
                        Sel = -4'sd2;
                    else
                        Sel = 4'sd2;

                    next_state = ACQ;
                end
            end

            ACQ: begin

                if (Sum <= 5'd1) begin
                    Sel        = 4'sd0;
                    DataOut    = 1'b0;
                    Lock       = 1'b1;
                    next_state = ACQ;
                end

                else if (Sum == 5'd5) begin
                    if (!UpDown)
                        Sel = 4'sd3;
                    else
                        Sel = -4'sd3;

                    DataOut    = 1'b1;
                    Lock       = 1'b1;
                    next_state = ACQ;
                end

                else begin
                    if (!UpDown)
                        Sel = -4'sd2;
                    else
                        Sel = 4'sd2;

                    next_state = ACQ;
                end
            end

            default: begin
                next_state = WAIT_EDGE;
            end

        endcase
    end

endmodule


module cdr_top (
    input  logic        DataIn,
    input  logic        MasterClk,
    input  logic        Rst,

    output logic        DataOut,
    output logic        DataClk,
    output logic        Lock,
    output logic [3:0]  Sel
);

    logic [15:0] NPhases;
    logic        WindowClk;
    logic [15:0] NPhasesSamp;

    logic [9:0] Samples;

    logic [4:0] Sum;
    logic       UpDown;

    logic [3:0] Sel_d;


    //========================================================
    // 16-phase generator
    //========================================================

    nphases u_nphases (
        .MasterClk (MasterClk),
        .Rst       (Rst),
        .NPhases   (NPhases)
    );


    //========================================================
    // Clock selector
    //========================================================

    clocksel u_clocksel (
        .NPhases     (NPhases),
        .Sel_d       (Sel_d),
        .WindowClk   (WindowClk),
        .NPhasesSamp (NPhasesSamp)
    );


    //========================================================
    // Dual-edge sampler
    //========================================================

    dualedgeff u_dualedgeff (
        .DataIn      (DataIn),
        .NPhasesSamp (NPhasesSamp),
        .MasterClk   (MasterClk),
        .Rst         (Rst),
        .Samples     (Samples)
    );


    //========================================================
    // Digital correlator
    //========================================================

    digicorrelator u_digicorrelator (
        .d      (Samples),
        .sum    (Sum),
        .updown (UpDown)
    );


    //========================================================
    // Mother controller
    //========================================================

    MotherControl u_mothercontrol (
        .DataClk (DataClk),
        .rst     (Rst),
        .Sum     (Sum),
        .UpDown  (UpDown),

        .Sel     (Sel),
        .DataOut (DataOut),
        .Lock    (Lock)
    );


    //========================================================
    // Selection delay
    //========================================================

    // Sel is 4-bit, therefore the original negselbuffer
    // cannot be used directly.
    //
    // Two flip-flops are used for the 4-bit selection.

    logic [3:0] Sel_delay1;
    logic [3:0] Sel_delay2;

    always_ff @(posedge DataClk or negedge Rst) begin

        if (!Rst) begin
            Sel_delay1 <= 4'd0;
            Sel_delay2 <= 4'd0;
        end

        else begin
            Sel_delay1 <= Sel;
            Sel_delay2 <= Sel_delay1;
        end

    end

    assign Sel_d = Sel_delay2;


    //========================================================
    // Data clock generation
    //========================================================

    clk2xgen u_clk2xgen (
        .clk1x  (WindowClk),
        .resclk (MasterClk),
        .res    (Rst),
        .clk2x  (DataClk)
    );

endmodule