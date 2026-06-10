#include "SensorMsg.h"

configuration SensorNodeAppC {
}
implementation {
    components MainC;
    components SensorNodeC as App;
    components LedsC;

    components ActiveMessageC as Radio;
    components new TimerMilliC() as Timer0;
    components new AMSenderC(AM_SENSOR_MSG) as SensorSender;

    // TelosB sensors
    components new SensirionSht11C() as Sht11;
    components new VoltageC() as Voltage;

    App.Boot -> MainC.Boot;
    App.Leds -> LedsC;
    App.Timer0 -> Timer0;

    App.RadioControl -> Radio;
    App.Packet -> SensorSender;
    App.AMSend -> SensorSender;

    // Sensor read wiring
    App.ReadTemp -> Sht11.Temperature;
    App.ReadBatt -> Voltage;
}