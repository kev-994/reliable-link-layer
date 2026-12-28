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
            
        assert (dut.s_ready.value) 

        await RisingEdge(dut.clk)  # the byte transfers here
        await FallingEdge(dut.clk) # now safe to change inputs
    
    dut.s_valid.value = 0

@cocotb.test()
async def test_length(dut):
    cocotb.start_soon(Clock(dut.clk, 10, 'ns').start())
    await reset(dut)

    for n in [1, 3, 64]:
        data = [(i + n) % 256 for i in range(n)]

        await send_packet(dut, data, n)

        assert (dut.len.value == n)
        assert (dut.seq_q.value == n)
        assert (dut.wr_cnt.value == 0)
        for i in range(n):
            assert (dut.buffer[i].value == data[i])

        await FallingEdge(dut.clk)
        
    

