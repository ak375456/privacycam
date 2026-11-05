// Asset preparation for the film: use PrivacyCam's own export renderer.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' show Rect;
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:privacycam/domain/models.dart';
import 'package:privacycam/services/export_service.dart';
import 'package:qr/qr.dart';

class PromoPaths extends PathProviderPlatform {
  @override
  Future<String?> getTemporaryPath() async =>
      Directory('promo/work/exports').absolute.path;
}

RedactionItem mask(
  String id,
  RedactionCategory category,
  Rect bounds,
  RedactionStyle style,
) => RedactionItem(
  id: id,
  category: category,
  bounds: bounds,
  selected: true,
  style: style,
  source: RedactionSource.manual,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'prepare fictional demo media with the actual export service',
    () async {
      await Directory('promo/work/exports').create(recursive: true);
      PathProviderPlatform.instance = PromoPaths();
      final manifest = <String, Object>{};
      Future<void> render(
        String source,
        String output,
        List<RedactionItem> masks, {
        double pixels = 60,
      }) async {
        final bytes = await File(source).readAsBytes();
        final decoded = img.decodeImage(bytes)!;
        final session = ImageSession(
          sourcePath: File(source).absolute.path,
          width: decoded.width,
          height: decoded.height,
          items: masks,
        );
        final result = await ExportService().export(
          session,
          ExportSettings(format: 'png', pixelSize: pixels, blurStrength: 55),
        );
        expect(result.metadataRemoved, isTrue);
        await File(result.exportPath!).copy('promo/assets/$output');
        manifest[output] = {
          'source': source,
          'dimensions': [decoded.width, decoded.height],
          'renderer': 'PrivacyCam ExportService',
          'masks': masks
              .map(
                (m) => {
                  'category': m.category.name,
                  'style': m.style.name,
                  'bounds': [
                    m.bounds.left,
                    m.bounds.top,
                    m.bounds.width,
                    m.bounds.height,
                  ],
                },
              )
              .toList(),
        };
      }

      await render(
        'promo/assets/children-original-v2.png',
        'children-protected-v2.png',
        [
          mask(
            'left-child',
            RedactionCategory.person,
            const Rect.fromLTWH(340, 100, 300, 810),
            RedactionStyle.pixelate,
          ),
          mask(
            'right-child',
            RedactionCategory.person,
            const Rect.fromLTWH(850, 50, 330, 860),
            RedactionStyle.pixelate,
          ),
        ],
        pixels: 72,
      );
      await render('assets/images/4_1.webp', 'faces-protected-v2.png', [
        mask(
          'face1',
          RedactionCategory.face,
          const Rect.fromLTWH(25, 93, 153, 208),
          RedactionStyle.blur,
        ),
        mask(
          'face2',
          RedactionCategory.face,
          const Rect.fromLTWH(230, 167, 160, 216),
          RedactionStyle.blur,
        ),
        mask(
          'face3',
          RedactionCategory.face,
          const Rect.fromLTWH(443, 178, 185, 236),
          RedactionStyle.blur,
        ),
        mask(
          'face4',
          RedactionCategory.face,
          const Rect.fromLTWH(633, 74, 169, 225),
          RedactionStyle.blur,
        ),
        mask(
          'face5',
          RedactionCategory.face,
          const Rect.fromLTWH(836, 150, 175, 236),
          RedactionStyle.blur,
        ),
        mask(
          'face6',
          RedactionCategory.face,
          const Rect.fromLTWH(1042, 112, 158, 255),
          RedactionStyle.blur,
        ),
      ]);
      final qr = QrImage(
        QrCode.fromData(
          data: 'https://example.com/privacycam-demo',
          errorCorrectLevel: QrErrorCorrectLevel.M,
        ),
      );
      final modules = qr.moduleCount;
      const block = 16, quiet = 4;
      final side = (modules + quiet * 2) * block;
      final code = img.Image(width: side, height: side);
      img.fill(code, color: img.ColorRgb8(255, 255, 255));
      for (var r = 0; r < modules; r++)
        for (var c = 0; c < modules; c++) {
          if (qr.isDark(r, c))
            img.fillRect(
              code,
              x1: (c + quiet) * block,
              y1: (r + quiet) * block,
              x2: (c + quiet + 1) * block - 1,
              y2: (r + quiet + 1) * block - 1,
              color: img.ColorRgb8(18, 32, 29),
            );
        }
      await File(
        'promo/assets/qr-original-v2.png',
      ).writeAsBytes(img.encodePng(code));
      await render('promo/assets/qr-original-v2.png', 'qr-protected-v2.png', [
        mask(
          'qr',
          RedactionCategory.qrCode,
          Rect.fromLTWH(
            quiet * block.toDouble(),
            quiet * block.toDouble(),
            modules * block.toDouble(),
            modules * block.toDouble(),
          ),
          RedactionStyle.blackout,
        ),
      ]);
      await File('promo/assets/demo-provenance-v2.json').writeAsString(
        '${const JsonEncoder.withIndent('  ').convert(manifest)}\n',
      );
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
