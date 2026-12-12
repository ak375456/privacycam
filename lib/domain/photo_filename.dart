import 'dart:convert';

class PhotoFilename {
  static const defaultPattern = 'PrivacyCam_safe_{timestamp}';
  static const placeholders = {
    'Date': '{date}',
    'Time': '{time}',
    'Number': '{number}',
    'Timestamp': '{timestamp}',
  };
  static final _tokens = RegExp(r'\{(date|time|number|timestamp)\}');
  static final _invalidCharacters = RegExp(r'[<>:"/\\|?*\x00-\x1f\x7f]');
  static final _reservedNames = RegExp(
    r'^(CON|PRN|AUX|NUL|COM[1-9¹²³]|LPT[1-9¹²³])(?:\.|$)',
    caseSensitive: false,
  );

  static String? validate(String pattern) {
    final trimmed = pattern.trim();
    if (trimmed.isEmpty) return 'Enter a filename pattern.';
    final literalText = trimmed.replaceAll(_tokens, '');
    if (literalText.contains('{') || literalText.contains('}')) {
      return 'Use the buttons below to insert a supported placeholder.';
    }
    if (_invalidCharacters.hasMatch(trimmed) ||
        trimmed.startsWith('.') ||
        trimmed.endsWith('.') ||
        _reservedNames.hasMatch(trimmed)) {
      return 'This pattern contains characters or a name that files cannot use.';
    }
    if (RegExp(r'\.(jpe?g|png)$', caseSensitive: false).hasMatch(trimmed)) {
      return 'Remove the extension. PrivacyCam adds it automatically.';
    }
    final longestExample = stem(trimmed, DateTime(2026), number: 9999999999);
    if (utf8.encode(longestExample).length > 180) {
      return 'Shorten the pattern to fit within the filename limit.';
    }
    return null;
  }

  static String stem(String pattern, DateTime dateTime, {int number = 1}) {
    String twoDigits(int value) => value.toString().padLeft(2, '0');

    return pattern.trim().replaceAllMapped(_tokens, (match) {
      return switch (match[1]) {
        'date' =>
          '${dateTime.year}-${twoDigits(dateTime.month)}-${twoDigits(dateTime.day)}',
        'time' =>
          '${twoDigits(dateTime.hour)}-${twoDigits(dateTime.minute)}-${twoDigits(dateTime.second)}',
        'number' => twoDigits(number),
        _ => dateTime.millisecondsSinceEpoch.toString(),
      };
    });
  }
}
