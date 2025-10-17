// ---------------------------------------------------------------
// Blinking LED Core (4 channels, interval in milliseconds)
// Default clk = 100 MHz, generates 1 kHz (1 ms) tick
// ---------------------------------------------------------------
module chu_blinking_led #(
  parameter int CLK_FREQ_HZ = 100_000_000  // 100 MHz
)(
  input  logic        clk,
  input  logic        reset,

  // MMIO bus (use addr[3:2] to select 4 registers)
  input  logic        mmio_cs,         // chip select for this slot
  input  logic        mmio_wr,         // write enable (1=write)
  input  logic [3:0]  mmio_addr,       // use [3:2]
  input  logic [31:0] mmio_wr_data,
  output logic [31:0] mmio_rd_data,

  // 4-bit LED outputs
  output logic [3:0]  led_out
);

  // ---- 1 kHz tick (1 ms) ----
  localparam int CYCLES_PER_MS = CLK_FREQ_HZ/1000;
  logic [$clog2(CYCLES_PER_MS)-1:0] ms_div;
  logic ms_tick;

  always_ff @(posedge clk or posedge reset) begin
    if (reset) begin
      ms_div  <= '0;
      ms_tick <= 1'b0;
    end else begin
      if (ms_div == CYCLES_PER_MS-1) begin
        ms_div  <= '0;
        ms_tick <= 1'b1;
      end else begin
        ms_div  <= ms_div + 1'b1;
        ms_tick <= 1'b0;
      end
    end
  end

  // ---- 4 interval registers (16-bit, unit = ms) ----
  logic [15:0] interval_ms [3:0];
  localparam logic [15:0] DFLT [3:0] = '{16'd200, 16'd500, 16'd1000, 16'd1500};

  // write registers
  always_ff @(posedge clk or posedge reset) begin
    if (reset) begin
      interval_ms[0] <= DFLT[0];
      interval_ms[1] <= DFLT[1];
      interval_ms[2] <= DFLT[2];
      interval_ms[3] <= DFLT[3];
    end else if (mmio_cs && mmio_wr) begin
      unique case (mmio_addr[3:2])
        2'd0: interval_ms[0] <= mmio_wr_data[15:0];
        2'd1: interval_ms[1] <= mmio_wr_data[15:0];
        2'd2: interval_ms[2] <= mmio_wr_data[15:0];
        2'd3: interval_ms[3] <= mmio_wr_data[15:0];
        default: /* no-op */;
      endcase
    end
  end

  // readback
  always_comb begin
    unique case (mmio_addr[3:2])
      2'd0: mmio_rd_data = {16'h0000, interval_ms[0]};
      2'd1: mmio_rd_data = {16'h0000, interval_ms[1]};
      2'd2: mmio_rd_data = {16'h0000, interval_ms[2]};
      2'd3: mmio_rd_data = {16'h0000, interval_ms[3]};
      default: mmio_rd_data = 32'h0000_0000;
    endcase
  end

  // ---- per-channel ms counter + toggle ----
  logic [15:0] ms_cnt [3:0];
  logic [3:0]  led_q;

  genvar i;
  generate
    for (i = 0; i < 4; i++) begin : G_LED
      always_ff @(posedge clk or posedge reset) begin
        if (reset) begin
          ms_cnt[i] <= 16'd0;
          led_q[i]  <= 1'b0;
        end else if (ms_tick) begin
          if (interval_ms[i] == 16'd0) begin
            ms_cnt[i] <= 16'd0;
            led_q[i]  <= 1'b0;         // 0 = off
          end else if (ms_cnt[i] >= interval_ms[i]-1) begin
            ms_cnt[i] <= 16'd0;
            led_q[i]  <= ~led_q[i];
          end else begin
            ms_cnt[i] <= ms_cnt[i] + 16'd1;
          end
        end
      end
    end
  endgenerate

  assign led_out = led_q;

endmodule
