`timescale 1ns / 1ps


//====================================================
// I2C Timing
// 27 MHz clock
// 100 kHz I2C
// 1/2 SCL period = 135 clocks
//====================================================

module I2C_timing (
    input  wire rst_n,
    input  wire clk,
    output reg  phase_done
);

    reg [7:0] counter;

    always @(posedge clk or negedge rst_n) begin

        if (~rst_n) begin
            counter    <= 8'd0;
            phase_done <= 1'b0;
        end

        else begin

            if (counter < 8'd134) begin

                counter    <= counter + 1'b1;
                phase_done <= 1'b0;

            end

            else begin

                counter    <= 8'd0;
                phase_done <= 1'b1;

            end

        end

    end

endmodule



//====================================================
// I2C SCL
// Open-drain
//====================================================

module I2C_SCL (
    input  wire scl_drive_low,
    output wire scl_in,
    inout  wire scl
);

    assign scl = scl_drive_low ? 1'b0 : 1'bz;

    assign scl_in = scl;

endmodule



//====================================================
// I2C SDA
// Open-drain
//====================================================

module I2C_SDA (
    input  wire sda_drive_low,
    output wire sda_in,
    inout  wire sda
);

    assign sda = sda_drive_low ? 1'b0 : 1'bz;

    assign sda_in = sda;

endmodule



//====================================================
// I2C Controller
//====================================================

module I2C_controller (

    input wire clk,
    input wire rst_n,

    input wire [7:0] tx_data,
    input wire       read_ack,
    input wire       phase_done,
    input wire       sda_in,
    input wire [1:0] cmd,
    input wire       cmd_valid,

    output reg       scl_drive_low,
    output reg       sda_drive_low,
    output reg       ack_error,
    output reg       done,
    output reg       busy,
    output reg [7:0] rx_data,
    output reg [2:0] counter_bit

);

    //================================================
    // Internal registers
    //================================================

    reg [7:0] tx_data_reg;
    reg [7:0] rx_data_reg;

    reg scl_phase;


    //================================================
    // Commands
    //================================================

    localparam cmd_start = 2'b00;
    localparam cmd_write = 2'b01;
    localparam cmd_read  = 2'b10;
    localparam cmd_stop  = 2'b11;


    //================================================
    // States
    //================================================

    reg [2:0] state;

    localparam state_idle       = 3'b000;
    localparam state_start      = 3'b001;
    localparam state_write      = 3'b010;
    localparam state_write_ack  = 3'b011;
    localparam state_stop       = 3'b100;
    localparam state_read       = 3'b101;
    localparam state_master_ack = 3'b110;
    localparam state_done       = 3'b111;


    //================================================
    // FSM
    //================================================

    always @(posedge clk or negedge rst_n) begin

        if (~rst_n) begin

            //================================================
            // Reset
            //================================================

            state         <= state_idle;

            scl_drive_low <= 1'b0;
            sda_drive_low <= 1'b0;

            ack_error     <= 1'b0;
            done          <= 1'b0;
            busy          <= 1'b0;

            rx_data       <= 8'd0;

            tx_data_reg   <= 8'd0;
            rx_data_reg   <= 8'd0;

            counter_bit   <= 3'd0;
            scl_phase     <= 1'b0;

        end

        else begin

            //================================================
            // done is one-clock pulse
            //================================================

            done <= 1'b0;


            //================================================
            // IDLE
            //================================================

            if (state == state_idle) begin

                busy <= 1'b0;

                if (cmd_valid) begin


                    //================================================
                    // START command
                    //================================================

                    if (cmd == cmd_start) begin

                        state         <= state_start;
                        busy          <= 1'b1;

                        scl_phase     <= 1'b0;

                        // START:
                        // SCL HIGH
                        // SDA LOW
                        scl_drive_low <= 1'b0;
                        sda_drive_low <= 1'b1;

                    end


                    //================================================
                    // WRITE command
                    //================================================

                    else if (cmd == cmd_write) begin

                        state         <= state_write;
                        busy          <= 1'b1;

                        tx_data_reg   <= tx_data;

                        counter_bit   <= 3'd7;
                        scl_phase     <= 1'b0;

                        // SCL starts LOW
                        scl_drive_low <= 1'b1;

                    end


                    //================================================
                    // READ command
                    //================================================

                    else if (cmd == cmd_read) begin

                        state         <= state_read;
                        busy          <= 1'b1;

                        rx_data_reg   <= 8'd0;

                        counter_bit   <= 3'd7;
                        scl_phase     <= 1'b0;

                        // Release SDA
                        sda_drive_low <= 1'b0;

                        // SCL LOW
                        scl_drive_low <= 1'b1;

                    end


                    //================================================
                    // STOP command
                    //================================================

                    else if (cmd == cmd_stop) begin

                        state         <= state_stop;
                        busy          <= 1'b1;

                        scl_phase     <= 1'b0;

                        // STOP starts with:
                        // SCL LOW
                        // SDA LOW
                        scl_drive_low <= 1'b1;
                        sda_drive_low <= 1'b1;

                    end

                end

            end


            //====================================================
            // START
            //====================================================

            else if (state == state_start) begin

                // SCL HIGH
                scl_drive_low <= 1'b0;

                // SDA LOW
                sda_drive_low <= 1'b1;

                if (phase_done) begin

                    state     <= state_done;
                    busy      <= 1'b0;
                    scl_phase <= 1'b0;

                end

            end


            //====================================================
            // WRITE
            //====================================================

            else if (state == state_write) begin


                //================================================
                // SCL LOW phase
                //================================================

                if (scl_phase == 1'b0) begin

                    // SCL LOW
                    scl_drive_low <= 1'b1;


                    // Send current bit
                    if (tx_data_reg[counter_bit] == 1'b0) begin

                        // Logic 0
                        // Pull SDA LOW
                        sda_drive_low <= 1'b1;

                    end

                    else begin

                        // Logic 1
                        // Release SDA
                        sda_drive_low <= 1'b0;

                    end


                    // LOW phase finished
                    if (phase_done) begin

                        scl_phase <= 1'b1;

                    end

                end


                //================================================
                // SCL HIGH phase
                //================================================

                else begin

                    // SCL HIGH
                    scl_drive_low <= 1'b0;


                    // SDA must remain unchanged
                    if (phase_done) begin


                        // Last bit
                        if (counter_bit == 3'd0) begin

                            state     <= state_write_ack;
                            scl_phase <= 1'b0;

                        end


                        // Next bit
                        else begin

                            counter_bit <= counter_bit - 1'b1;
                            scl_phase   <= 1'b0;

                        end

                    end

                end

            end


            //====================================================
            // WRITE ACK
            //====================================================

            else if (state == state_write_ack) begin

                // Release SDA
                // Slave controls ACK
                sda_drive_low <= 1'b0;


                //================================================
                // ACK SCL LOW phase
                //================================================

                if (scl_phase == 1'b0) begin

                    // SCL LOW
                    scl_drive_low <= 1'b1;

                    if (phase_done) begin

                        scl_phase <= 1'b1;

                    end

                end


                //================================================
                // ACK SCL HIGH phase
                //================================================

                else begin

                    // SCL HIGH
                    scl_drive_low <= 1'b0;

                    if (phase_done) begin


                        // SDA LOW = ACK
                        if (sda_in == 1'b0) begin

                            ack_error <= 1'b0;

                        end

                        else begin

                            // SDA HIGH = NACK
                            ack_error <= 1'b1;

                        end


                        state     <= state_idle;
                        scl_phase <= 1'b0;
                        busy      <= 1'b0;
                        done      <= 1'b1;

                    end

                end

            end


            //====================================================
            // READ
            //====================================================

            else if (state == state_read) begin

                // Slave controls SDA
                sda_drive_low <= 1'b0;


                //================================================
                // SCL LOW phase
                //================================================

                if (scl_phase == 1'b0) begin

                    // SCL LOW
                    scl_drive_low <= 1'b1;

                    // SDA released
                    sda_drive_low <= 1'b0;


                    if (phase_done) begin

                        scl_phase <= 1'b1;

                    end

                end


                //================================================
                // SCL HIGH phase
                //================================================

                else begin

                    // SCL HIGH
                    scl_drive_low <= 1'b0;

                    // SDA released
                    sda_drive_low <= 1'b0;


                    if (phase_done) begin

                        // Sample slave data
                        rx_data_reg[counter_bit] <= sda_in;


                        // Last bit
                        if (counter_bit == 3'd0) begin

                            state     <= state_master_ack;
                            scl_phase <= 1'b0;

                        end


                        // Next bit
                        else begin

                            counter_bit <= counter_bit - 1'b1;
                            scl_phase   <= 1'b0;

                        end

                    end

                end

            end


            //====================================================
            // MASTER ACK
            //====================================================

            else if (state == state_master_ack) begin


                //================================================
                // SCL LOW phase
                //================================================

                if (scl_phase == 1'b0) begin

                    // SCL LOW
                    scl_drive_low <= 1'b1;


                    // Master sends ACK / NACK
                    if (read_ack == 1'b1) begin

                        // ACK = SDA LOW
                        sda_drive_low <= 1'b1;

                    end

                    else begin

                        // NACK = SDA HIGH
                        // Release SDA
                        sda_drive_low <= 1'b0;

                    end


                    if (phase_done) begin

                        scl_phase <= 1'b1;

                    end

                end


                //================================================
                // SCL HIGH phase
                //================================================

                else begin

                    // SCL HIGH
                    scl_drive_low <= 1'b0;


                    if (phase_done) begin

                        // Release SDA after ACK/NACK
                        sda_drive_low <= 1'b0;


                        // Transfer received byte
                        rx_data <= rx_data_reg;


                        state     <= state_done;
                        scl_phase <= 1'b0;
                        busy      <= 1'b0;

                    end

                end

            end


            //====================================================
            // STOP
            //====================================================

            else if (state == state_stop) begin


                //================================================
                // STOP phase 0
                // SCL LOW
                // SDA LOW
                //================================================

                if (scl_phase == 1'b0) begin

                    scl_drive_low <= 1'b1;
                    sda_drive_low <= 1'b1;


                    if (phase_done) begin

                        scl_phase <= 1'b1;

                    end

                end


                //================================================
                // STOP phase 1
                // SCL HIGH
                // SDA HIGH
                //================================================

                else begin

                    // SCL HIGH
                    scl_drive_low <= 1'b0;

                    // SDA HIGH / released
                    sda_drive_low <= 1'b0;


                    if (phase_done) begin

                        state     <= state_done;
                        scl_phase <= 1'b0;
                        busy      <= 1'b0;

                    end

                end

            end


            //====================================================
            // DONE
            //====================================================

            else if (state == state_done) begin

                // One-clock DONE pulse
                done <= 1'b1;

                busy <= 1'b0;

                state <= state_idle;

            end

        end

    end

endmodule
