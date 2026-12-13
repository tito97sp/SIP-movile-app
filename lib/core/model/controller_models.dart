import 'program.dart';

int _int(Object? v, [int d = 0]) => v is num ? v.toInt() : int.tryParse('$v') ?? d;
List<int> _ints(Object? v) => v is List ? [for (final x in v) _int(x)] : <int>[];

/// `/jc` – live controller state.
class ControllerSettings {
  ControllerSettings(Map<String, dynamic> j)
      : deviceTime = _int(j['devt']),
        boards = _int(j['nbrd'], 1),
        enabled = _int(j['en']) != 0,
        rainDelayHours = _int(j['rd']),
        rainDelayUntil = _int(j['rdst']),
        rainSensed = _int(j['rs']) != 0,
        manualMode = _int(j['mm']) != 0,
        location = '${j['loc'] ?? ''}',
        cpuTemp = '${j['ct'] ?? ''}',
        tempUnit = '${j['tu'] ?? 'C'}',
        stationBits = _ints(j['sbits']),
        programSchedule = [
          for (final p in (j['ps'] as List? ?? const [])) _ints(p),
        ];

  /// Controller local time as seconds since epoch (SIP keeps local time as "UTC").
  final int deviceTime;
  final int boards;
  final bool enabled;
  final int rainDelayHours;
  final int rainDelayUntil;
  final bool rainSensed;
  final bool manualMode;
  final String location;
  final String cpuTemp;
  final String tempUnit;
  final List<int> stationBits;

  /// Per station: [program id, remaining seconds].
  final List<List<int>> programSchedule;

  int get stations => boards * 8;

  /// Days since epoch on the controller clock (used for interval programs).
  int get daysSinceEpoch => deviceTime ~/ 86400;

  DateTime get deviceDateTime =>
      DateTime.fromMillisecondsSinceEpoch(deviceTime * 1000, isUtc: true);

  bool get rainDelayActive => rainDelayUntil > deviceTime;
  Duration get rainDelayRemaining =>
      Duration(seconds: rainDelayActive ? rainDelayUntil - deviceTime : 0);

  bool stationOn(int sid) {
    final b = sid ~/ 8;
    return b < stationBits.length && stationBits[b] & (1 << (sid % 8)) != 0;
  }
}

enum StationState { on, waiting, off, disabled }

/// One row of `/api/status` (stations hidden in SIP are not included).
class StationStatus {
  StationStatus(Map<String, dynamic> j)
      : sid = _int(j['station']),
        name = '${j['name'] ?? ''}',
        state = switch (j['status']) {
          'on' => StationState.on,
          'waiting' => StationState.waiting,
          'off' => StationState.off,
          _ => StationState.disabled,
        },
        reason = '${j['reason'] ?? ''}',
        isMaster = _int(j['master']) != 0,
        programName = '${j['programName'] ?? ''}',
        remainingSec = _int(j['remaining']);

  final int sid;
  final String name;
  final StationState state;

  /// program | master | rain_delay | rain_sensed | system_off | ''
  final String reason;
  final bool isMaster;
  final String programName;
  final int remainingSec;

  static List<StationStatus> listFrom(List<dynamic> j) => [
        for (final e in j.skip(1)) StationStatus(e as Map<String, dynamic>),
      ];
}

/// `/jo` – options summary.
class ControllerOptions {
  ControllerOptions(Map<String, dynamic> j)
      : firmware = '${j['fwv'] ?? ''}',
        sequential = _int(j['seq'], 1) != 0,
        stationDelay = _int(j['sdt']),
        master = _int(j['mas']),
        masterOnDelay = _int(j['mton']),
        masterOffDelay = _int(j['mtof']),
        useRainSensor = _int(j['urs']) != 0,
        rainSensorNormallyOpen = _int(j['rso'], 1) != 0,
        waterLevel = _int(j['wl'], 100),
        passphraseRequired = _int(j['upas']) != 0,
        logging = _int(j['lg'], 1) != 0;

  final String firmware;
  final bool sequential;
  final int stationDelay;
  final int master;
  final int masterOnDelay;
  final int masterOffDelay;
  final bool useRainSensor;
  final bool rainSensorNormallyOpen;
  final int waterLevel;
  final bool passphraseRequired;
  final bool logging;
}

/// `/jn` – station names and per-station flags (bitmasks per board).
class StationInfo {
  StationInfo(Map<String, dynamic> j)
      : names = [for (final n in (j['snames'] as List? ?? const [])) '$n'],
        ignoreRain = _ints(j['ignore_rain']),
        masterOperation = _ints(j['masop']),
        disabled = _ints(j['stn_dis']),
        maxNameLength = _int(j['maxlen'], 32);

  final List<String> names;
  final List<int> ignoreRain;
  final List<int> masterOperation;
  final List<int> disabled;
  final int maxNameLength;

  static bool bit(List<int> mask, int sid) {
    final b = sid ~/ 8;
    return b < mask.length && mask[b] & (1 << (sid % 8)) != 0;
  }

  String nameOf(int sid) => sid < names.length ? names[sid] : 'S${(sid + 1).toString().padLeft(2, '0')}';
}

/// One record from `/api/log?date=YYYY-MM-DD`.
class LogEntry {
  LogEntry(Map<String, dynamic> j)
      : program = '${j['program'] ?? ''}',
        station = _int(j['station']),
        duration = '${j['duration'] ?? ''}',
        start = '${j['start'] ?? ''}',
        date = '${j['date'] ?? ''}';

  final String program;
  final int station;
  final String duration;
  final String start;
  final String date;
}

/// Full configuration document (`/api/v1/config`), also the offline file
/// format used for backups and – in future releases – batch configuration.
class ConfigSnapshot {
  ConfigSnapshot(this.raw);

  static const format = 'sip-config';
  static const version = 1;

  final Map<String, dynamic> raw;

  bool get isValid => raw['format'] == format && _int(raw['version'], 99) <= version;
  int get exportedAt => _int(raw['exported_at']);
  Map<String, dynamic> get device => (raw['device'] as Map?)?.cast<String, dynamic>() ?? {};
  Map<String, dynamic> get options => (raw['options'] as Map?)?.cast<String, dynamic>() ?? {};
  Map<String, dynamic> get stations => (raw['stations'] as Map?)?.cast<String, dynamic>() ?? {};
  List<Program> get programs =>
      [for (final p in (raw['programs'] as List? ?? const [])) Program(p as Map<String, dynamic>)];

  String get deviceName => '${device['name'] ?? options['name'] ?? ''}';
  String get deviceId => '${device['id'] ?? ''}';
  int get boards => _int(options['nbrd'], 1);
  bool get individualDurations => _int(options['idd']) != 0;

  /// Document containing only the sections to send to the controller.
  Map<String, dynamic> importDocument({bool options = true, bool stations = true, bool programs = true}) => {
        'format': format,
        'version': version,
        if (options) 'options': this.options,
        if (stations) 'stations': this.stations,
        if (programs) 'programs': raw['programs'] ?? [],
      };
}
