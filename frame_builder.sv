module frame_builder (
    input  logic       clk,
    input  logic       rst,

    input  logic [7:0] s_data,
    input  logic       s_valid,
    output logic       s_ready,
    input  logic       s_last,
    input  logic [7:0] seq,

    output logic [7:0] m_data,
    output logic       m_valid,
    input  logic       m_ready,
    output logic       m_sof,
    output logic       m_eof
);

    typedef enum logic {FILL, SEND} state_t;
    state_t state, next_state;

    logic s_fire;
    assign s_fire = s_ready && s_valid;

    always_ff @(posedge clk) begin
        if (rst) begin
            state <= FILL;
        end else begin
            state <= next_state;
        end
    end

    always_comb begin
        next_state = state;

        case (state)
            FILL: next_state = s_fire && s_last? SEND : FILL;
            SEND: next_state = FILL; // temp stub
        endcase
    end

    assign s_ready = (state == FILL);
    assign m_data  = '0;
    assign m_valid = 1'b0;
    assign m_sof   = 1'b0;
    assign m_eof   = 1'b0; 

    logic [7:0] buffer [0:63];
    logic [6:0] wr_cnt; // 7 bits to count to 64
    logic [6:0] len;
    logic [7:0] seq_q;

    always_ff @(posedge clk) begin
        if (s_fire) buffer[wr_cnt[5:0]] <= s_data;
    end

    always_ff @(posedge clk) begin
        if (rst) begin
            wr_cnt   <= '0;
            len      <= '0;
            seq_q    <= '0;
        end else if (s_fire) begin
            if (s_last) begin
                len    <= wr_cnt + 7'd1;
                seq_q  <= seq; 
                wr_cnt <= '0;
            end else begin
                wr_cnt <= wr_cnt + 7'd1;
            end
        end
    end

endmodule