#include "Timer.h"

// Node2의 실제 동작 로직
module Node2C @safe() {
  uses interface Boot;
  uses interface SplitControl as RadioControl;
  uses interface Timer<TMilli> as MilliTimer;
  uses interface AMSend;
  uses interface Receive;
  uses interface Packet;
  uses interface Leds;
  
}
implementation {

  enum {
    AM_TASK2MSG = 10,
    NODE1_ID = 1,
    NODE2_ID = 2
  };

  // 전송할 메시지 형식
  typedef nx_struct task2_msg {
    nx_uint16_t src;   // 송신자 번호
    nx_uint16_t seq;   // 순번
  } task2_msg_t;

  // 송신용 패킷 버퍼
  message_t packet;

  // 송신 중 여부
  bool locked = FALSE;

  // 순번
  uint16_t seqno = 0;

  // 부팅 완료 시 라디오 시작
  event void Boot.booted() {
    call RadioControl.start();
  }

  // 라디오 시작 성공 시 1초 주기 타이머 시작
  event void RadioControl.startDone(error_t err) {
    if (err == SUCCESS) {
      // Node2는 1초마다 송신
      call MilliTimer.startPeriodic(1000);
    }
    else {
      // 실패 시 재시도
      call RadioControl.start();
    }
  }

  event void RadioControl.stopDone(error_t err) {
  }

  // 1초마다 실행
  event void MilliTimer.fired() {
    task2_msg_t *msg;

    // 아직 이전 송신이 안 끝났으면 skip
    if (locked) {
      return;
    }

    // packet의 payload를 task2_msg_t로 사용
    msg = (task2_msg_t *)call Packet.getPayload(&packet, sizeof(task2_msg_t));
    if (msg == NULL) {
      return;
    }

    // payload 내용 채우기
    msg->src = NODE2_ID;
    msg->seq = seqno++;

    // Node1으로 전송
    if (call AMSend.send(NODE1_ID, &packet, sizeof(task2_msg_t)) == SUCCESS) {
      // Node2도 송신 시 red LED 토글
      call Leds.led0Toggle();

      // 송신 중 표시
      locked = TRUE;
    }
  }

  // 패킷 수신 시 호출
  event message_t* Receive.receive(message_t *bufPtr, void *payload, uint8_t len) {
    if (len == sizeof(task2_msg_t)) {
      // Node2는 수신 시 blue LED 토글
      call Leds.led2Toggle();
    }
    return bufPtr;
  }

  // 송신 완료되면 lock 해제
  event void AMSend.sendDone(message_t *bufPtr, error_t error) {
    if (bufPtr == &packet) {
      locked = FALSE;
    }
  }
}