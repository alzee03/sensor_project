#include "Timer.h"

// Node1의 실제 동작 로직 모듈
module Node1C @safe() 
{
    // 시스템 부팅 완료 이벤트
    uses interface Boot;

    // 라디오 시작/정지용 인터페이스
    uses interface SplitControl as RadioControl;

    // ms 단위 주기 타이머
    uses interface Timer<TMilli> as MilliTimer;

    // 패킷 송신 인터페이스
    uses interface AMSend;

    // 패킷 수신 인터페이스
    uses interface Receive;

    // 패킷 내부 payload 접근 인터페이스
    uses interface Packet;

    // LED 제어 인터페이스
    uses interface Leds;
}
implementation {

  enum {
    // 사용할 Active Message 타입 번호
    AM_TASK2MSG = 10,

    // 두 노드의 TinyOS 주소
    NODE1_ID = 1,
    NODE2_ID = 2
  };

  // 실제로 전송할 데이터 형식
  typedef nx_struct task2_msg {
    nx_uint16_t src;   // 누가 보냈는지
    nx_uint16_t seq;   // 몇 번째 패킷인지
  } task2_msg_t;

  // 송신에 사용할 패킷 버퍼
  message_t packet;

  // 현재 송신 중인지 나타내는 lock
  // TinyOS 송신은 비동기라서 sendDone 오기 전까지 재사용하면 안 됨
  bool locked = FALSE;

  // 패킷 번호
  uint16_t seqno = 0;

  // 부팅이 끝나면 호출됨
  event void Boot.booted() {
    // 라디오 스택 시작
    call RadioControl.start();
  }

  // 라디오 시작 완료 후 호출됨
  event void RadioControl.startDone(error_t err) {
    if (err == SUCCESS) {
      // Node1은 500ms = 0.5초마다 송신
      call MilliTimer.startPeriodic(500);
    }
    else {
      // 실패하면 다시 시작 시도
      call RadioControl.start();
    }
  }

  // 라디오 stop 완료 이벤트
  // 여기서는 안 씀
  event void RadioControl.stopDone(error_t err) {
  }

  // 500ms마다 호출됨
  event void MilliTimer.fired() {
    task2_msg_t *msg;

    // 이전 송신이 아직 안 끝났으면 이번 주기에는 안 보냄
    if (locked) {
      return;
    }

    // packet 내부 payload 영역을 task2_msg_t 구조체처럼 사용
    msg = (task2_msg_t *)call Packet.getPayload(&packet, sizeof(task2_msg_t));
    if (msg == NULL) {
      return;
    }

    // payload 채우기
    msg->src = NODE1_ID;    // 이 패킷은 node1이 보냄
    msg->seq = seqno++;     // 순번 하나 증가시키며 기록

    // Node2 주소로 패킷 전송
    if (call AMSend.send(NODE2_ID, &packet, sizeof(task2_msg_t)) == SUCCESS) {
      // 송신 요청이 성공하면 red LED 토글
      call Leds.led0Toggle();

      // 송신 중으로 표시
      locked = TRUE;
    }
  }

  // 패킷을 받으면 호출됨
  event message_t* Receive.receive(message_t *bufPtr, void *payload, uint8_t len) {
    // 받은 패킷 길이가 우리가 기대한 구조체 크기와 같으면
    if (len == sizeof(task2_msg_t)) {
      // Node1은 수신 시 green LED 토글
      call Leds.led1Toggle();
    }

    // 받은 버퍼를 그대로 반환
    return bufPtr;
  }

  // 송신 완료 시 호출됨
  event void AMSend.sendDone(message_t *bufPtr, error_t error) {
    // 우리가 사용한 packet에 대한 송신 완료라면
    if (bufPtr == &packet) {
      // 이제 다음 송신 가능
      locked = FALSE;
    }
  }
}