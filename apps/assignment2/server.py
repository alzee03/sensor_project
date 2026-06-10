#!/usr/bin/env python3
import serial
import struct
import csv
from datetime import datetime

PORT = "/dev/ttyUSB1"
BAUD = 115200

HDLC_FLAG = 0x7E
HDLC_ESCAPE = 0x7D
HDLC_ESCAPE_MASK = 0x20

PROTO_PACKET_NOACK = 0x45
AM_SENSOR_MSG = 10
PAYLOAD_LEN = 8
PAYLOAD_START = 9

CSV_FILE = "sensor_log.csv"


def read_hdlc_frames(ser):
    frame = bytearray()
    in_frame = False
    escaped = False

    while True:
        b = ser.read(1)

        if not b:
            continue

        byte = b[0]

        if byte == HDLC_FLAG:
            if in_frame and len(frame) > 0:
                yield bytes(frame)

            frame = bytearray()
            in_frame = True
            escaped = False
            continue

        if not in_frame:
            continue

        if escaped:
            frame.append(byte ^ HDLC_ESCAPE_MASK)
            escaped = False
        elif byte == HDLC_ESCAPE:
            escaped = True
        else:
            frame.append(byte)


def parse_sensor_frame(frame):
    if len(frame) < PAYLOAD_START + PAYLOAD_LEN:
        return None

    proto = frame[0]
    payload_len = frame[6]
    group_id = frame[7]
    am_type = frame[8]

    if proto != PROTO_PACKET_NOACK:
        return None

    if payload_len != PAYLOAD_LEN:
        return None

    if am_type != AM_SENSOR_MSG:
        return None

    payload = frame[PAYLOAD_START:PAYLOAD_START + PAYLOAD_LEN]

    node_id, seq, temp_x10, batt_mv = struct.unpack(">HHHH", payload)

    temperature = temp_x10 / 10.0
    battery = batt_mv / 1000.0

    return {
        "node_id": node_id,
        "seq": seq,
        "temperature": temperature,
        "battery": battery,
        "group_id": group_id,
    }


def main():
    ser = serial.Serial(PORT, BAUD, timeout=1)

    print("TinyOS sensor server started")
    print("PORT = {}, BAUD = {}".format(PORT, BAUD))
    print("Logging to {}".format(CSV_FILE))
    print()

    with open(CSV_FILE, "a", newline="") as f:
        writer = csv.writer(f)

        if f.tell() == 0:
            writer.writerow(["time", "node", "seq", "temperature_C", "battery_V", "group_id"])

        for frame in read_hdlc_frames(ser):
            parsed = parse_sensor_frame(frame)

            if parsed is None:
                continue

            now = datetime.now().strftime("%H:%M:%S")

            line = "time {}, node {}, seq {}, temperature {:.1f}C, battery {:.3f}V".format(
                now,
                parsed["node_id"],
                parsed["seq"],
                parsed["temperature"],
                parsed["battery"],
            )

            print(line)

            writer.writerow([
                now,
                parsed["node_id"],
                parsed["seq"],
                "{:.1f}".format(parsed["temperature"]),
                "{:.3f}".format(parsed["battery"]),
                parsed["group_id"],
            ])
            f.flush()


if __name__ == "__main__":
    main()