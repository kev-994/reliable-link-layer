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

    typedef enum logic [2:0] {
        FILL,
        TYPE,
        SEQ,
        CREDIT,
        LEN,
        PAYLOAD
    } state_t;
    
    state_t state, next_state;

    logic s_fire, m_fire;
    assign s_fire = s_ready && s_valid;
    assign m_fire = m_ready && m_valid;

    always_ff @(posedge clk) begin
        if (rst) begin
            state <= FILL;
        end else begin
            state <= next_state;
        end
    end

    // STATE TRANSITION LOGIC

    always_comb begin
        next_state = state;

        case (state)
            FILL:    next_state = s_fire && s_last && !oversized? TYPE : FILL;
            TYPE:    next_state = m_fire ? SEQ : TYPE; 
            SEQ:     next_state = m_fire ? CREDIT : SEQ; 
            CREDIT:  next_state = m_fire ? LEN : CREDIT; 
            LEN:     next_state = m_fire ? PAYLOAD : LEN;
            PAYLOAD: next_state = m_fire && (rd_cnt + 7'd1 == len) ? FILL : PAYLOAD;
            default: next_state = FILL;
        endcase
    end

    // DRIVE SIGNALS

    assign s_ready = (state == FILL);
    assign m_valid = (state == TYPE || state == SEQ || state == CREDIT ||
                      state == LEN  || state == PAYLOAD);
    assign m_sof   = (state == TYPE);
    assign m_eof   = 1'b0;

    always_comb begin
        m_data = '0;

        case (state)
            TYPE:    m_data = 8'h01;
            SEQ:     m_data = seq_q;
            CREDIT:  m_data = '0;
            LEN:     m_data = {1'b0, len};
            PAYLOAD: m_data = buffer[rd_cnt[5:0]];
            default: ;
        endcase
    end

    // DEAL WITH PAYLOAD, DATA FROM BUFFER

    logic [6:0] rd_cnt; // doesn't need to be 8 bits as packets bigger than 64 bytes are discarded

    always_ff @(posedge clk) begin
        if (state == PAYLOAD) begin
            if (m_fire) begin
                rd_cnt <= rd_cnt + 7'd1;
            end 
        end else begin
            rd_cnt <= '0;
        end
    end

    // FILL FRAME TO BE SENT

    logic [7:0] buffer [0:63];
    logic [6:0] wr_cnt; // 7 bits to count to 64
    logic [6:0] len;
    logic [7:0] seq_q;
    logic       oversized;

    always_ff @(posedge clk) begin
        if (s_fire) buffer[wr_cnt[5:0]] <= s_data;
    end

    assign oversized = wr_cnt[6]; // packet is bigger than 64 bytes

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
                if (!oversized) begin
                    wr_cnt <= 7'd1; 
                end
            end
        end
    end

endmodule
