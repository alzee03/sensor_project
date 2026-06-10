import serial
import time
import sys
import os

# 맥 환경 TelosB 포트 번호 (터미널에서 ls /dev/cu.* 로 확인 후 수정)
PORT = '/dev/ttyUSB0' 
BAUD_RATE = 115200

def main():
    distance_str = input("현재 측정 중인 거리를 입력하세요 (단위: m, 예: 10): ").strip()
    
    # 바탕화면으로 무조건 저장되도록 절대 경로 지정
    desktop_path = os.path.expanduser("~/Desktop") 
    output_file = os.path.join(desktop_path, f"data_{distance_str}m.csv")
    
    try:
        ser = serial.Serial(PORT, BAUD_RATE, timeout=1)
        print(f"\n[성공] 연결 완료. 수신 대기 중...")
        print(f"[기록] '{output_file}' 파일에 저장됩니다. (종료: Ctrl+C)\n")
    except Exception as e:
        print(f"[오류] 포트를 열 수 없습니다: {e}")
        sys.exit(1)

    header_written = False
    
    try:
        with open(output_file, 'w', encoding='utf-8') as f:
            while True:
                if ser.in_waiting > 0:
                    try:
                        line = ser.readline().decode('utf-8').strip()
                    except UnicodeDecodeError:
                        continue 

                    if not line: continue

                    if line == "seq,rssi,lqi":
                        if not header_written:
                            f.write(line + '\n')
                            header_written = True
                        continue
                    
                    if line.count(',') == 2:
                        print(f"수신됨: {line}")
                        f.write(line + '\n')
                        f.flush()

    except KeyboardInterrupt:
        print(f"\n[종료] 데이터 수집 완료. 파일 위치: {output_file}")
    finally:
        if 'ser' in locals() and ser.is_open:
            ser.close()

if __name__ == '__main__':
    main()