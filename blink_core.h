#pragma once
#include <stdint.h>
#include "chu_io_rw.h"

/**
 * Blinking-LED core (slot 4)
 * Word offsets (32-bit access):
 *   0x00: LED0 interval (lower 16-bit, unit: ms; 0 = off)
 *   0x04: LED1 interval
 *   0x08: LED2 interval
 *   0x0C: LED3 interval
 */
class BlinkCore {
public:
  explicit BlinkCore(uint32_t base): base_(base) {}

  inline void set_interval(int led, uint16_t ms) {
    io_write(base_, (uint32_t)led, (uint32_t)ms);
  }
  inline uint16_t get_interval(int led) const {
    return (uint16_t)io_read(base_, (uint32_t)led);
  }

private:
  uint32_t base_;
};
