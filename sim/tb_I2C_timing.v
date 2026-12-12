`timescale 1ns / 1ps

module tb_I2C_write;

    //==========================================================
    // DUT INPUT
    //==========================================================

    reg        clk;
    reg        rst_n;

    reg [7:0]  tx_data;
    reg        read_ack;
    reg [1:0]  cmd;
    reg        cmd_valid;


    //==========================================================
    // DUT OUTPUT
    //==========================================================

    wire       scl_drive_low;
    wire       sda_drive_low;

    wire       ack_error;
    wire       done;
    wire       busy;

    wire [7:0] rx_data;
    wire [2:0] counter_bit;


    //==========================================================
    // I2C TIMING
    //==========================================================

    wire phase_done;


    //==========================================================
    // I2C BUS
    //==========================================================

    tri scl;
    tri sda;

    wire scl_in;
    wire sda_in;

    // Fake slave ACK
    reg slave_ack;


    //==========================================================
    // CLOCK 27 MHz
    //==========================================================

    initial begin
        clk = 1'b0;

        forever
            #18.518 clk = ~clk;
    end


    //==========================================================
    // I2C TIMING MODULE
    //
    // 27 MHz
    // 135 clocks = 5 us
    // 2 phases = 10 us
    // SCL = 100 kHz
    //==========================================================

    I2C_timing u_timing (
        .rst_n      (rst_n),
        .clk        (clk),
        .phase_done (phase_done)
    );


    //==========================================================
    // SCL OPEN-DRAIN BUS
    //==========================================================

    assign scl = scl_drive_low ? 1'b0 : 1'bz;

    assign scl_in = scl;

    pullup(scl);


    //==========================================================
    // SDA OPEN-DRAIN BUS
    //==========================================================
    //
    // Master:
    //     sda_drive_low = 1 -> pull SDA LOW
    //
    // Slave:
    //     slave_ack = 1 -> pull SDA LOW
    //
    // Both release:
    //     SDA = Z
    //     pull-up -> SDA = HIGH
    //==========================================================

    assign sda = (sda_drive_low | slave_ack)
               ? 1'b0
               : 1'bz;

    assign sda_in = sda;

    pullup(sda);


    //==========================================================
    // I2C CONTROLLER
    //==========================================================

    I2C_controller uut (

        .clk            (clk),
        .rst_n          (rst_n),

        .tx_data        (tx_data),
        .read_ack       (read_ack),
        .phase_done     (phase_done),
        .sda_in         (sda_in),

        .cmd            (cmd),
        .cmd_valid      (cmd_valid),

        .scl_drive_low  (scl_drive_low),
        .sda_drive_low  (sda_drive_low),

        .ack_error      (ack_error),
        .done           (done),
        .busy           (busy),

        .rx_data        (rx_data),
        .counter_bit    (counter_bit)

    );


    //==========================================================
    // FAKE SLAVE
    //==========================================================

    reg [3:0] slave_count;


    //==========================================================
    // INITIAL SLAVE STATE
    //==========================================================

    initial begin
        slave_ack   = 1'b0;
        slave_count = 4'd0;
    end


    //==========================================================
    // COUNT DATA BITS
    //
    // Slave samples DATA at rising edge of SCL.
    //
    // 8 rising edges = 8 data bits.
    //==========================================================

    always @(posedge scl) begin

        if (busy) begin

            if (slave_count < 4'd8)
                slave_count <= slave_count + 1'b1;

        end

    end


    //==========================================================
    // SLAVE ACK
    //
    // After the 8th DATA bit, SCL falls.
    // Slave pulls SDA LOW during ACK clock.
    //==========================================================

    always @(negedge scl) begin

        if (slave_count == 4'd8)
            slave_ack <= 1'b1;

    end


    //==========================================================
    // RELEASE ACK
    //==========================================================

    always @(posedge done) begin

        slave_ack   <= 1'b0;
        slave_count <= 4'd0;

    end


    //==========================================================
    // TEST
    //==========================================================

    initial begin

        //======================================================
        // INITIAL
        //======================================================

        rst_n     = 1'b0;

        tx_data   = 8'b0000_0000;

        read_ack  = 1'b0;

        cmd       = 2'b00;
        cmd_valid = 1'b0;


        //======================================================
        // RESET
        //======================================================

        #100;

        rst_n = 1'b1;


        //======================================================
        // START
        //======================================================

        @(posedge clk);

        cmd       <= 2'b00;
        cmd_valid <= 1'b1;

        @(posedge clk);

        cmd_valid <= 1'b0;

        wait(done);


        //======================================================
        // WRITE
        //======================================================

        tx_data = 8'b1010_0101;

        @(posedge clk);

        cmd       <= 2'b01;
        cmd_valid <= 1'b1;

        @(posedge clk);

        cmd_valid <= 1'b0;

        wait(done);


        //======================================================
        // STOP
        //======================================================

        @(posedge clk);

        cmd       <= 2'b11;
        cmd_valid <= 1'b1;

        @(posedge clk);

        cmd_valid <= 1'b0;

        wait(done);


        //======================================================
        // END
        //======================================================

        #100;

        $finish;

    end

endmodule