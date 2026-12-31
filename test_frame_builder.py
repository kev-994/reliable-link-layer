import cocotb
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, RisingEdge

async def reset(dut):
    dut.rst.value     = 1
    dut.s_valid.value = 0
    dut.m_ready.value = 0
    dut.s_last.value  = 0
    dut.s_data.value  = 0
    dut.seq.value     = 0
    
    for _ in range(3):
        await RisingEdge(dut.clk)
    
    await FallingEdge(dut.clk)
    dut.rst.value = 0

async def send_packet(dut, data, seq):
    for i, byte in enumerate(data):
        dut.s_data.value  = byte
        dut.s_valid.value = 1
        dut.seq.value     = seq
        
        dut.s_last.value = (i == len(data) - 1)
            
        assert dut.s_ready.value

        await RisingEdge(dut.clk)  # the byte transfers here
        await FallingEdge(dut.clk) # now safe to change inputs
    
    dut.s_valid.value = 0

@cocotb.test()
async def test_frame_builder(dut):
    cocotb.start_soon(Clock(dut.clk, 10, 'ns').start())
    await reset(dut)

    for n in [64, 1, 65, 2, 200, 3, 300, 4]:
        data = [(i + n) % 256 for i in range(n)]

        await send_packet(dut, data, n % 256)

        if n <= 64:
            assert dut.len.value == n
        assert dut.seq_q.value == n % 256
        assert dut.wr_cnt.value == 0
        
        if n <= 64:
            for i in range(n):
                    assert (dut.buffer[i].value == data[i])

        if n > 64: # these packets should be discarded
            for _ in range (3): 
                assert dut.m_valid.value == 0
                assert dut.s_ready.value

                await FallingEdge(dut.clk)
            continue

        for i, byte in enumerate([1, n, 0, n]): # expected bytes being sent
            dut.m_ready.value = 0

            for _ in range(3): # backpressure handling, also repeated below
                assert dut.m_valid.value
                assert dut.m_data.value == byte
                assert dut.m_sof.value == (i == 0)

                await FallingEdge(dut.clk)

            dut.m_ready.value = 1

            assert dut.m_valid.value
            assert dut.m_data.value == byte
            assert dut.m_sof.value == (i == 0)

            await FallingEdge(dut.clk)

        for i in range(len(data)): # payload data should match data loaded to buffer
            dut.m_ready.value = 0
            
            for _ in range(3):
                assert dut.m_valid.value
                assert dut.m_data.value == data[i]

                await FallingEdge(dut.clk)

            dut.m_ready.value = 1

            assert dut.m_data.value == data[i]
            assert dut.m_valid.value

            await FallingEdge(dut.clk)


        # now should be back in FILL
        assert dut.s_ready.value
        assert dut.m_valid.value == 0
                
        
    

