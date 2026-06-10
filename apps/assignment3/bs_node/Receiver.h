#ifndef RECEIVER_H
#define RECEIVER_H

enum {
    AM_TEST_PAYLOAD = 6, 
    AM_SERIAL_REPORT = 7, // 시리얼 출력 전용 ID
};

nx_struct test_payload {
    nx_uint16_t seqno;
};

// PC로 보낼 데이터 구조 (4바이트)
nx_struct serial_report {
    nx_uint16_t seqno;
    nx_int8_t rssi;
    nx_uint8_t lqi;
};

#endif