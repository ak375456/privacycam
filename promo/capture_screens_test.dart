// Production capture harness: real widgets, seeded fictional demo state.
// Run from the repository root with flutter test promo/capture_screens_test.dart.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:privacycam/core/theme.dart';
import 'package:privacycam/domain/models.dart';
import 'package:privacycam/domain/pdf_models.dart';
import 'package:privacycam/presentation/screens/editor_screen.dart';
import 'package:privacycam/presentation/screens/pdf_editor_screen.dart';
import 'package:privacycam/presentation/screens/pdf_review_screen.dart';
import 'package:privacycam/presentation/screens/review_screen.dart';
import 'package:privacycam/state/pdf_providers.dart';
import 'package:privacycam/state/providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DemoPhoto extends SessionController {
  DemoPhoto(this.initial);
  final ImageSession initial;
  @override
  ImageSession? build() => initial;
}

class DemoPdf extends PdfSessionController {
  DemoPdf(this.initial);
  final PdfSession initial;
  @override
  PdfSession? build() => initial;
}

RedactionItem item(
  String id,
  RedactionCategory category,
  Rect bounds, {
  RedactionStyle style = RedactionStyle.blackout,
}) => RedactionItem(
  id: id,
  category: category,
  bounds: bounds,
  selected: true,
  style: style,
  source: RedactionSource.automatic,
);

void main() {
  testWidgets('capture source widgets for the PrivacyCam promo', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.runAsync(() async {
      final loader = FontLoader('Roboto');
      for (final weight in ['Regular', 'Medium', 'Bold', 'Black']) {
        final bytes = await File(
          '/opt/homebrew/share/flutter/bin/cache/artifacts/material_fonts/Roboto-$weight.ttf',
        ).readAsBytes();
        loader.addFont(Future.value(ByteData.sublistView(bytes)));
      }
      await loader.load();
      final icons = await File(
        '/opt/homebrew/share/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
      ).readAsBytes();
      await (FontLoader(
        'MaterialIcons',
      )..addFont(Future.value(ByteData.sublistView(icons)))).load();
    });
    debugPrintSynchronously('Fonts loaded');
    // This widget test is run explicitly from the promo directory.
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({'onboardingDone': true});
    final preferences = await SharedPreferences.getInstance();

    final photo = ImageSession(
      sourcePath: File('assets/images/1_1.webp').absolute.path,
      width: 960,
      height: 1280,
      items: [
        item(
          'plate',
          RedactionCategory.numberPlate,
          const Rect.fromLTWH(375, 831, 222, 58),
          style: RedactionStyle.pixelate,
        ),
      ],
    );
    final pdfImage = ImageSession(
      sourcePath: File('assets/onboarding/pdf_original_1.webp').absolute.path,
      width: 960,
      height: 1358,
      items: [
        item(
          'name',
          RedactionCategory.otherText,
          const Rect.fromLTWH(244, 313, 207, 24),
        ),
        item(
          'phone',
          RedactionCategory.phone,
          const Rect.fromLTWH(589, 314, 170, 24),
        ),
        item(
          'email',
          RedactionCategory.email,
          const Rect.fromLTWH(244, 394, 237, 22),
        ),
        item(
          'address',
          RedactionCategory.address,
          const Rect.fromLTWH(110, 562, 239, 86),
        ),
        item(
          'qr',
          RedactionCategory.qrCode,
          const Rect.fromLTWH(640, 519, 134, 134),
        ),
        item(
          'card',
          RedactionCategory.card,
          const Rect.fromLTWH(110, 1120, 245, 26),
        ),
      ],
    );
    final pdf = PdfSession(
      sourcePath: 'fictional-demo.pdf',
      fileName: 'Personal records.pdf',
      pages: [
        PdfPageSession(
          pageNumber: 1,
          widthPoints: 612,
          heightPoints: 866,
          image: pdfImage,
          scanned: true,
        ),
      ],
      status: PdfWorkStatus.ready,
    );
    await tester.runAsync(() async {
      for (final path in [photo.sourcePath, pdfImage.sourcePath]) {
        final codec = await ui.instantiateImageCodec(
          await File(path).readAsBytes(),
        );
        final frame = await codec.getNextFrame();
        PaintingBinding.instance.imageCache.putIfAbsent(
          FileImage(File(path)),
          () => OneFrameImageStreamCompleter(
            Future.value(ImageInfo(image: frame.image)),
          ),
        );
        codec.dispose();
      }
      await Future<void>.delayed(const Duration(milliseconds: 30));
    });
    debugPrintSynchronously('Images decoded');

    Future<void> capture(String name, Widget screen) async {
      debugPrintSynchronously('Capturing $name');
      final boundaryKey = GlobalKey();
      final theme = privacyCamTheme(TargetPlatform.android);
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            sharedPreferencesProvider.overrideWithValue(preferences),
            sessionProvider.overrideWith(() => DemoPhoto(photo)),
            pdfSessionProvider.overrideWith(() => DemoPdf(pdf)),
            proAccessProvider.overrideWithValue(false),
          ],
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: theme.copyWith(
              textTheme: theme.textTheme.apply(fontFamily: 'Roboto'),
              appBarTheme: theme.appBarTheme.copyWith(
                titleTextStyle: const TextStyle(
                  fontFamily: 'Roboto',
                  fontSize: 22,
                  color: ink,
                  fontWeight: FontWeight.w500,
                ),
              ),
              filledButtonTheme: FilledButtonThemeData(
                style: theme.filledButtonTheme.style!.copyWith(
                  textStyle: const WidgetStatePropertyAll(
                    TextStyle(
                      fontFamily: 'Roboto',
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              outlinedButtonTheme: OutlinedButtonThemeData(
                style: theme.outlinedButtonTheme.style!.copyWith(
                  textStyle: const WidgetStatePropertyAll(
                    TextStyle(
                      fontFamily: 'Roboto',
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
            home: RepaintBoundary(key: boundaryKey, child: screen),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      await tester.runAsync(() async {
        final image =
            await (boundaryKey.currentContext!.findRenderObject()
                    as RenderRepaintBoundary)
                .toImage(pixelRatio: 3);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        final output = File('promo/assets/$name.png');
        await output.parent.create(recursive: true);
        await output.writeAsBytes(bytes!.buffer.asUint8List());
        image.dispose();
      });
      expect(tester.takeException(), isNull);
    }

    await capture('photo-review', const ReviewScreen());
    await capture('photo-editor', const EditorScreen());
    await capture('pdf-review', const PdfReviewScreen());
    await capture('pdf-editor', const PdfEditorScreen());
    await tester.pumpWidget(const SizedBox());
    debugDefaultTargetPlatformOverride = null;
  });
}
