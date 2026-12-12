import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:privacycam/core/theme.dart';
import 'package:privacycam/domain/models.dart';
import 'package:privacycam/domain/photo_filename.dart';
import 'package:privacycam/presentation/screens/photo_filename_screen.dart';
import 'package:privacycam/services/export_service.dart';
import 'package:privacycam/services/image_io_service.dart';
import 'package:privacycam/state/providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('rejects invalid characters, placeholders, and names', () {
    for (final pattern in [
      '../private',
      '{original}',
      '{date',
      'NUL',
      'export.png',
      List.filled(46, '🌻').join(),
    ]) {
      expect(PhotoFilename.validate(pattern), isNotNull, reason: pattern);
    }
    expect(PhotoFilename.validate('Fotos de Sérgio {date}'), isNull);
  });

  test(
    'photo export reserves distinct names and uses the selected format',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'photo_filename_',
      );
      addTearDown(() => directory.delete(recursive: true));
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      const pathProvider = MethodChannel('plugins.flutter.io/path_provider');
      messenger.setMockMethodCallHandler(
        pathProvider,
        (_) async => directory.path,
      );
      addTearDown(() => messenger.setMockMethodCallHandler(pathProvider, null));
      final source = File('${directory.path}/source.png');
      await source.writeAsBytes(img.encodePng(img.Image(width: 8, height: 8)));
      final session = ImageSession(
        sourcePath: source.path,
        width: 8,
        height: 8,
      );
      final exporter = ExportService();
      final time = DateTime(2026, 12, 11, 9, 8, 7);

      final results = await Future.wait([
        for (var index = 0; index < 2; index++)
          exporter.export(
            session,
            const ExportSettings(),
            filenamePattern: '{date} Fotos de Sérgio',
            exportTime: time,
          ),
      ]);
      final files = results.map((result) => File(result.exportPath!)).toList();
      expect(
        files.map((file) => file.uri.pathSegments.last),
        unorderedEquals([
          '2026-12-11 Fotos de Sérgio.png',
          '2026-12-11 Fotos de Sérgio_02.png',
        ]),
      );
      expect(await exporter.verifyMetadataRemoved(files.first.path), isTrue);

      final changed = await exporter.export(
        results.first,
        const ExportSettings(format: 'jpg'),
        filenamePattern: '{number}_redacted_{time}',
        number: 3,
        exportTime: time,
      );
      expect(
        File(changed.exportPath!).uri.pathSegments.last,
        '03_redacted_09-08-07.jpg',
      );

      const gallery = MethodChannel('com.fluttercandies/saver_gallery');
      Object? galleryFilename;
      messenger.setMockMethodCallHandler(gallery, (call) async {
        galleryFilename = (call.arguments as Map)['fileName'];
        return {'isSuccess': true, 'errorMessage': null};
      });
      addTearDown(() => messenger.setMockMethodCallHandler(gallery, null));
      await ImageIoService().saveToGallery(changed.exportPath!);
      expect(galleryFilename, '03_redacted_09-08-07.jpg');
    },
  );

  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    testWidgets(
      'inserts a placeholder and persists the pattern on ${platform.name}',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final preferences = await SharedPreferences.getInstance();
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(preferences),
            ],
            child: MaterialApp(
              theme: privacyCamTheme(platform),
              home: Builder(
                builder: (context) => Scaffold(
                  body: TextButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const PhotoFilenameScreen(),
                      ),
                    ),
                    child: const Text('Open'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byType(
            platform == TargetPlatform.iOS ? CupertinoTextField : TextField,
          ),
          'Redacted_',
        );
        await tester.tap(find.text('Number'));
        await tester.pumpAndSettle();
        expect(find.text('Redacted_01.jpg'), findsOneWidget);
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();
        expect(
          preferences.getString('photoFilenamePattern'),
          'Redacted_{number}',
        );
        expect(find.text('Open'), findsOneWidget);
      },
    );
  }
}
