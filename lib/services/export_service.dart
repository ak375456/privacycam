import 'dart:io';
import 'dart:developer' as developer;
import 'dart:isolate';
import 'dart:math';
import 'dart:ui' show Offset, Rect;

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

import '../core/sticker_geometry.dart';
import '../domain/models.dart';
import '../domain/photo_filename.dart';
import 'image_io_service.dart';

class ExportService {
  Future<ImageSession> preview(
    ImageSession session,
    ExportSettings settings,
  ) async {
    try {
      final directory = await getTemporaryDirectory();
      final path =
          '${directory.path}/PrivacyCam_preview_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final rendered = await Isolate.run(
        () => ExportService()._render(
          session,
          settings,
          path,
          false,
          maximumSide: 1400,
          jpegQuality: 88,
          verifyMetadata: false,
        ),
      );
      if (!rendered) {
        throw const ImageIoException('The preview could not be verified.');
      }
      return session.copyWith(
        previewPath: path,
        clearExport: true,
        metadataRemoved: false,
      );
    } on ImageIoException {
      rethrow;
    } catch (error, stackTrace) {
      developer.log(
        'Privacy preview rendering failed.',
        name: 'PrivacyCam.Export',
        error: error,
        stackTrace: stackTrace,
      );
      throw const ImageIoException(
        'The privacy preview could not be created. Try again or reduce the blur strength.',
      );
    }
  }

  Future<ImageSession> export(
    ImageSession session,
    ExportSettings settings, {
    String filenamePattern = PhotoFilename.defaultPattern,
    int number = 1,
    DateTime? exportTime,
  }) async {
    File? output;
    var verified = false;
    try {
      final png =
          settings.format == 'png' ||
          (settings.format == 'source' &&
              session.sourcePath.toLowerCase().endsWith('.png'));
      final extension = png ? 'png' : 'jpg';
      final pattern = PhotoFilename.validate(filenamePattern) == null
          ? filenamePattern.trim()
          : PhotoFilename.defaultPattern;
      final sequence = pattern.contains('{number}') ? number : 1;
      final filenameKey =
          '$sequence:${settings.blurStrength}:${settings.pixelSize}:$pattern';
      final existing = session.exportPath;
      if (session.metadataRemoved &&
          session.exportFilenameKey == filenameKey &&
          existing != null &&
          existing.endsWith('.$extension') &&
          await File(existing).exists()) {
        return session;
      }
      final stem = PhotoFilename.stem(
        pattern,
        exportTime ?? DateTime.now(),
        number: sequence,
      );
      output = await _reserveOutput(stem, extension);
      final path = output.path;
      verified = await Isolate.run(
        () => ExportService()._render(session, settings, path, png),
      );
      if (!verified) {
        throw const ImageIoException(
          'Metadata removal could not be verified. Export was stopped.',
        );
      }
      return session.copyWith(
        exportPath: path,
        exportFilenameKey: filenameKey,
        metadataRemoved: true,
      );
    } on ImageIoException {
      rethrow;
    } catch (error, stackTrace) {
      developer.log(
        'Full-resolution export rendering failed.',
        name: 'PrivacyCam.Export',
        error: error,
        stackTrace: stackTrace,
      );
      throw const ImageIoException(
        'The privacy-safe copy could not be created. Try again or reduce the blur strength.',
      );
    } finally {
      if (output != null && !verified) {
        try {
          await output.delete();
        } on FileSystemException catch (error) {
          developer.log('Could not delete failed export.', error: error);
        }
      }
    }
  }

  Future<File> _reserveOutput(String stem, String extension) async {
    final temp = await getTemporaryDirectory();
    final directory = await Directory(
      '${temp.path}/privacycam_exports',
    ).create(recursive: true);
    for (var attempt = 1; ; attempt++) {
      final suffix = attempt == 1
          ? ''
          : '_${attempt.toString().padLeft(2, '0')}';
      final file = File('${directory.path}/$stem$suffix.$extension');
      try {
        return await file.create(exclusive: true);
      } on PathExistsException {
        continue;
      }
    }
  }

  bool _render(
    ImageSession session,
    ExportSettings settings,
    String outputPath,
    bool png, {
    int? maximumSide,
    int jpegQuality = 95,
    bool verifyMetadata = true,
  }) {
    var decoded = img.decodeImage(File(session.sourcePath).readAsBytesSync());
    if (decoded == null) {
      throw const ImageIoException('The working image could not be read.');
    }

    var items = session.items;
    var strokes = session.strokes;
    var renderScale = 1.0;
    final sourceLargestSide = max(decoded.width, decoded.height);
    if (maximumSide != null && sourceLargestSide > maximumSide) {
      final scale = maximumSide / sourceLargestSide;
      renderScale = scale;
      decoded = img.copyResize(
        decoded,
        width: max(1, (decoded.width * scale).round()),
        height: max(1, (decoded.height * scale).round()),
        interpolation: img.Interpolation.average,
      );
      items = [
        for (final item in items)
          item.copyWith(
            bounds: Rect.fromLTRB(
              item.bounds.left * scale,
              item.bounds.top * scale,
              item.bounds.right * scale,
              item.bounds.bottom * scale,
            ),
          ),
      ];
      strokes = [
        for (final stroke in strokes)
          BrushStroke(
            id: stroke.id,
            points: [for (final point in stroke.points) point * scale],
            size: stroke.size * scale,
            style: stroke.style,
          ),
      ];
    }

    var output = decoded;
    // Blackout takes precedence anywhere effects overlap.
    for (final blackout in [false, true]) {
      for (final item in items) {
        if (item.selected &&
            (item.style == RedactionStyle.blackout) == blackout) {
          output = _applyRect(output, item, settings, renderScale);
        }
      }
      for (final stroke in strokes) {
        if ((stroke.style == RedactionStyle.blackout) == blackout) {
          output = _applyStroke(output, stroke, settings, renderScale);
        }
      }
    }
    output.exif.clear();
    output.iccProfile = null;
    output.textData = null;
    output.extraChannels = null;
    final bytes = png
        ? img.encodePng(output)
        : img.encodeJpg(output, quality: jpegQuality);
    File(outputPath).writeAsBytesSync(bytes, flush: true);
    if (!verifyMetadata) return bytes.isNotEmpty;
    final verified = img.decodeImage(File(outputPath).readAsBytesSync());
    return verified != null && verified.exif.isEmpty;
  }

  /// Returns a pixel-identical working image with optional metadata removed.
  img.Image withoutMetadata(img.Image source) {
    final clean = img.Image.from(source, noAnimation: true);
    clean.exif.clear();
    clean.iccProfile = null;
    clean.textData = null;
    clean.extraChannels = null;
    return clean;
  }

  img.Image _applyRect(
    img.Image image,
    RedactionItem item,
    ExportSettings settings,
    double renderScale,
  ) {
    final x = item.bounds.left.floor().clamp(0, image.width - 1);
    final y = item.bounds.top.floor().clamp(0, image.height - 1);
    final w = (item.bounds.right.ceil() - x).clamp(1, image.width - x);
    final h = (item.bounds.bottom.ceil() - y).clamp(1, image.height - y);
    if (_isSticker(item.style)) {
      _drawStickerCover(
        image,
        style: item.style,
        x: x,
        y: y,
        width: w,
        height: h,
      );
      return image;
    }
    if (item.style == RedactionStyle.blackout) {
      img.fillRect(
        image,
        x1: x,
        y1: y,
        x2: x + w - 1,
        y2: y + h - 1,
        color: img.ColorRgba8(0, 0, 0, 255),
      );
      return image;
    }
    var region = img.copyCrop(image, x: x, y: y, width: w, height: h);
    if (item.style == RedactionStyle.blur) {
      if (item.category == RedactionCategory.face) {
        // Remove identifying facial detail on a tiny buffer. This is both
        // stronger and dramatically faster than blurring a full-size face.
        final normalizedStrength = ((settings.blurStrength - 2) / 62).clamp(
          0.0,
          1.0,
        );
        final detailAcrossLargestSide = (22 - normalizedStrength * 14)
            .round()
            .clamp(8, 22);
        final largestSide = max(w, h);
        final reducedWidth = max(
          4,
          (w / largestSide * detailAcrossLargestSide).round(),
        );
        final reducedHeight = max(
          4,
          (h / largestSide * detailAcrossLargestSide).round(),
        );
        region = img.copyResize(
          region,
          width: reducedWidth,
          height: reducedHeight,
          interpolation: img.Interpolation.average,
        );
        region = _safeGaussianBlur(
          region,
          radius: (1 + normalizedStrength * 4).round().clamp(1, 5),
        );
        region = img.copyResize(
          region,
          width: w,
          height: h,
          interpolation: img.Interpolation.cubic,
        );
      } else {
        region = _safeGaussianBlur(
          region,
          radius: (settings.blurStrength * renderScale).round().clamp(2, 64),
        );
      }
    } else {
      // QR modules can survive small cosmetic pixel blocks. Force a block
      // large enough to merge several modules and make the code unreadable.
      final requestedBlock = (settings.pixelSize * renderScale).round().clamp(
        4,
        160,
      );
      final privacyMinimum = switch (item.category) {
        RedactionCategory.qrCode => (min(w, h) / 12).ceil().clamp(12, 160),
        RedactionCategory.numberPlate => (min(w, h) / 5).ceil().clamp(10, 160),
        RedactionCategory.person => (min(w, h) / 20).ceil().clamp(10, 160),
        _ => 4,
      };
      final block = max(requestedBlock, privacyMinimum);
      final small = img.copyResize(
        region,
        width: max(1, w ~/ block),
        height: max(1, h ~/ block),
        interpolation: img.Interpolation.nearest,
      );
      region = img.copyResize(
        small,
        width: w,
        height: h,
        interpolation: img.Interpolation.nearest,
      );
    }
    img.compositeImage(image, region, dstX: x, dstY: y);
    return image;
  }

  img.Image _applyStroke(
    img.Image image,
    BrushStroke stroke,
    ExportSettings settings,
    double renderScale,
  ) {
    if (stroke.points.isEmpty) return image;
    if (_isSticker(stroke.style)) {
      final base = stroke.style == RedactionStyle.emoji
          ? img.ColorRgba8(255, 201, 40, 255)
          : img.ColorRgba8(255, 90, 31, 255);
      _drawStroke(image, stroke, base);
      final stickerSize = max(10, stroke.size.round());
      final step = max(1, (stroke.points.length / 24).ceil());
      for (var i = 0; i < stroke.points.length; i += step) {
        final point = stroke.points[i];
        _drawSticker(
          image,
          stroke.style,
          point.dx.round(),
          point.dy.round(),
          stickerSize,
          alternate: (i ~/ step).isOdd,
        );
      }
      return image;
    }
    if (stroke.style == RedactionStyle.blackout) {
      _drawStroke(image, stroke, img.ColorRgba8(0, 0, 0, 255));
      return image;
    }
    final padding = (stroke.size / 2).ceil() + 2;
    final left = (stroke.points.map((p) => p.dx).reduce(min).floor() - padding)
        .clamp(0, image.width - 1);
    final top = (stroke.points.map((p) => p.dy).reduce(min).floor() - padding)
        .clamp(0, image.height - 1);
    final right = (stroke.points.map((p) => p.dx).reduce(max).ceil() + padding)
        .clamp(left + 1, image.width);
    final bottom = (stroke.points.map((p) => p.dy).reduce(max).ceil() + padding)
        .clamp(top + 1, image.height);
    final width = right - left;
    final height = bottom - top;
    var altered = img.copyCrop(
      image,
      x: left,
      y: top,
      width: width,
      height: height,
    );
    if (stroke.style == RedactionStyle.blur) {
      altered = _safeGaussianBlur(
        altered,
        radius: (settings.blurStrength * renderScale).round().clamp(2, 50),
      );
    } else {
      final block = (settings.pixelSize * renderScale).round().clamp(4, 80);
      altered = img.copyResize(
        img.copyResize(
          altered,
          width: max(1, width ~/ block),
          height: max(1, height ~/ block),
          interpolation: img.Interpolation.nearest,
        ),
        width: width,
        height: height,
        interpolation: img.Interpolation.nearest,
      );
    }
    final mask = img.Image(width: width, height: height, numChannels: 1);
    final localStroke = BrushStroke(
      id: stroke.id,
      points: [
        for (final p in stroke.points)
          p - Offset(left.toDouble(), top.toDouble()),
      ],
      size: stroke.size,
      style: stroke.style,
    );
    _drawStroke(mask, localStroke, img.ColorUint8.fromList([255]));
    img.compositeImage(image, altered, dstX: left, dstY: top, mask: mask);
    return image;
  }

  /// The image package's Gaussian kernel reflects pixels at the crop edge.
  /// A radius equal to or larger than a very narrow crop can reflect beyond
  /// the crop a second time and throw a RangeError. Detected text and card
  /// details frequently become only a few pixels tall in the quick preview,
  /// so keep the kernel inside both dimensions instead of reporting the
  /// resulting bounds error as an out-of-memory failure.
  img.Image _safeGaussianBlur(img.Image image, {required int radius}) {
    final maximumRadius = min(image.width, image.height) - 1;
    if (maximumRadius < 1) return image;
    return img.gaussianBlur(image, radius: radius.clamp(1, maximumRadius));
  }

  void _drawStroke(img.Image image, BrushStroke stroke, img.Color color) {
    final radius = max(1, stroke.size ~/ 2);
    for (var i = 0; i < stroke.points.length; i++) {
      final p = stroke.points[i];
      img.drawCircle(
        image,
        x: p.dx.round(),
        y: p.dy.round(),
        radius: radius,
        color: color,
        antialias: true,
      );
      if (i > 0) {
        final a = stroke.points[i - 1];
        img.drawLine(
          image,
          x1: a.dx.round(),
          y1: a.dy.round(),
          x2: p.dx.round(),
          y2: p.dy.round(),
          color: color,
          thickness: radius * 2,
          antialias: true,
        );
      }
    }
  }

  void _drawStickerCover(
    img.Image image, {
    required RedactionStyle style,
    required int x,
    required int y,
    required int width,
    required int height,
  }) {
    final stickerSize = min(
      height * .94,
      width.toDouble(),
    ).round().clamp(8, max(8, max(width, height))).toInt();
    final count = width <= stickerSize * 1.35
        ? 1
        : max(1, (width / max(1, stickerSize * .82)).ceil());
    final spacing = width / count;
    for (var i = 0; i < count; i++) {
      _drawSticker(
        image,
        style,
        (x + spacing * (i + .5)).round(),
        y + height ~/ 2,
        stickerSize,
        alternate: i.isOdd,
      );
    }
  }

  void _drawSticker(
    img.Image image,
    RedactionStyle style,
    int centerX,
    int centerY,
    int size, {
    required bool alternate,
  }) {
    if (style == RedactionStyle.emoji) {
      _drawHeart(image, centerX, centerY, size);
    } else {
      _drawFlower(
        image,
        centerX,
        centerY,
        max(2, (size * .25).round()),
        alternate: alternate,
      );
    }
  }

  void _drawHeart(img.Image image, int centerX, int centerY, int size) {
    final vertices = [
      for (final point in heartStickerPoints(
        Offset(centerX.toDouble(), centerY.toDouble()),
        size.toDouble(),
      ))
        img.Point(point.dx.round(), point.dy.round()),
    ];
    img.fillPolygon(
      image,
      vertices: vertices,
      color: img.ColorRgba8(255, 201, 40, 255),
    );
    img.drawPolygon(
      image,
      vertices: vertices,
      color: img.ColorRgba8(232, 169, 0, 255),
      antialias: true,
      thickness: max(1, size * .025),
    );
  }

  void _drawFlower(
    img.Image image,
    int centerX,
    int centerY,
    int radius, {
    required bool alternate,
  }) {
    final petal = alternate
        ? img.ColorRgba8(231, 84, 128, 255)
        : img.ColorRgba8(255, 90, 31, 255);
    final center = img.ColorRgba8(255, 228, 168, 255);
    for (var i = 0; i < 6; i++) {
      final angle = i * pi / 3;
      img.fillCircle(
        image,
        x: centerX + (cos(angle) * radius).round(),
        y: centerY + (sin(angle) * radius).round(),
        radius: max(1, (radius * .88).round()),
        color: petal,
        antialias: true,
      );
    }
    img.fillCircle(
      image,
      x: centerX,
      y: centerY,
      radius: max(1, (radius * .74).round()),
      color: center,
      antialias: true,
    );
  }

  bool _isSticker(RedactionStyle style) =>
      style == RedactionStyle.emoji || style == RedactionStyle.flowers;

  Future<bool> verifyMetadataRemoved(String path) async {
    final decoded = img.decodeImage(await File(path).readAsBytes());
    return decoded != null && decoded.exif.isEmpty;
  }
}
