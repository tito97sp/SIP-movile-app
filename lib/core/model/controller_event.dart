int _int(Object? v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;

enum EventLevel { info, warning, alert }

/// One entry of the controller's journal (`/api/v1/events`): something that
/// happened while nobody was connected.
class ControllerEvent {
  ControllerEvent(Map<String, dynamic> j)
      : id = _int(j['id']),
        time = DateTime.fromMillisecondsSinceEpoch(_int(j['utc']) * 1000, isUtc: true),
        type = '${j['type'] ?? ''}',
        level = EventLevel.values.where((l) => l.name == j['level']).firstOrNull ?? EventLevel.info,
        data = (j['data'] as Map?)?.cast<String, dynamic>() ?? const {};

  final int id;

  /// When it was recorded (by the controller clock, in UTC).
  final DateTime time;

  /// power_outage, clock_lost, updated, rain_started, rain_stopped, clock_set
  final String type;
  final EventLevel level;
  final Map<String, dynamic> data;

  DateTime? dataTime(String key) =>
      data[key] is num ? DateTime.fromMillisecondsSinceEpoch(_int(data[key]) * 1000, isUtc: true) : null;
}

/// A page of the journal. [log] changes when the journal was reset.
class EventPage {
  EventPage(Map<String, dynamic> j)
      : log = '${j['log'] ?? ''}',
        lastId = _int(j['last_id']),
        events = [for (final e in (j['events'] as List? ?? const [])) ControllerEvent(e as Map<String, dynamic>)];

  final String log;
  final int lastId;
  final List<ControllerEvent> events;
}
