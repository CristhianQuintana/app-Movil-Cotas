/// Parsers tolerantes a formatos XUI / backend (epoch, ISO, snake_case).
abstract final class FlexibleParsers {
  static String? string(Object? value) {
    if (value is! String) {
      return null;
    }
    final trimmed = value.trim();
    if (trimmed.isEmpty || trimmed.toLowerCase() == 'null') {
      return null;
    }
    return trimmed;
  }

  static int? integer(Object? value) {
    if (value is int) {
      return value;
    }
    if (value is num) {
      return value.toInt();
    }
    if (value is String) {
      final trimmed = value.trim();
      if (trimmed.isEmpty) {
        return null;
      }
      return int.tryParse(trimmed);
    }
    return null;
  }

  /// Acepta ISO-8601, epoch segundos/millis (int o string). `0` → null (sin fecha).
  static DateTime? date(Object? value) {
    if (value == null) {
      return null;
    }
    if (value is DateTime) {
      return value.toUtc();
    }
    if (value is int) {
      return _fromEpoch(value);
    }
    if (value is num) {
      return _fromEpoch(value.toInt());
    }
    if (value is String) {
      final trimmed = value.trim();
      if (trimmed.isEmpty ||
          trimmed == '0' ||
          trimmed.toLowerCase() == 'null') {
        return null;
      }
      // XUI suele mandar exp_date como epoch en string; no usar tryParse primero
      // (puede interpretar dígitos largos de forma incorrecta).
      if (RegExp(r'^\d+$').hasMatch(trimmed)) {
        return _fromEpoch(int.parse(trimmed));
      }
      final iso = DateTime.tryParse(trimmed);
      if (iso != null) {
        return iso.toUtc();
      }
      // dd/MM/yyyy o dd-MM-yyyy
      final slash = RegExp(r'^(\d{1,2})[/.-](\d{1,2})[/.-](\d{4})$');
      final match = slash.firstMatch(trimmed);
      if (match != null) {
        final day = int.parse(match.group(1)!);
        final month = int.parse(match.group(2)!);
        final year = int.parse(match.group(3)!);
        return DateTime.utc(year, month, day, 23, 59, 59);
      }
    }
    return null;
  }

  static DateTime? _fromEpoch(int value) {
    if (value <= 0) {
      return null;
    }
    // > year ~ 5138 in seconds would be millis; threshold ~ year 2001 in ms vs sec
    if (value > 100000000000) {
      return DateTime.fromMillisecondsSinceEpoch(value, isUtc: true);
    }
    return DateTime.fromMillisecondsSinceEpoch(value * 1000, isUtc: true);
  }

  static Object? first(Map<dynamic, dynamic> json, List<String> keys) {
    for (final key in keys) {
      if (json.containsKey(key) && json[key] != null) {
        return json[key];
      }
    }
    return null;
  }
}
