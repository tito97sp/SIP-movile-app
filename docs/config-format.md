# Configuration document (`sip-config` v1)

Served by `GET /api/v1/config`, accepted by `POST /api/v1/config` (SIP `mobile_bridge` plugin), cached
on the phone after every connection and used for export/import files.

```json
{
  "format": "sip-config",
  "version": 1,
  "exported_at": 1797179551,
  "dse": 20800,
  "device": {"id": "a1b2c3", "name": "Finca Norte", "fwv": "4.1"},
  "options": {"name": "Finca Norte", "loc": "", "tz": 48, "tf": 1, "nbrd": 1, "seq": 1, "sdt": 0,
              "mas": 0, "mton": 0, "mtoff": 0, "wl": 100, "lr": 100, "urs": 0, "rst": 1, "lg": 1,
              "idd": 0, "upas": 0, "tu": "C"},
  "stations": {"names": ["S01", "..."], "ir": [0], "iw": [0], "mo": [0], "show": [255]},
  "programs": [ { "name": "Morning", "enabled": 1, "type": "alldays", "day_mask": 21,
                  "interval_base_day": 0, "start_min": 360, "stop_min": 380, "cycle_min": 0,
                  "duration_sec": [600], "station_mask": [3] } ]
}
```

* `options`, `stations` and `programs` are all optional on import: only the sections present are
  applied, and inside `options` only the keys present. Unknown keys are ignored.
* Programs use SIP's native format. `day_mask` is a weekday bitmask (bit 0 = Monday) or, for
  `type: "interval"`, the absolute phase `days_since_epoch % interval_base_day`, which does not
  drift, so a file stays valid when it is applied days later.
* Station lists (`ir`, `iw`, `mo`, `show`) are one byte per 8-station board.
* Excluded on purpose: HTTP port/IP, language, passphrase, GPIO settings.
* `POST /api/v1/config?dry_run=1` validates without applying. Errors → HTTP 400
  `{"ok":false,"errors":[...]}`. Success → `{"ok":true,"applied":[...],"config":{...}}`.
* Changing `nbrd` (boards) resizes station lists and programs exactly like SIP's options page.

## Batch configuration roadmap

v1 already has: cached copy per controller, export/share, apply file (with dry run).
Next: an offline editor working on the cached document (programs, stations, options), a list of
pending changes per controller, and a "Sync" button that shows a diff, runs a dry run and applies.
