/*
 * NodeP.nc
 * Part-1: command/response sensor node over BLIP (IPv6/UDP)
 * Structure follows apps/UDPEcho (UDPEchoP.nc) conventions.
 *
 * Listens on UDP port 7000 (CMD_PORT). Supported commands:
 *   get-led, set-led <n>, get-voltage, get-temp, get-channel, get-tx-power
 *
 * Voltage/temperature are returned as RAW 12-bit ADC values;
 * conversion to V / degC is done on the PC side (no float on the mote).
 */

#include <IPDispatch.h>
#include <lib6lowpan/lib6lowpan.h>
#include <lib6lowpan/ip.h>
#include "blip_printf.h"
#include "CC2420.h"
#include "CmdMsg.h"

module NodeP {
  uses {
    interface Boot;
    interface SplitControl as RadioControl;
    interface UDP as Cmd;
    interface Leds;
    interface Read<uint16_t> as ReadVoltage;   // MSP430 internal voltage
    interface Read<uint16_t> as ReadTemp;      // MSP430 internal temperature
    interface CC2420Config;
  }
} implementation {

  struct sockaddr_in6 reply_dest;   // who asked (PC / remote host)
  nx_struct resp_msg  resp;
  bool adc_busy = FALSE;            // one outstanding ADC read at a time

  void sendResp() {
    call Cmd.sendto(&reply_dest, &resp, sizeof(resp));
    call Leds.led1Toggle();         // green: response sent
  }

  event void Boot.booted() {
    call RadioControl.start();
    call Cmd.bind(CMD_PORT);
    dbg("Boot", "booted: %i\n", TOS_NODE_ID);
  }

  event void RadioControl.startDone(error_t e) {
  }

  event void RadioControl.stopDone(error_t e) {
  }

  event void Cmd.recvfrom(struct sockaddr_in6 *from, void *data,
                          uint16_t len, struct ip6_metadata *meta) {
    nx_struct cmd_msg *cmd = (nx_struct cmd_msg *) data;

#ifdef PRINTFUART_ENABLED
    printf("Cmd recv [%i]: cmd=%i arg=%i\n", len,
           (int)cmd->cmd, (int)cmd->arg);
#endif

    if (len != sizeof(nx_struct cmd_msg))
      return;

    call Leds.led0Toggle();         // red: command received

    memcpy(&reply_dest, from, sizeof(struct sockaddr_in6));
    resp.node_id = TOS_NODE_ID;
    resp.cmd     = cmd->cmd;

    switch (cmd->cmd) {

      case CMD_GET_LED:
        resp.value = call Leds.get();   // 3-bit LED state as decimal (slide 6)
        sendResp();
        break;

      case CMD_SET_LED:
        call Leds.set(cmd->arg & 0x7);
        resp.value = call Leds.get();   // confirm new state
        sendResp();
        break;

      case CMD_GET_VOLTAGE:
        if (!adc_busy && call ReadVoltage.read() == SUCCESS)
          adc_busy = TRUE;              // reply in readDone
        break;

      case CMD_GET_TEMP:
        if (!adc_busy && call ReadTemp.read() == SUCCESS)
          adc_busy = TRUE;              // reply in readDone
        break;

      case CMD_GET_CHANNEL:
        resp.value = call CC2420Config.getChannel();
        sendResp();
        break;

      case CMD_GET_TXPOWER:
        // CC2420 TX power register value fixed at compile time (0~31, 31 = 0dBm)
        resp.value = CC2420_DEF_RFPOWER;
        sendResp();
        break;

      default:
        break;
    }
  }

  event void ReadVoltage.readDone(error_t e, uint16_t val) {
    adc_busy = FALSE;
    if (e == SUCCESS) {
      resp.value = val;     // raw: Vcc = val / 4096 * 1.5 * 2
      sendResp();
    }
  }

  event void ReadTemp.readDone(error_t e, uint16_t val) {
    adc_busy = FALSE;
    if (e == SUCCESS) {
      resp.value = val;     // raw: V = val*1.5/4096, T = (V-0.986)/0.00355
      sendResp();
    }
  }
}
