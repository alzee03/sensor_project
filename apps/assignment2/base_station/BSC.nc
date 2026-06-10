#include "Timer.h"
#include "AM.h"
#include "SensorMsg.h"

module BSC {
    uses {interface Boot;
    interface Leds;

    interface SplitControl as RadioControl;
    interface Timer<TMilli> as Timer0;

    interface Packet;
    interface AMSend;

    interface Read<uint16_t> as ReadTemp;
    interface Read<uint16_t> as ReadBatt;}
}
implementation {

    message_t packet;
    bool busy = FALSE;
    bool sensing = FALSE;

    uint16_t seq = 0;
    uint16_t latest_temp_x10 = 0;
    uint16_t latest_batt_mv = 0;

    event void Boot.booted() {
        call Leds.led0On();
        call RadioControl.start();
    }

    event void RadioControl.startDone(error_t err) {
        if (err == SUCCESS) {
            call Leds.led1On();

            // Send sensor data every 1 second
            call Timer0.startPeriodic(1000);
        }
        else {
            call RadioControl.start();
        }
    }

    event void RadioControl.stopDone(error_t err) {
    }

    event void Timer0.fired() {
        if (busy || sensing) {
            return;
        }

        sensing = TRUE;

        // Step 1: read temperature first
        if (call ReadTemp.read() != SUCCESS) {
            sensing = FALSE;
        }
    }

    event void ReadTemp.readDone(error_t result, uint16_t data) {
        /*
         * Sensirion SHT11 temperature raw conversion:
         * T[C] = -39.6 + 0.01 * raw
         *
         * We send temperature x10.
         * temp_x10 = T[C] * 10
         *          = -396 + raw / 10
         */
        if (result == SUCCESS) {
            int32_t temp_x10;

            temp_x10 = ((int32_t)data / 10) - 396;

            if (temp_x10 < 0) {
                temp_x10 = 0;
            }

            latest_temp_x10 = (uint16_t) temp_x10;
        }
        else {
            // If reading failed, use 0
            latest_temp_x10 = 0;
        }

        // Step 2: read battery after temperature
        if (call ReadBatt.read() != SUCCESS) {
            latest_batt_mv = 0;
            sensing = FALSE;
        }
    }

    event void ReadBatt.readDone(error_t result, uint16_t data) {
        sensor_msg_t *payload;

        if (result == SUCCESS) {
            /*
             * On many TinyOS TelosB setups, VoltageC returns battery voltage in mV.
             * Example: 2900 means 2.900 V.
             */
            latest_batt_mv = data;
        }
        else {
            latest_batt_mv = 0;
        }

        sensing = FALSE;

        if (busy) {
            return;
        }

        payload = (sensor_msg_t *) call Packet.getPayload(&packet, sizeof(sensor_msg_t));

        if (payload == NULL) {
            return;
        }

        payload->node_id = TOS_NODE_ID;
        payload->seq = seq++;
        payload->temp_x10 = latest_temp_x10;
        payload->batt_mv = latest_batt_mv;

        if (call AMSend.send(AM_BROADCAST_ADDR, &packet, sizeof(sensor_msg_t)) == SUCCESS) {
            busy = TRUE;
            call Leds.led2Toggle();
        }
    }

    event void AMSend.sendDone(message_t *msg, error_t err) {
        if (msg == &packet) {
            busy = FALSE;
        }
    }
}