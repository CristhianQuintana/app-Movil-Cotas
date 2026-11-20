import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('el cliente no incluye secretos de infraestructura', () {
    final files = <File>[
      File('pubspec.yaml'),
      File('ios/Runner/Info.plist'),
      ..._dartAndXml(Directory('lib')),
      ..._dartAndXml(Directory('test')),
      ..._dartAndXml(Directory('android/app/src')),
    ];
    final forbidden = [
      RegExp(r'postgres(ql)?://', caseSensitive: false),
      RegExp('BEGIN (RSA |OPENSSH |EC )?PRIVATE KEY'),
      RegExp('${'XUI'}_${'PASSWORD'}'),
      RegExp('${'XUI'}_${'USERNAME'}'),
      RegExp('AKIA[0-9A-Z]{16}'),
    ];

    final hits = <String>[];
    for (final file in files) {
      if (!file.existsSync()) {
        continue;
      }
      final text = file.readAsStringSync();
      for (final pattern in forbidden) {
        if (pattern.hasMatch(text)) {
          hits.add('${file.path} coincide con $pattern');
        }
      }
    }

    expect(hits, isEmpty);
  });
}

List<File> _dartAndXml(Directory directory) {
  if (!directory.existsSync()) {
    return const [];
  }
  return directory.listSync(recursive: true).whereType<File>().where((file) {
    final path = file.path.replaceAll('\\', '/');
    return path.endsWith('.dart') ||
        path.endsWith('.xml') ||
        path.endsWith('.kt') ||
        path.endsWith('.plist');
  }).toList();
}
