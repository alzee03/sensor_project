configuration Node1AppC { }
implementation {
  enum {
    // Active Message 타입 번호
    // 송신자와 수신자가 같은 타입 번호를 써야 서로 패킷을 알아봄
    AM_TASK2MSG = 10
  };

  // 사용할 컴포넌트들 선언
  // MainC: 부팅 관련
  // Node1C: 우리가 직접 작성한 로직
  // LedsC: LED 제어
  // ActiveMessageC: TinyOS 라디오(AM) 스택
  components MainC, Node1C, LedsC, ActiveMessageC;

  // ms 단위 타이머 컴포넌트 생성
  components new TimerMilliC() as MilliTimerC;

  // AM type 10을 사용하는 송신 컴포넌트
  components new AMSenderC(AM_TASK2MSG);

  // AM type 10을 사용하는 수신 컴포넌트
  components new AMReceiverC(AM_TASK2MSG);

  // Node1C의 Boot 인터페이스를 MainC의 Boot와 연결
  // 즉 부팅 완료 시 Node1C.Boot.booted() 이벤트가 호출됨
  Node1C.Boot -> MainC.Boot;

  // Node1C의 RadioControl 인터페이스를 ActiveMessageC에 연결
  // 라디오 시작/정지 제어
  Node1C.RadioControl -> ActiveMessageC;

  // Node1C의 타이머 인터페이스를 MilliTimerC에 연결
  Node1C.MilliTimer -> MilliTimerC;

  // Node1C의 AMSend를 실제 송신 컴포넌트에 연결
  Node1C.AMSend -> AMSenderC;

  // Node1C의 Receive를 실제 수신 컴포넌트에 연결
  Node1C.Receive -> AMReceiverC;

  // Node1C의 Packet 인터페이스를 AMSenderC에 연결
  // payload 접근할 때 사용
  Node1C.Packet -> AMSenderC;

  // Node1C의 Leds 인터페이스를 실제 LED 하드웨어와 연결
  Node1C.Leds -> LedsC;
}