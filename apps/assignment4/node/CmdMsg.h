#ifndef CMD_MSG_H
#define CMD_MSG_H

// Part-1 commands
enum {
  CMD_GET_LED      = 1,
  CMD_SET_LED      = 2,
  CMD_GET_VOLTAGE  = 3,
  CMD_GET_TEMP     = 4,
  CMD_GET_CHANNEL  = 5,
  CMD_GET_TXPOWER  = 6,
};

enum {
  CMD_PORT = 7000,   // node-side UDP command server port
};

// PC -> node
nx_struct cmd_msg {
  nx_uint8_t cmd;   // one of CMD_*
  nx_uint8_t arg;   // used by set-led (0~7)
};

// node -> PC
nx_struct resp_msg {
  nx_uint16_t node_id;
  nx_uint8_t  cmd;    // echoed command
  nx_uint16_t value;  // raw value (PC converts voltage/temp)
};

#endif
