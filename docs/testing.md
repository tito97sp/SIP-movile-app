# Testing

## Unit and widget tests

```bash
flutter test
```

Covers the BLE framing/HMAC (checked byte for byte against the Python bridge), QR parsing,
program logic, `SipApi` against an in-memory fake SIP, the connection session and the home screen.

## Live tests against a real SIP (no Pi or Bluetooth needed)

Run SIP (branch with `plugins/mobile_bridge.py`) on a PC, plus the BLE simulator, which runs the real
bridge session over TCP instead of Bluetooth:

```bash
# terminal 1 – SIP on port 8080, plugin enabled
cd SIP && chmod g+x plugins/mobile_bridge.py
python3 -c "import json; json.dump({'htp':8080,'htip':'0.0.0.0'}, open('data/sd.json','w'))"
python3 sip.py          # Python 3.11/3.12 (web.py needs the cgi module)

# terminal 2 – BLE protocol simulator
python3 tests/ble_socket_sim.py --sip-port 8080 --listen 9999 --pin 123456

# terminal 3 – app live tests
SIP_LIVE_HTTP=127.0.0.1:8080 SIP_LIVE_SIM=127.0.0.1:9999 SIP_LIVE_PIN=123456 flutter test test/live
```

The scenario: manual station on/off, rain delay, create/enable/run/delete an interval program,
run once, configuration dry run + partial import + invalid import + full round trip, log, wrong PIN.

## On hardware (to do at the first field test)

- [ ] `setup.sh ble` on the Pi; plugin page shows "advertising".
- [ ] App finds `SIP-xxxxxx` over BLE, wrong PIN rejected, correct PIN connects.
- [ ] `setup.sh hotspot`; app joins the hotspot and stays on it although it has no internet.
- [ ] Long BLE responses (`/api/v1/config` with many programs) arrive complete.
