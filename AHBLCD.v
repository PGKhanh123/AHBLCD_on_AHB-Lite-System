module AHBLCD (
    input  wire        HCLK,
    input  wire        HRESETn,
    input  wire [31:0] HADDR,
    input  wire [1:0]  HTRANS,
    input  wire [31:0] HWDATA,
    input  wire        HWRITE,
    input  wire        HSEL,
    input  wire        HREADY,
    output wire        HREADYOUT,
    output wire [31:0] HRDATA,

    output reg         LCD_RS,
    output reg         LCD_RW,
    output reg         LCD_E,
    output reg [3:0]   LCD_D
);

    localparam [7:0] LCD_CMD_ADDR    = 8'h00;
    localparam [7:0] LCD_DATA_ADDR   = 8'h04;
    localparam [7:0] LCD_STATUS_ADDR = 8'h08;
    localparam [7:0] LCD_DELAY       = 8'd50;

    assign HREADYOUT = 1'b1;

    reg [31:0] last_HADDR;
    reg [1:0]  last_HTRANS;
    reg        last_HWRITE;
    reg        last_HSEL;

    always @(posedge HCLK)
        if (HREADY) begin
            last_HADDR  <= HADDR;
            last_HTRANS <= HTRANS;
            last_HWRITE <= HWRITE;
            last_HSEL   <= HSEL;
        end

    reg [7:0] delay_cnt;
    reg [7:0] data_latch;
    reg       is_data;

    reg [2:0] state;
    localparam IDLE    = 3'd0;
    localparam SET_UP = 3'd1;
    localparam HIGH_NIB    = 3'd2;
    localparam HIGH_HOLD  = 3'd3;
    localparam LOW_NIB     = 3'd4;
    localparam LOW_HOLD  = 3'd5;

    always @(posedge HCLK or negedge HRESETn) begin
        if (!HRESETn) begin
            state     <= IDLE;
            delay_cnt <= 0;
            LCD_RS    <= 0;
            LCD_RW    <= 0;
            LCD_E     <= 0;
            LCD_D     <= 0;
        end else begin
            case (state)

            IDLE: begin
                LCD_E <= 1'b0;
                if (last_HSEL && last_HWRITE && last_HTRANS[1]) begin
                    case (last_HADDR[7:0])
                        LCD_CMD_ADDR: begin
                            data_latch <= HWDATA[7:0];
                            is_data    <= 1'b0;
                            delay_cnt  <= LCD_DELAY;
                            state      <= SET_UP;
                        end
                        LCD_DATA_ADDR: begin
                            data_latch <= HWDATA[7:0];
                            is_data    <= 1'b1;
                            delay_cnt  <= LCD_DELAY;
                            state      <= SET_UP;
                        end
                    endcase
                end
            end

            SET_UP:
                if (delay_cnt != 0)
                    delay_cnt <= delay_cnt - 1;
                else begin
                    LCD_RS    <= is_data;
                    LCD_RW    <= 1'b0;
                    delay_cnt <= LCD_DELAY;
                    state     <= HIGH_NIB;
                end

            HIGH_NIB:
                if (delay_cnt != 0)
                    delay_cnt <= delay_cnt - 1;
                else begin
                    LCD_D     <= data_latch[7:4];
                    LCD_E     <= 1'b1;
                    delay_cnt <= LCD_DELAY;
                    state     <= HIGH_HOLD;
                end

            HIGH_HOLD:
                if (delay_cnt != 0)
                    delay_cnt <= delay_cnt - 1;
                else begin
                    LCD_E     <= 1'b0;
                    delay_cnt <= LCD_DELAY;
                    state     <= LOW_NIB;
                end

            LOW_NIB:
                if (delay_cnt != 0)
                    delay_cnt <= delay_cnt - 1;
                else begin
                    LCD_D     <= data_latch[3:0];
                    LCD_E     <= 1'b1;
                    delay_cnt <= LCD_DELAY;
                    state     <= LOW_HOLD;
                end

            LOW_HOLD:
                if (delay_cnt != 0)
                    delay_cnt <= delay_cnt - 1;
                else begin
                    LCD_E <= 1'b0;
                    state <= IDLE;
                end

            endcase
        end
    end

    reg [31:0] status_reg;
    always @(posedge HCLK or negedge HRESETn)
        if (!HRESETn)
            status_reg <= 32'h0;
        else
            status_reg <= {31'b0, (state != IDLE)};

    reg [31:0] hrdata_r;
    always @(*) begin
        hrdata_r = 32'h0;
        if (last_HSEL && !last_HWRITE)
            if (last_HADDR[7:0] == LCD_STATUS_ADDR)
                hrdata_r = status_reg;
    end

    assign HRDATA = hrdata_r;

endmodule
