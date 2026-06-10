#include "Receiver.h"

configuration ReceiverAppC {}
implementation {
    components MainC, ReceiverC as App;
    components ActiveMessageC;
    components new AMReceiverC(AM_TEST_PAYLOAD);
    components new TimerMilliC() as TimeoutTimer;
    components CC2420PacketC;
    components LedsC;
    
    // UART(시리얼) 통신용 컴포넌트
    components SerialActiveMessageC as Serial;
    components new SerialAMSenderC(AM_SERIAL_REPORT);

    App.Boot -> MainC.Boot;
    App.AMControl -> ActiveMessageC;
    App.Receive -> AMReceiverC;
    App.TimeoutTimer -> TimeoutTimer;
    App.CC2420Packet -> CC2420PacketC;
    App.Leds -> LedsC;

    App.SerialControl -> Serial;
    App.SerialSend -> SerialAMSenderC;
    App.SerialPacket -> SerialAMSenderC;
}