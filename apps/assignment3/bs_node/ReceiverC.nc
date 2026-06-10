#include "Timer.h"
#include "Receiver.h"

module ReceiverC {
    uses {
        interface Boot;
        interface SplitControl as AMControl;
        interface Receive;
        interface Timer<TMilli> as TimeoutTimer;
        interface CC2420Packet;
        interface Leds;
        
        interface SplitControl as SerialControl;
        interface AMSend as SerialSend;
        interface Packet as SerialPacket;
    }
}
implementation {
    #define MAX_PACKETS 200
    #define RECEIVE_TIMEOUT_MS 25000 // 25초 (UL 붙여서 경고 제거)

    typedef struct {
        uint16_t seqno;
        int8_t rssi;
        uint8_t lqi;
    } log_entry_t;

    log_entry_t log[MAX_PACKETS];
    uint16_t log_count = 0;
    
    message_t serial_pkt;
    uint16_t print_idx = 0;
    bool serial_busy = FALSE;
    bool is_printing = FALSE;

    task void sendSerialTask() {
        if (print_idx < log_count) {
            if (!serial_busy) {
                nx_struct serial_report* spkt = (nx_struct serial_report*)(call SerialPacket.getPayload(&serial_pkt, sizeof(nx_struct serial_report)));
                if (spkt != NULL) {
                    spkt->seqno = log[print_idx].seqno;
                    spkt->rssi = log[print_idx].rssi;
                    spkt->lqi = log[print_idx].lqi;

                    if (call SerialSend.send(AM_BROADCAST_ADDR, &serial_pkt, sizeof(nx_struct serial_report)) == SUCCESS) {
                        serial_busy = TRUE;
                        return;
                    }
                }
            }
            post sendSerialTask(); // 실패 시 재시도
        } else {
            // 모든 배열 전송 완료
            log_count = 0;
            is_printing = FALSE;
            call Leds.led2Toggle(); // Blue LED로 완료 알림
        }
    }

    event void SerialSend.sendDone(message_t* msg, error_t err) {
        if (msg == &serial_pkt) {
            serial_busy = FALSE;
            if (err == SUCCESS) {
                print_idx++; // 성공하면 다음 인덱스로
            }
            post sendSerialTask(); // 다음 패킷 전송
        }
    }

    event void Boot.booted() {
        call AMControl.start();
        call SerialControl.start();
    }

    event void AMControl.startDone(error_t err) { if (err != SUCCESS) call AMControl.start(); }
    event void AMControl.stopDone(error_t err) {}
    event void SerialControl.startDone(error_t err) { if (err != SUCCESS) call SerialControl.start(); }
    event void SerialControl.stopDone(error_t err) {}

    event message_t* Receive.receive(message_t* msg, void* payload, uint8_t len) {
        if (len == sizeof(nx_struct test_payload)) {
            nx_struct test_payload* pkt = (nx_struct test_payload*)payload;
            
            call Leds.led1Toggle(); // Green LED

            if (pkt->seqno == 0) {
                log_count = 0;
                call TimeoutTimer.stop();
                call TimeoutTimer.startOneShot(RECEIVE_TIMEOUT_MS);
            } else if (log_count == 0) {
                call TimeoutTimer.startOneShot(RECEIVE_TIMEOUT_MS);
            }

            if (log_count < MAX_PACKETS && !is_printing) {
                log[log_count].seqno = pkt->seqno;
                log[log_count].rssi = call CC2420Packet.getRssi(msg) - 45;
                log[log_count].lqi = call CC2420Packet.getLqi(msg);
                log_count++;
            }
            
            if (log_count >= MAX_PACKETS) {
                call TimeoutTimer.stop();
                if (!is_printing) {
                    is_printing = TRUE;
                    print_idx = 0;
                    post sendSerialTask(); 
                }
            }
        }
        return msg;
    }

    event void TimeoutTimer.fired() {
        if (log_count > 0 && !is_printing) {
            is_printing = TRUE;
            print_idx = 0;
            post sendSerialTask();
        }
    }
}