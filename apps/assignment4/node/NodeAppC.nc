/*
 * NodeAppC.nc
 * Wiring follows apps/UDPEcho (UDPEchoC.nc) conventions.
 */

#include <lib6lowpan/6lowpan.h>

configuration NodeAppC {
} implementation {
  components MainC, LedsC;
  components NodeC;

  NodeC.Boot -> MainC;
  NodeC.Leds -> LedsC;

  components IPStackC;
  NodeC.RadioControl -> IPStackC;

  components new UdpSocketC() as CmdSock;
  NodeC.Cmd -> CmdSock;

  // MSP430 internal sensors (TelosB / Kmote)
  components new Msp430InternalVoltageC()     as Volt;
  components new Msp430InternalTemperatureC() as Temp;
  NodeC.ReadVoltage -> Volt;
  NodeC.ReadTemp    -> Temp;

  // CC2420 radio config (channel)
  components CC2420ControlC;
  NodeC.CC2420Config -> CC2420ControlC;

#ifdef RPL_ROUTING
  components RPLRoutingC;
#endif

  // BLIP UDP shell on port 2000 (bonus: nc -6u fec0::N 2000 -> help, ping6, ...)
  components UDPShellC;
  // "route" command: prints routing table via the shell (Part-2 get-route demo)
  components RouteCmdC;

#ifdef IN6_PREFIX
  components StaticIPAddressTosIdC;   // address = IN6_PREFIX + TOS_NODE_ID
#else
  components Dhcp6C;
#endif

#ifdef PRINTFUART_ENABLED
  /* Unframed printf straight to the serial port:
   *   $ stty -F /dev/ttyUSB1 115200
   *   $ tail -f /dev/ttyUSB1
   */
  components SerialPrintfC;
#endif
}
