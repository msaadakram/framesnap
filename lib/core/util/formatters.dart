// Timecode / size formatting helpers. All pure and unit-tested.

/// `mm:ss.mmm`, or `hh:mm:ss.mmm` at one hour and beyond.
String formatTimecode(int ms) {
  final clamped = ms < 0 ? 0 : ms;
  final hours = clamped ~/ 3600000;
  final minutes = (clamped % 3600000) ~/ 60000;
  final seconds = (clamped % 60000) ~/ 1000;
  final millis = clamped % 1000;
  final mm = minutes.toString().padLeft(2, '0');
  final ss = seconds.toString().padLeft(2, '0');
  final mmm = millis.toString().padLeft(3, '0');
  return hours > 0
      ? '${hours.toString().padLeft(2, '0')}:$mm:$ss.$mmm'
      : '$mm:$ss.$mmm';
}

/// `m:ss` clock display (no millis), `h:mm:ss` beyond an hour.
String formatClock(int ms) {
  final clamped = ms < 0 ? 0 : ms;
  final totalSeconds = clamped ~/ 1000;
  final hours = totalSeconds ~/ 3600;
  final minutes = (totalSeconds % 3600) ~/ 60;
  final seconds = totalSeconds % 60;
  final ss = seconds.toString().padLeft(2, '0');
  if (hours > 0) {
    return '$hours:${minutes.toString().padLeft(2, '0')}:$ss';
  }
  return '$minutes:$ss';
}

/// Short human duration for estimates (e.g. `1:05`, `12s`).
String formatShortDuration(int ms) {
  if (ms < 1000) return '<1s';
  return formatClock(ms);
}

/// Parses `mm:ss.mmm`, `hh:mm:ss.mmm`, `ss.mmm`, `mm:ss`, `ss` …
/// Returns milliseconds, or null when the text is not a timecode.
int? parseTimecode(String raw) {
  final text = raw.trim();
  if (text.isEmpty) return null;
  final parts = text.split(':');
  if (parts.length > 3) return null;

  double parsePart(String part, {required bool allowFraction}) {
    final normalized = part.replaceAll(',', '.');
    final value = double.tryParse(normalized);
    if (value == null || value < 0) return -1;
    if (!allowFraction && normalized.contains('.')) return -1;
    return value;
  }

  var totalMs = 0.0;
  for (var i = 0; i < parts.length; i++) {
    final isLast = i == parts.length - 1;
    final value = parsePart(parts[i], allowFraction: isLast);
    if (value < 0) return null;
    // Bounds: minutes/seconds components below the top must be < 60 when
    // there is a higher component (e.g. "1:75" is invalid).
    if (!isLast && i > 0 && value >= 60) return null;
    if (isLast && parts.length > 1 && value >= 60) return null;
    final multiplier = switch (parts.length - i) {
      3 => 3600000.0,
      2 => 60000.0,
      _ => 1000.0,
    };
    totalMs += value * multiplier;
  }
  return totalMs.round();
}

/// Parses a pasted list of timecodes (comma, newline, semicolon or space
/// separated). Invalid entries are skipped and reported via [onInvalid].
List<int> parseTimecodeList(String raw, {void Function(String)? onInvalid}) {
  final tokens = raw.split(RegExp(r'[\s,;]+')).where((t) => t.isNotEmpty);
  final result = <int>[];
  for (final token in tokens) {
    final parsed = parseTimecode(token);
    if (parsed == null) {
      onInvalid?.call(token);
    } else {
      result.add(parsed);
    }
  }
  return result;
}

/// `1.2 MB`, `847 KB`, `512 B` — binary units, one decimal when >= 10 KB.
String formatBytes(int bytes) {
  if (bytes < 0) return '0 B';
  const units = ['B', 'KB', 'MB', 'GB', 'TB'];
  var value = bytes.toDouble();
  var unit = 0;
  while (value >= 1024 && unit < units.length - 1) {
    value /= 1024;
    unit++;
  }
  if (unit == 0) return '$bytes B';
  final text = value >= 100
      ? value.toStringAsFixed(0)
      : value >= 10
      ? value.toStringAsFixed(1)
      : value.toStringAsFixed(2).replaceAll(RegExp(r'0$'), '');
  return '$text ${units[unit]}';
}
