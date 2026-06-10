configuration Node2AppC { }
implementation {
  enum {
    // Node1과 같은 AM 타입을 사용해야 서로 통신 가능
    AM_TASK2MSG = 10
  };

  // Node2용 로직과 필요한 기본 컴포넌트들
  components MainC, Node2C, LedsC, ActiveMessageC;

  // ms 타이머 생성
  components new TimerMilliC() as MilliTimerC;

  // AM type 10 송신기
  components new AMSenderC(AM_TASK2MSG);

  // AM type 10 수신기
  components new AMReceiverC(AM_TASK2MSG);

  // 부팅 이벤트 연결
  Node2C.Boot -> MainC.Boot;

  // 라디오 제어 연결
  Node2C.RadioControl -> ActiveMessageC;

  // 타이머 연결
  Node2C.MilliTimer -> MilliTimerC;

  // 송신 연결
  Node2C.AMSend -> AMSenderC;

  // 수신 연결
  Node2C.Receive -> AMReceiverC;

  // 패킷 payload 접근 연결
  Node2C.Packet -> AMSenderC;

  // LED 연결
  Node2C.Leds -> LedsC;
}