#!/usr/bin/env python3
"""BlueZ pairing agent for the Quickshell bar.

Quickshell's Bluetooth API can pair, connect and trust devices, but it does
not register a BlueZ agent, so pairing confirmations and protected-service
authorizations have nowhere to go. This process registers a keyboard/display
agent on the system bus and forwards each callback to the shell as one JSON
line on a Unix socket. The shell answers with:

    {"id": 3, "accept": true, "value": "1234"}

Display-only callbacks (passkey/pincode shown to the user) return to BlueZ
immediately; the shell shows the code until the user dismisses it.

Run manually with:
    python3 scripts/bluetooth-agent.py /run/user/$UID/quickshell-btauth.sock
"""

import fcntl
import json
import os
import signal
import socket
import sys
import threading
import time

try:
    import dbus
    import dbus.service
    import dbus.mainloop.glib
    from gi.repository import GLib
except ImportError as error:
    print("bluetooth-agent: missing Python dependency: %s" % error,
          file=sys.stderr)
    sys.exit(2)

AGENT_PATH = "/org/quickshell/BluetoothAgent"
REPLY_TIMEOUT = 60
IDLE_EXIT = 60

SERVICE_NAMES = {
    "00001101-0000-1000-8000-00805f9b34fb": "Serial Port",
    "00001105-0000-1000-8000-00805f9b34fb": "Object Push",
    "00001106-0000-1000-8000-00805f9b34fb": "File Transfer",
    "00001108-0000-1000-8000-00805f9b34fb": "Headset",
    "0000110a-0000-1000-8000-00805f9b34fb": "Audio Source",
    "0000110b-0000-1000-8000-00805f9b34fb": "Audio Sink",
    "0000110c-0000-1000-8000-00805f9b34fb": "A/V Remote Control Target",
    "0000110e-0000-1000-8000-00805f9b34fb": "A/V Remote Control",
    "00001112-0000-1000-8000-00805f9b34fb": "Handsfree",
    "0000111e-0000-1000-8000-00805f9b34fb": "Handsfree",
    "0000111f-0000-1000-8000-00805f9b34fb": "Handsfree Audio Gateway",
    "00001200-0000-1000-8000-00805f9b34fb": "PnP Information",
}


def service_label(uuid):
    key = str(uuid).lower()
    if key in SERVICE_NAMES:
        return SERVICE_NAMES[key]
    return ""


class Bridge:
    """Unix socket transport and idle lifecycle."""

    def __init__(self, path):
        self.path = path
        self.clients = []
        self.lock = threading.Lock()
        self.server = None
        self.stop = threading.Event()
        self.started = time.monotonic()

    def start(self):
        if os.path.exists(self.path):
            try:
                os.unlink(self.path)
            except OSError:
                pass
        self.server = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        self.server.bind(self.path)
        os.chmod(self.path, 0o600)
        self.server.listen(1)
        threading.Thread(target=self._accept_loop, daemon=True).start()

    def _accept_loop(self):
        while not self.stop.is_set():
            try:
                conn, _ = self.server.accept()
            except OSError:
                return
            with self.lock:
                self.clients.append(conn)
            self.send_to(conn, {"event": "agent.ready", "path": self.path})
            threading.Thread(target=self._read_loop, args=(conn,),
                             daemon=True).start()

    def _read_loop(self, conn):
        buffer = ""
        while not self.stop.is_set():
            try:
                data = conn.recv(4096)
            except OSError:
                break
            if not data:
                break
            buffer += data.decode("utf-8", "replace")
            while "\n" in buffer:
                line, buffer = buffer.split("\n", 1)
                try:
                    message = json.loads(line)
                except ValueError:
                    continue
                if "id" in message:
                    agent.resolve(int(message["id"]),
                                  bool(message.get("accept")),
                                  str(message.get("value", "")))
        with self.lock:
            if conn in self.clients:
                self.clients.remove(conn)
        try:
            conn.close()
        except OSError:
            pass

    def send_to(self, client, payload):
        try:
            client.sendall((json.dumps(payload) + "\n").encode("utf-8"))
        except OSError:
            with self.lock:
                if client in self.clients:
                    self.clients.remove(client)

    def send(self, payload):
        with self.lock:
            clients = list(self.clients)
        for client in clients:
            self.send_to(client, payload)

    def close(self):
        self.stop.set()
        if self.server is not None:
            try:
                self.server.close()
            except OSError:
                pass
        try:
            os.unlink(self.path)
        except OSError:
            pass


class Agent(dbus.service.Object):
    def __init__(self, bus, bridge):
        super().__init__(bus, AGENT_PATH)
        self.bus = bus
        self.bridge = bridge
        self.next_id = 0
        self.pending = {}
        self.lock = threading.Lock()

    # Device helpers ---------------------------------------------------
    def device_text(self, path):
        name = ""
        address = ""
        try:
            obj = self.bus.get_object("org.bluez", path)
            props = dbus.Interface(obj, "org.freedesktop.DBus.Properties")
            name = str(props.Get("org.bluez.Device1", "Alias"))
        except Exception:
            try:
                props = dbus.Interface(
                    self.bus.get_object("org.bluez", path),
                    "org.freedesktop.DBus.Properties")
                name = str(props.Get("org.bluez.Device1", "Name"))
            except Exception:
                name = ""
        try:
            address = str(props.Get("org.bluez.Device1", "Address"))
        except Exception:
            address = str(path).rsplit("/", 1)[-1].replace("_", ":")
        if name in ("", "None"):
            name = address
        return name, address

    def send_prompt(self, kind, path, **extra):
        name, address = self.device_text(path)
        with self.lock:
            self.next_id += 1
            prompt_id = self.next_id
            record = {
                "event": threading.Event(),
                "accept": False,
                "value": "",
            }
            self.pending[prompt_id] = record
        payload = {
            "event": "agent.prompt",
            "id": prompt_id,
            "kind": kind,
            "device": str(path),
            "name": name,
            "address": address,
        }
        payload.update(extra)
        self.bridge.send(payload)
        return prompt_id, record

    def wait_for(self, prompt_id, record):
        if not record["event"].wait(REPLY_TIMEOUT):
            with self.lock:
                self.pending.pop(prompt_id, None)
            self.bridge.send({"event": "agent.done", "id": prompt_id})
            raise dbus.DBusException("Timed out", name="org.bluez.Error.Canceled")
        with self.lock:
            self.pending.pop(prompt_id, None)
        self.bridge.send({"event": "agent.done", "id": prompt_id})
        if not record["accept"]:
            raise dbus.DBusException("Rejected", name="org.bluez.Error.Rejected")
        return record["value"]

    def request(self, kind, path, **extra):
        prompt_id, record = self.send_prompt(kind, path, **extra)
        return self.wait_for(prompt_id, record)

    def display(self, kind, path, **extra):
        name, address = self.device_text(path)
        with self.lock:
            self.next_id += 1
            prompt_id = self.next_id
        payload = {
            "event": "agent.prompt",
            "id": prompt_id,
            "kind": kind,
            "device": str(path),
            "name": name,
            "address": address,
        }
        payload.update(extra)
        self.bridge.send(payload)
        # No reply is expected for display callbacks; the shell shows the code
        # until the user dismisses it.

    def resolve(self, prompt_id, accepted, value):
        with self.lock:
            record = self.pending.get(prompt_id)
        if record is None:
            return
        record["accept"] = accepted
        record["value"] = value
        record["event"].set()

    # BlueZ Agent1 -----------------------------------------------------
    @dbus.service.method("org.bluez.Agent1", in_signature="", out_signature="")
    def Release(self):
        pass

    @dbus.service.method("org.bluez.Agent1", in_signature="o", out_signature="s")
    def RequestPinCode(self, device):
        return str(self.request("pincode", device))

    @dbus.service.method("org.bluez.Agent1", in_signature="os", out_signature="")
    def DisplayPinCode(self, device, pincode):
        self.display("display-pincode", device, code=str(pincode))

    @dbus.service.method("org.bluez.Agent1", in_signature="o", out_signature="u")
    def RequestPasskey(self, device):
        value = str(self.request("passkey", device)).strip()
        try:
            return dbus.UInt32(int(value))
        except ValueError:
            raise dbus.DBusException("No passkey", name="org.bluez.Error.Rejected")

    @dbus.service.method("org.bluez.Agent1", in_signature="ouq", out_signature="")
    def DisplayPasskey(self, device, passkey, entered):
        self.display("display-passkey", device, code=str(passkey).zfill(6),
                     entered=int(entered))

    @dbus.service.method("org.bluez.Agent1", in_signature="ou", out_signature="")
    def RequestConfirmation(self, device, passkey):
        self.request("confirmation", device, code=str(passkey).zfill(6))

    @dbus.service.method("org.bluez.Agent1", in_signature="o", out_signature="")
    def RequestAuthorization(self, device):
        self.request("authorization", device)

    @dbus.service.method("org.bluez.Agent1", in_signature="os", out_signature="")
    def AuthorizeService(self, device, uuid):
        self.request("service", device, uuid=str(uuid),
                     service=service_label(uuid))

    @dbus.service.method("org.bluez.Agent1", in_signature="", out_signature="")
    def Cancel(self):
        with self.lock:
            ids = list(self.pending.keys())
        for prompt_id in ids:
            self.resolve(prompt_id, False, "")
        self.bridge.send({"event": "agent.cancel"})


def main():
    if len(sys.argv) < 2:
        print("usage: bluetooth-agent.py <socket-path>", file=sys.stderr)
        return 2
    socket_path = sys.argv[1]

    # One helper per session: after a shell reload the old process is still
    # registered and listening, so a second instance exits and the new shell
    # simply reconnects to the existing socket.
    lock_handle = open(socket_path + ".lock", "w")
    try:
        fcntl.flock(lock_handle, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except OSError:
        print("bluetooth-agent: already running", file=sys.stderr)
        return 0

    dbus.mainloop.glib.DBusGMainLoop(set_as_default=True)
    bus = dbus.SystemBus()
    bridge = Bridge(socket_path)
    bridge.start()
    agent = Agent(bus, bridge)
    # The system bus refuses a well-known name under an unprivileged user, so
    # the agent lives on this connection's unique name. BlueZ only needs the
    # object path when RegisterAgent is called.
    print("bluetooth-agent: bus name %s" % bus.get_unique_name(),
          file=sys.stderr, flush=True)

    manager = dbus.Interface(bus.get_object("org.bluez", "/org/bluez"),
                             "org.bluez.AgentManager1")
    try:
        manager.RegisterAgent(AGENT_PATH, "KeyboardDisplay")
        manager.RequestDefaultAgent(AGENT_PATH)
    except dbus.DBusException as error:
        print("bluetooth-agent: could not register: %s" % error,
              file=sys.stderr)
        bridge.close()
        return 1

    loop = GLib.MainLoop()
    threading.Thread(target=loop.run, daemon=True).start()

    def shutdown(_signum=None, _frame=None):
        raise SystemExit(0)

    signal.signal(signal.SIGTERM, shutdown)
    signal.signal(signal.SIGINT, shutdown)

    try:
        while True:
            time.sleep(1)
            with bridge.lock:
                connected = len(bridge.clients) > 0
            with agent.lock:
                pending = len(agent.pending)
            if not connected and pending == 0:
                if time.monotonic() - bridge.started > IDLE_EXIT:
                    break
            if connected:
                bridge.started = time.monotonic()
    except SystemExit:
        pass
    finally:
        try:
            manager.UnregisterAgent(AGENT_PATH)
        except dbus.DBusException:
            pass
        bridge.close()
        loop.quit()
    return 0


if __name__ == "__main__":
    sys.exit(main())
