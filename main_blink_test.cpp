/*****************************************************************//**
 * @file main_blink_test.cpp
 * @brief Test Blinking-LED core (slot 4) + switches + UART
 *********************************************************************/
#include "chu_init.h"
#include "chu_io_map.h"
#include "gpio_cores.h"
#include "blink_core.h"

// SW 在 slot 3；Blink 在 slot 4
GpiCore   sw(get_slot_addr(BRIDGE_BASE, S3_SW));
BlinkCore blink(get_slot_addr(BRIDGE_BASE, S4_BLINK));

static void uart_banner_once() {
  static int shown = 0;
  if (!shown) {
    uart.disp("Blinking-LED core demo (slot 4)\n\r");
    shown = 1;
  }
}

int main() {
  uart_banner_once();

  // 初始间隔：四路不同
  blink.set_interval(0, 200);
  blink.set_interval(1, 500);
  blink.set_interval(2, 1000);
  blink.set_interval(3, 1500);

  // 主循环：用 SW[3:0] 动态调 LED0 的间隔（0 当 1）
  while (1) {
    uint32_t s = sw.read() & 0xF;
    uint16_t led0_ms = (uint16_t)((s ? s : 1) * 100);
    blink.set_interval(0, led0_ms);

    uart.disp("SW=");
    uart.disp((int)s);
    uart.disp("  LED0(ms)=");
    uart.disp((int)led0_ms);
    uart.disp("  t(ms)=");
    uart.disp((int)now_ms());
    uart.disp("\n\r");

    sleep_ms(250);
  }
}
