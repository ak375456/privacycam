import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:image/image.dart' as img;
import 'package:privacycam/domain/models.dart';
import 'package:privacycam/presentation/widgets/redaction_style_picker.dart';
import 'package:privacycam/presentation/widgets/sticker_redaction.dart';
import 'package:privacycam/services/export_service.dart';
import 'package:privacycam/state/providers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const pathProvider = MethodChannel('plugins.flutter.io/path_provider');
  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          pathProvider,
          (call) async => call.method == 'getTemporaryDirectory'
              ? Directory.systemTemp.path
              : null,
        );
  });
  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathProvider, null);
  });

  test('sticker styles survive session persistence', () {
    for (final style in [RedactionStyle.emoji, RedactionStyle.flowers]) {
      final item = RedactionItem(
        id: style.name,
        category: RedactionCategory.manual,
        bounds: const Rect.fromLTWH(10, 20, 100, 40),
        selected: true,
        style: style,
        source: RedactionSource.manual,
      );

      final restored = RedactionItemPersistence.fromJson(item.toJson());

      expect(restored.style, style);
      expect(restored.bounds, item.bounds);
    }
  });

  test('exported blackout stays opaque under an overlapping blur', () async {
    final directory = await Directory.systemTemp.createTemp('privacycam_mask_');
    addTearDown(() => directory.delete(recursive: true));
    final source = File('${directory.path}/source.png');
    final raster = img.Image(width: 64, height: 64);
    img.fill(raster, color: img.ColorRgb8(255, 180, 90));
    await source.writeAsBytes(img.encodePng(raster));

    final result = await ExportService().export(
      ImageSession(
        sourcePath: source.path,
        width: 64,
        height: 64,
        items: const [
          RedactionItem(
            id: 'cover',
            category: RedactionCategory.manual,
            bounds: Rect.fromLTWH(26, 26, 10, 10),
            selected: true,
            style: RedactionStyle.blackout,
            source: RedactionSource.manual,
          ),
          RedactionItem(
            id: 'blur',
            category: RedactionCategory.face,
            bounds: Rect.fromLTWH(8, 8, 48, 48),
            selected: true,
            style: RedactionStyle.blur,
            source: RedactionSource.automatic,
          ),
        ],
      ),
      const ExportSettings(blurStrength: 24, pixelSize: 20, format: 'png'),
    );
    final output = File(result.exportPath!);
    addTearDown(output.delete);
    final redacted = img.decodePng(await output.readAsBytes())!;
    final coveredPixel = redacted.getPixel(30, 30);
    expect([coveredPixel.r, coveredPixel.g, coveredPixel.b], [0, 0, 0]);
    expect(redacted.getPixel(4, 4).r, 255);
  });

  testWidgets('emoji and flower sticker previews are available', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Row(
          children: [
            SizedBox(
              width: 120,
              height: 60,
              child: StickerRedaction(style: RedactionStyle.emoji),
            ),
            SizedBox(
              width: 120,
              height: 60,
              child: StickerRedaction(style: RedactionStyle.flowers),
            ),
          ],
        ),
      ),
    );

    expect(find.byType(StickerRedaction), findsNWidgets(2));
    expect(
      find.descendant(
        of: find.byType(StickerRedaction),
        matching: find.byType(CustomPaint),
      ),
      findsNWidgets(2),
    );
  });

  testWidgets('heart and flower share one Emoji style section', (tester) async {
    RedactionStyle? selected;
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: RedactionStylePicker(
              value: RedactionStyle.blackout,
              onChanged: (value) => selected = value,
            ),
          ),
        ),
      ),
    );

    expect(find.text('Emoji'), findsOneWidget);
    expect(find.text('Flowers'), findsNothing);

    await tester.tap(find.text('Emoji'));
    await tester.pumpAndSettle();
    expect(find.text('💛  Heart'), findsOneWidget);
    expect(find.text('🌸  Flower'), findsOneWidget);

    await tester.tap(find.text('🌸  Flower'));
    await tester.pumpAndSettle();
    expect(selected, RedactionStyle.flowers);
    expect(find.text('Emoji'), findsOneWidget);
    expect(find.text('Flowers'), findsNothing);
  });

  testWidgets('emoji styles open the Pro paywall before selection', (
    tester,
  ) async {
    late final GoRouter router;
    router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => Scaffold(
            body: RedactionStylePicker(
              value: RedactionStyle.blackout,
              onChanged: (_) {},
            ),
          ),
        ),
        GoRoute(
          path: '/pro',
          builder: (context, state) => Scaffold(
            body: TextButton(
              onPressed: () => context.pop(true),
              child: const Text('Unlock test Pro'),
            ),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [proAccessProvider.overrideWithValue(false)],
        child: MaterialApp.router(routerConfig: router),
      ),
    );

    expect(find.text('Emoji · Pro'), findsOneWidget);
    await tester.tap(find.text('Emoji · Pro'));
    await tester.pumpAndSettle();
    expect(find.text('Unlock test Pro'), findsOneWidget);

    await tester.tap(find.text('Unlock test Pro'));
    await tester.pumpAndSettle();
    expect(find.text('Choose emoji'), findsOneWidget);
    expect(find.text('💛  Heart'), findsOneWidget);
    expect(find.text('🌸  Flower'), findsOneWidget);
  });

  test('sticker covers are flattened into exported images', () async {
    final source = File(
      '${Directory.systemTemp.path}/privacycam_flower_source_${DateTime.now().microsecondsSinceEpoch}.png',
    );
    final original = img.Image(width: 100, height: 100);
    img.fill(original, color: img.ColorRgba8(255, 255, 255, 255));
    await source.writeAsBytes(img.encodePng(original));
    addTearDown(() async {
      if (await source.exists()) await source.delete();
    });
    for (final style in [RedactionStyle.emoji, RedactionStyle.flowers]) {
      final session = ImageSession(
        sourcePath: source.path,
        width: 100,
        height: 100,
        items: [
          RedactionItem(
            id: style.name,
            category: RedactionCategory.manual,
            bounds: const Rect.fromLTWH(20, 20, 60, 40),
            selected: true,
            style: style,
            source: RedactionSource.manual,
          ),
        ],
      );
      final rendered = await ExportService().preview(
        session,
        const ExportSettings(),
      );
      addTearDown(() async {
        final preview = File(rendered.previewPath!);
        if (await preview.exists()) await preview.delete();
      });
      final exported = img.decodeImage(
        await File(rendered.previewPath!).readAsBytes(),
      )!;
      final covered = exported.getPixel(50, 40);
      final untouched = exported.getPixel(5, 5);

      expect(
        [covered.r, covered.g, covered.b],
        isNot(equals([untouched.r, untouched.g, untouched.b])),
        reason: style.name,
      );
      expect(covered.a, 255);
    }
  });
}
