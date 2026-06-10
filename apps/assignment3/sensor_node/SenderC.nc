#include "Timer.h"
#include "Sender.h"

module SenderC {
    uses {
        interface Boot;
        interface SplitControl as AMControl;
        interface Packet;
        interface AMSend;
        interface Timer<TMilli> as SendTimer;  // T초(100ms) 간격 전송
        interface Timer<TMilli> as CycleTimer; // 1분(60초) 주기 반복
        interface Leds;
    }
}
implementation {
    message_t pkt;
    bool busy = FALSE;
    uint16_t seqno = 0;
    uint16_t pkt_count = 0;

    #define SEND_PERIOD_MS 100    // T = 100ms
    #define CYCLE_PERIOD_MS 30000 // 1분 사이클 = 60000ms
    #define MAX_PACKETS 200       // 사이클당 200개 전송

    // 송신 시작 함수 (중복 코드를 줄이기 위해 모듈화)
    void startNewCycle() {
        pkt_count = 0;
        seqno = 0; // ★ 수신부에서 새 사이클을 인식하도록 반드시 0으로 초기화
        call Leds.led0Toggle(); // Red LED: 새 사이클 시작 알림
        call SendTimer.startPeriodic(SEND_PERIOD_MS);
    }

    event void Boot.booted() {
        call AMControl.start();
    }

    event void AMControl.startDone(error_t err) {
        if (err == SUCCESS) {
            // 부팅 완료 즉시 1분(60초) 주기 타이머 가동
            call CycleTimer.startPeriodic(CYCLE_PERIOD_MS);
            
            // 첫 번째 200개 전송 즉시 시작
            startNewCycle();
        } else {
            call AMControl.start();
        }
    }

    event void AMControl.stopDone(error_t err) {}

    // 1분마다 호출됨
    event void CycleTimer.fired() {
        startNewCycle();
    }

    // 100ms마다 호출됨
    event void SendTimer.fired() {
        // 200개를 다 쐈으면 타이머 정지 (다음 1분 주기 대기)
        if (pkt_count >= MAX_PACKETS) {
            call SendTimer.stop();
            return;
        }

        if (!busy) {
            nx_struct test_payload* btrpkt = (nx_struct test_payload*)(call Packet.getPayload(&pkt, sizeof(nx_struct test_payload)));
            if (btrpkt == NULL) return;

            btrpkt->seqno = seqno;

            if (call AMSend.send(AM_BROADCAST_ADDR, &pkt, sizeof(nx_struct test_payload)) == SUCCESS) {
                busy = TRUE;
            }
        }
    }

    // 송신 완료 후 처리
    event void AMSend.sendDone(message_t* msg, error_t err) {
        if (&pkt == msg) {
            busy = FALSE;
            if (err == SUCCESS) {
                call Leds.led1Toggle(); // Green LED: 패킷 하나 송신 성공 시 깜빡임
                seqno++;     
                pkt_count++; 
            }
        }
    }
}