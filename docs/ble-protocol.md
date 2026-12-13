# BLE bridge protocol (v1)

Implemented by SIP `plugins/_ble_bridge.py` (Pi, peripheral) and
`lib/core/protocol/` (app, central). The bridge tunnels plain SIP HTTP requests, so every feature
available over Wi-Fi works over Bluetooth with the same code (`SipApi`).

## GATT

| | UUID | Properties |
|---|---|---|
| Service | `5f1e0001-8c2b-4e6a-9d2e-51b0e1a7c0de` | |
| RX (phone → Pi) | `5f1e0002-8c2b-4e6a-9d2e-51b0e1a7c0de` | write |
| TX (Pi → phone) | `5f1e0003-8c2b-4e6a-9d2e-51b0e1a7c0de` | notify |
| INFO | `5f1e0004-8c2b-4e6a-9d2e-51b0e1a7c0de` | read: `{"api":1,"id":..,"name":..}` |

Advertised name: `SIP-<device id>` (the id is in the QR label).

## Framing

Each GATT packet = 1 header byte + payload. Header bit 7 = last packet of the message, bits 0–6 =
message sequence number (mod 128). A message is the UTF-8 JSON made of the concatenated payloads.
The phone sends chunks of `MTU - 4` bytes (Android requests MTU 512); the Pi sends 180-byte chunks
(configurable on the plugin page). Max message size 256 KiB.

## Messages

```
phone → {"t":"hello"}
Pi    → {"t":"challenge","nonce":"<32 hex>","api":1,"id":"a1b2c3","name":"Finca"}
phone → {"t":"auth","mac":"<hex HMAC-SHA256(key=PIN, msg=nonce bytes)>"}
Pi    → {"t":"auth","ok":true}            | {"t":"auth","ok":false,"e":"bad_pin|locked|no_challenge"}
phone → {"t":"req","id":7,"m":"GET","p":"/jc","q":{"pw":"..."},"b":"","ct":""}
Pi    → {"t":"res","id":7,"s":200,"ct":"application/json","loc":"","b":"{...}"}
      | {"t":"err","id":7,"e":"not_authenticated|bad_request|upstream"}
```

Requests are forwarded to `http://127.0.0.1:<SIP port><path>`; redirects are **not** followed,
so the app sees SIP's `303` answers exactly as over Wi-Fi.

## Security

* Pairing PIN (6 digits, random, shown on the QR label, regenerable): proves the phone has seen the
  label. Each nonce allows one attempt; 5 wrong PINs lock authentication for 60 s.
* The SIP passphrase (if enabled) is still checked by SIP on every request.
* v1 does not enable BLE link-layer encryption (no OS pairing dialog). Traffic, including the SIP
  passphrase, can be sniffed by someone within radio range during a session. A next step is to mark
  the characteristics as `encrypt-write/encrypt-read` on BlueZ and bond once (one system dialog).
* One phone at a time: a new `hello` resets authentication.
