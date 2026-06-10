#ifndef SENDER_H
#define SENDER_H

enum {
    AM_TEST_PAYLOAD = 6, 
};

nx_struct test_payload {
    nx_uint16_t seqno;
};

#endif