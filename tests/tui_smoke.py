"""Test d'intégration TUI réel dans un pseudo-terminal POSIX (serveur de test requis)."""
import errno
import json
import os
import pty
import select
import shlex
import subprocess
import time
import urllib.request

BASE = os.environ.get("TEST_URL", "http://127.0.0.1:8080").rstrip("/")
COMMAND = shlex.split(os.environ.get("TUI_CMD", "./nuit-info --tui"))

def get(path):
    with urllib.request.urlopen(BASE + path, timeout=5) as response:
        return json.load(response)

def reset():
    with urllib.request.urlopen(BASE + "/api/simulation", data=b"scenario=none", timeout=5):
        pass

reset()
first = str(get("/api/inventions")[0]["id"])
initial_votes = get("/api/votes").get(first, 0)
master, slave = pty.openpty()
env = {**os.environ, "HUMANITY_URL": BASE, "TERM": "xterm"}
proc = subprocess.Popen(COMMAND, stdin=slave, stdout=slave, stderr=slave, env=env)
os.close(slave)
buffer = bytearray()

def receive_until(marker, timeout=15):
    marker = marker.encode("utf-8")
    end = time.monotonic() + timeout
    while time.monotonic() < end:
        if marker in buffer:
            i = buffer.index(marker) + len(marker)
            del buffer[:i]
            return
        if select.select([master], [], [], 0.1)[0]:
            try:
                chunk = os.read(master, 65536)
            except OSError as exc:
                if exc.errno == errno.EIO:
                    break
                raise
            if not chunk:
                break
            buffer.extend(chunk)
    raise AssertionError((marker, buffer[-3000:].decode(errors="replace")))

def send(keys):
    os.write(master, keys.encode("utf-8"))

def wait_state(predicate, timeout=12):
    end = time.monotonic() + timeout
    while time.monotonic() < end:
        state = get("/api/anomalies")
        if predicate(state):
            return state
        time.sleep(0.1)
    raise AssertionError("État serveur attendu non observé")

try:
    receive_until("Archives chargées")
    send("7")
    receive_until("DATA DETECTIVE")
    send("\r")
    wait_state(lambda s: s["active"] == "duplicate" and s["stats"]["errors"] == 1)
    receive_until("Mission activée sur le serveur.")
    receive_until("Sélection :")
    send("c")
    receive_until("Justification")
    send("Doublon confirme via TUI\n")
    wait_state(lambda s: s["stats"]["errors"] == 0 and
               any(h["reason"] == "Doublon confirme via TUI" for h in s["history"]))
    receive_until("Correction acceptée")
    send("6")
    receive_until("VOTES DU MUSÉE")
    send("+")
    receive_until("Vote enregistré")
    assert get("/api/votes").get(first, 0) == initial_votes + 1
    send("r")
    wait_state(lambda s: s["active"] == "")
    send("q")
    proc.wait(timeout=10)
    assert proc.returncode == 0
    print("Test TUI : mission, correction, journal et vote partagés validés.")
finally:
    if proc.poll() is None:
        proc.terminate()
        try:
            proc.wait(timeout=3)
        except subprocess.TimeoutExpired:
            proc.kill()
            proc.wait()
    os.close(master)
