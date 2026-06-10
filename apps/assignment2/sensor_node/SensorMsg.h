#ifndef SENSOR_MSG_H
#define SENSOR_MSG_H

enum {
    AM_SENSOR_MSG = 10,
};

typedef nx_struct sensor_msg {
    nx_uint16_t node_id;
    nx_uint16_t seq;
    nx_uint16_t temp_x10;
    nx_uint16_t batt_mv;
} sensor_msg_t;

#endif