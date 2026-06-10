#include "Sender.h"

configuration SenderNodeC {}
implementation {
    components MainC, SenderC as App;
    components ActiveMessageC;
    components new AMSenderC(AM_TEST_PAYLOAD);
    components new TimerMilliC() as SendTimer;
    components new TimerMilliC() as CycleTimer;
    components LedsC; // 눈으로 동작을 확인하기 위한 LED 컴포넌트

    App.Boot -> MainC.Boot;
    App.AMControl -> ActiveMessageC;
    App.Packet -> AMSenderC;
    App.AMSend -> AMSenderC;
    App.SendTimer -> SendTimer;
    App.CycleTimer -> CycleTimer;
    App.Leds -> LedsC;
}