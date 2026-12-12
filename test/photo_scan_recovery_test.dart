import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:privacycam/domain/models.dart';
import 'package:privacycam/services/detection_service.dart';
import 'package:privacycam/services/image_io_service.dart';
import 'package:privacycam/state/providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _ImageIo extends ImageIoService {
  @override
  Future<ImageSession> normalize(String path) async =>
      ImageSession(sourcePath: path, width: 64, height: 80);
}

class _Detector extends DetectionService {
  @override
  Future<List<RedactionItem>> detectFaces(String path, Size size) async =>
      throw PlatformException(code: 'error', message: 'Native detector failed');

  @override
  Future<List<RedactionItem>> detectPeople(String path, Size size) async => [];

  @override
  Future<List<RedactionItem>> detectText(String path, Size size) async => [
    const RedactionItem(
      id: 'phone',
      category: RedactionCategory.phone,
      bounds: Rect.fromLTWH(4, 4, 24, 8),
      selected: true,
      style: RedactionStyle.blackout,
      source: RedactionSource.automatic,
    ),
  ];

  @override
  Future<List<RedactionItem>> detectNumberPlates(
    String path,
    Size size,
  ) async => [];

  @override
  Future<List<RedactionItem>> detectCodes(String path, Size size) async =>
      fail('A narrow photo should bypass the native barcode scanner');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'a detector failure keeps the photo and other detections reviewable',
    () async {
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(preferences),
          proAccessProvider.overrideWithValue(false),
          imageIoProvider.overrideWithValue(_ImageIo()),
          detectionProvider.overrideWithValue(_Detector()),
        ],
      );
      addTearDown(container.dispose);
      await container.read(sessionProvider.notifier).importPath('photo.jpg');

      final batch = container.read(batchProvider);
      expect(batch.items.single.status, BatchItemStatus.needsReview);
      final photo = batch.items.single.session!;
      expect(photo.items.single.category, RedactionCategory.phone);
      expect(photo.scanWarnings, [
        'Face detection could not run.',
        'QR and barcode detection needs a larger photo.',
      ]);
    },
  );
}
