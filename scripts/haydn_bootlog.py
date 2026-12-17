#!/usr/bin/env python3
"""Record bounded, host-side logcat sessions. Never reboot or write to Android."""
import argparse
import datetime
import os
from pathlib import Path
import subprocess
import tempfile
import time


def capture(adb, dest, seconds):
    deadline = time.monotonic() + seconds
    for index in range(10):
        remaining = deadline - time.monotonic()
        if remaining <= 0:
            break
        try:
            status = subprocess.run(adb + ['get-state'], capture_output=True,
                                    text=True, timeout=min(4, remaining))
            state = status.stdout.strip()
            if status.returncode or state == 'offline':
                subprocess.run(adb + ['wait-for-device'], check=True, timeout=remaining)
                state = 'device'
        except subprocess.TimeoutExpired:
            break
        if state not in ('device', 'recovery'):
            print('Unexpected ADB state:', state)
            break
        stamp = datetime.datetime.now().strftime('%Y%m%d-%H%M%S')
        path = dest / f'{index:02d}-{stamp}-{state}.log'
        print(path, flush=True)
        with path.open('xb', buffering=0) as out:
            proc = subprocess.Popen(adb + ['logcat', '-b', 'all', '-v', 'threadtime'],
                                    stdout=out, stderr=subprocess.STDOUT)
            try:
                while proc.poll() is None and time.monotonic() < deadline:
                    if path.stat().st_size >= 64 * 1024 * 1024:
                        return
                    try:
                        proc.wait(timeout=0.5)
                    except subprocess.TimeoutExpired:
                        pass
            finally:
                if proc.poll() is None:
                    proc.terminate()
                    proc.wait()
        if time.monotonic() >= deadline:
            break
        try:
            subprocess.run(adb + ['wait-for-disconnect'], timeout=4, check=True)
        except subprocess.TimeoutExpired:
            # A fast reconnect may already have finished.
            if path.stat().st_size < 256:
                break


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('directory', type=Path)
    parser.add_argument('--seconds', type=int, default=180)
    args = parser.parse_args()
    os.umask(0o077)
    folder = Path(tempfile.mkdtemp(prefix='haydn-bootlog-', dir=args.directory))
    print(folder, flush=True)
    capture(['adb', '-s', '8c05ee14'], folder, args.seconds)
