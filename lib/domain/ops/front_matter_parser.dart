import 'dart:convert';

import 'task_card.dart';

/// Parses the small YAML front-matter subset used by .ops task cards.
/// Supports quoted/plain scalars, inline lists and indented "- item" lists.
class FrontMatterParser {
  const FrontMatterParser();

  TaskCard parseTaskCard(String document) {
    final fields = parse(document);
    String text(String key) => (fields[key] ?? '').toString();
    List<String> list(String key) {
      final value = fields[key];
      if (value is List) return value.whereType<String>().toList(growable: false);
      if (value is String && value.isNotEmpty) return [value];
      return const <String>[];
    }

    final id = text('id').trim();
    final title = text('title').trim();
    if (id.isEmpty || title.isEmpty) {
      throw const FormatException('Task card requires non-empty id and title.');
    }
    final lines = const LineSplitter().convert(document);
    var closing = -1;
    for (var index = 1; index < lines.length; index++) {
      if (lines[index].trim() == '---') {
        closing = index;
        break;
      }
    }
    final body = closing < 0 ? '' : lines.skip(closing + 1).join('\n').trim();
    return TaskCard(
      id: id,
      title: title,
      phase: text('phase'),
      dependsOn: list('depends_on'),
      seat: text('seat'),
      lane: list('lane'),
      frozen: list('frozen'),
      rawState: text('state'),
      pr: text('pr'),
      headSha: text('head_sha'),
      ci: text('ci'),
      evidence: text('evidence'),
      resumeHint: text('resume_hint'),
      updated: text('updated'),
      body: body,
      fields: Map.unmodifiable(fields),
    );
  }

  Map<String, Object?> parse(String document) {
    final lines = const LineSplitter().convert(document);
    if (lines.isEmpty || lines.first.trim() != '---') {
      throw const FormatException('Task card must start with YAML front matter.');
    }
    var closing = -1;
    for (var i = 1; i < lines.length; i++) {
      if (lines[i].trim() == '---') {
        closing = i;
        break;
      }
    }
    if (closing < 0) {
      throw const FormatException('Task card front matter has no closing delimiter.');
    }

    final result = <String, Object?>{};
    String? activeListKey;
    var activeIndent = -1;
    for (var i = 1; i < closing; i++) {
      final line = lines[i];
      if (line.trim().isEmpty || line.trimLeft().startsWith('#')) continue;
      final indent = line.length - line.trimLeft().length;
      final trimmed = line.trim();

      if (trimmed.startsWith('- ')) {
        if (activeListKey == null || indent <= activeIndent) {
          throw FormatException('List item without a parent key at line ' + (i + 1).toString() + '.');
        }
        final current = result[activeListKey];
        if (current is! List<String>) {
          throw FormatException('Invalid list value for "' + activeListKey + '".');
        }
        final item = _scalar(trimmed.substring(2));
        if (item is! String) {
          throw FormatException('List item must be a string at line ' + (i + 1).toString() + '.');
        }
        current.add(item);
        continue;
      }

      final separator = _findSeparator(trimmed);
      if (separator < 1) {
        throw FormatException('Invalid front-matter entry at line ' + (i + 1).toString() + '.');
      }
      final key = trimmed.substring(0, separator).trim();
      if (!RegExp(r'^[A-Za-z_][A-Za-z0-9_]*$').hasMatch(key)) {
        throw FormatException('Invalid front-matter key at line ' + (i + 1).toString() + '.');
      }
      if (result.containsKey(key)) {
        throw FormatException('Duplicate front-matter key "' + key + '".');
      }
      final rawValue = trimmed.substring(separator + 1).trim();
      if (rawValue.isEmpty) {
        result[key] = <String>[];
        activeListKey = key;
        activeIndent = indent;
      } else {
        result[key] = _scalar(rawValue);
        activeListKey = null;
        activeIndent = -1;
      }
    }
    return result;
  }

  int _findSeparator(String line) {
    var quote = '';
    var escaped = false;
    for (var i = 0; i < line.length; i++) {
      final char = line[i];
      if (escaped) {
        escaped = false;
        continue;
      }
      if (quote == '"' && char == r'\') {
        escaped = true;
        continue;
      }
      if ((char == '"' || char == "'") && (quote.isEmpty || quote == char)) {
        quote = quote.isEmpty ? char : '';
        continue;
      }
      if (char == ':' && quote.isEmpty) return i;
    }
    return -1;
  }

  Object? _scalar(String raw) {
    final value = raw.trim();
    if (value == '[]') return <String>[];
    if (value == 'null' || value == '~') return null;
    if (value == 'true') return true;
    if (value == 'false') return false;
    if (value.startsWith('[') && value.endsWith(']')) {
      final inside = value.substring(1, value.length - 1).trim();
      if (inside.isEmpty) return <String>[];
      return _splitInlineList(inside).map(_scalar).whereType<String>().toList();
    }
    if (value.startsWith('"') && value.endsWith('"')) {
      try {
        return jsonDecode(value) as String;
      } on FormatException {
        throw const FormatException('Invalid double-quoted front-matter string.');
      }
    }
    if (value.startsWith("'") && value.endsWith("'")) {
      return value.substring(1, value.length - 1).replaceAll("''", "'");
    }
    return value;
  }

  List<String> _splitInlineList(String value) {
    final result = <String>[];
    var quote = '';
    var start = 0;
    for (var i = 0; i < value.length; i++) {
      final char = value[i];
      if ((char == '"' || char == "'") && (quote.isEmpty || quote == char)) {
        quote = quote.isEmpty ? char : '';
      } else if (char == ',' && quote.isEmpty) {
        result.add(value.substring(start, i).trim());
        start = i + 1;
      }
    }
    result.add(value.substring(start).trim());
    return result;
  }
}
