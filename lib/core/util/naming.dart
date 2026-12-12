import 'formatters.dart';

/// File-name template engine.
///
/// Tokens:
/// - `{name}` — sanitised source base name (extension removed)
/// - `{index}` — 1-based frame index, zero-padded to the width of [total]
///   (minimum 2 digits), e.g. `01`, `042`
/// - `{index:4}` — explicit zero-pad width
/// - `{time}` — frame timecode, filename-safe (`01m02s500ms`)
/// - `{ext}` — output extension without dot
///
/// When the template has no `{ext}`, the extension is appended.
String applyNameTemplate(
  String template, {
  required String sourceBaseName,
  required int index,
  required int total,
  required int timestampMs,
  required String extension,
}) {
  final ext = extension.replaceAll('.', '').toLowerCase();
  final name = sanitizeBaseName(sourceBaseName);
  final defaultWidth = total.toString().length < 2
      ? 2
      : total.toString().length;

  final rendered = template.replaceAllMapped(RegExp(r'\{(\w+)(?::(\d+))?\}'), (
    match,
  ) {
    final token = match.group(1)!;
    final widthArg = match.group(2);
    return switch (token) {
      'name' => name,
      'index' => index.toString().padLeft(
        widthArg != null ? int.parse(widthArg) : defaultWidth,
        '0',
      ),
      'time' => formatFileTime(timestampMs),
      'ext' => ext,
      _ => match.group(0)!,
    };
  });

  final withExt = rendered.contains('{ext}') || _templateHasExt(template)
      ? rendered
      : '$rendered.$ext';
  return sanitizeFileName(withExt);
}

bool _templateHasExt(String template) =>
    template.toLowerCase().contains('{ext}');

/// Filename-safe timecode: `01m02s500ms` (`01h02m03s004ms` past an hour).
String formatFileTime(int ms) {
  final clamped = ms < 0 ? 0 : ms;
  final hours = clamped ~/ 3600000;
  final minutes = (clamped % 3600000) ~/ 60000;
  final seconds = (clamped % 60000) ~/ 1000;
  final millis = clamped % 1000;
  final m = minutes.toString().padLeft(2, '0');
  final s = seconds.toString().padLeft(2, '0');
  final mmm = millis.toString().padLeft(3, '0');
  final core = '${m}m${s}s${mmm}ms';
  return hours > 0 ? '${hours.toString().padLeft(2, '0')}h$core' : core;
}

/// Strips path + extension and filesystem-illegal characters from a source
/// name, keeping Unicode (non-Latin names stay intact).
String sanitizeBaseName(String raw) {
  var name = raw.trim();
  // Drop directories (both separators; user files may come from Windows).
  name = name.split(RegExp(r'[/\\]')).last;
  // Drop the last extension.
  final dot = name.lastIndexOf('.');
  if (dot > 0) name = name.substring(0, dot);
  name = _sanitize(name);
  if (name.isEmpty) return 'video';
  return _truncate(name, 80);
}

/// Removes characters illegal on common filesystems and collapses
/// whitespace, without touching letters/digits of any script.
String sanitizeFileName(String raw) {
  return _truncate(_sanitize(raw), 180);
}

String _sanitize(String input) {
  final cleaned = input
      .replaceAll(RegExp(r'[\\/:*?"<>|\u0000-\u001f\u007f]'), '_')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim()
      .replaceAll(RegExp(r'^[.\s]+'), '')
      .replaceAll(RegExp(r'[\s.]+$'), '');
  return cleaned.isEmpty ? 'video' : cleaned;
}

String _truncate(String input, int maxRunes) {
  if (input.runes.length <= maxRunes) return input;
  return String.fromCharCodes(input.runes.take(maxRunes)).trim();
}

/// Formats a timestamp for human display in the UI (`mm:ss.mmm`).
String displayTimecode(int ms) => formatTimecode(ms);
