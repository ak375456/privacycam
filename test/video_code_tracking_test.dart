import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:privacycam/domain/models.dart';
import 'package:privacycam/domain/video_models.dart';
import 'package:privacycam/services/detection_service.dart';
import 'package:privacycam/services/video_analysis_service.dart';
import 'package:privacycam/services/video_service.dart';
import 'package:privacycam/state/providers.dart';
import 'package:privacycam/state/video_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeVideoService extends VideoService {
  @override
  Future<List<VideoFrame>> extractFrames(
    String path,
    List<int> timestampsMs, {
    int maximumDimension = 800,
  }) async => [
    for (final timestampMs in timestampsMs)
      VideoFrame(
        timestampMs: timestampMs,
        path: 'frame_$timestampMs.jpg',
        width: 800,
        height: 800,
      ),
  ];

  @override
  Future<void> deleteFrames(Iterable<VideoFrame> frames) async {}
}

class _FakeDetectionService extends DetectionService {
  _FakeDetectionService(this.codeBoundsByTimestamp);

  final Map<int, Rect> codeBoundsByTimestamp;
  final List<int> codeScanTimestamps = [];
  bool failFaceDetection = false;

  int _timestamp(String path) =>
      int.parse(RegExp(r'frame_(\d+)').firstMatch(path)!.group(1)!);

  @override
  Future<List<RedactionItem>> detectFacesVideo(
    String path,
    Size size, {
    required bool verificationPass,
    required bool recoverEdges,
  }) async {
    if (failFaceDetection) {
      throw PlatformException(
        code: 'error',
        message: 'java.lang.NullPointerException',
      );
    }
    return const [];
  }

  @override
  Future<List<RedactionItem>> detectPeople(String path, Size size) async =>
      const [];

  @override
  Future<List<RedactionItem>> detectNumberPlates(
    String path,
    Size size,
  ) async => const [];

  @override
  Future<List<RedactionItem>> detectCodesFast(String path, Size size) async {
    final timestamp = _timestamp(path);
    codeScanTimestamps.add(timestamp);
    final bounds = codeBoundsByTimestamp[timestamp];
    if (bounds == null) return const [];
    return [
      RedactionItem(
        id: 'code_$timestamp',
        category: RedactionCategory.qrCode,
        bounds: bounds,
        selected: true,
        style: RedactionStyle.pixelate,
        source: RedactionSource.automatic,
      ),
    ];
  }
}

Future<List<VideoRedactionTrack>> _analyze(_FakeDetectionService detector) =>
    VideoAnalysisService(
      videoService: _FakeVideoService(),
      detectionService: detector,
    ).analyze(
      const VideoSession(
        sourcePath: '/tmp/source.mp4',
        durationMs: 2400,
        width: 800,
        height: 800,
        hasAudio: false,
      ),
      autoHideCategories: const {RedactionCategory.qrCode},
      faceStyle: RedactionStyle.blur,
      peopleStyle: RedactionStyle.blackout,
      sensitiveStyle: RedactionStyle.blackout,
      onProgress: (_, _) {},
      isCancelled: () => false,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a detector error keeps the recording available for retry', () async {
    SharedPreferences.setMockInitialValues({
      'autoHideCategories': ['face'],
      'autoHideAddressIntroducedV1': true,
    });
    final preferences = await SharedPreferences.getInstance();
    const channel = MethodChannel('app.privacycam/video');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'inspectVideo');
      return {'durationMs': 5000, 'width': 800, 'height': 800};
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final detector = _FakeDetectionService({})..failFaceDetection = true;
    final video = _FakeVideoService();
    addTearDown(video.dispose);
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(preferences),
        detectionProvider.overrideWithValue(detector),
        videoServiceProvider.overrideWithValue(video),
      ],
    );
    addTearDown(container.dispose);
    final controller = container.read(videoEditorProvider.notifier);
    const path = '/tmp/recording.mp4';
    await controller.importPath(path);
    await controller.scan();

    final failed = container.read(videoEditorProvider);
    expect(failed.stage, VideoWorkStage.failed);
    expect(failed.session?.sourcePath, path);
    expect(failed.error, contains('Your video is still here'));
    expect(failed.error, isNot(contains('NullPointerException')));

    detector.failFaceDetection = false;
    await controller.scan();
    final retried = container.read(videoEditorProvider);
    expect(retried.session?.sourcePath, path);
    expect(retried.stage, VideoWorkStage.ready);
    expect(retried.error, isNull);
  });

  test(
    'QR masks cover pre-decode frames and keep a tight exit guard',
    () async {
      final detector = _FakeDetectionService({
        900: const Rect.fromLTRB(560, 600, 680, 720),
        1200: const Rect.fromLTRB(400, 480, 640, 720),
        1500: const Rect.fromLTRB(160, 240, 640, 720),
      });

      final tracks = await _analyze(detector);
      final track = tracks.single;

      expect(detector.codeScanTimestamps, <int>[
        0,
        300,
        600,
        900,
        1200,
        1500,
        1800,
        2100,
        2399,
      ]);
      // A code that first becomes decodable at 900 ms is already covered at
      // 225 ms, including two preceding 300 ms analysis intervals and 75 ms of
      // native extraction tolerance.
      expect(track.startMs, 225);
      expect(track.endMs, 1950);
      expect(track.holds, hasLength(1));
      expect(track.holds.single.startMs, 1500);
      expect(track.holds.single.endMs, 1950);
    },
  );

  test('a sudden code scale jump starts a new precise track', () async {
    final detector = _FakeDetectionService({
      600: const Rect.fromLTRB(360, 360, 440, 440),
      900: const Rect.fromLTRB(280, 280, 520, 520),
    });

    final tracks = await _analyze(detector);

    expect(tracks, hasLength(2));
    expect(
      tracks.every(
        (track) => track.keyframes.any(
          (frame) => frame.timestampMs == 600 || frame.timestampMs == 900,
        ),
      ),
      isTrue,
    );
  });
}
