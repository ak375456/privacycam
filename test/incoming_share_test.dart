import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:privacycam/app.dart';
import 'package:privacycam/core/router.dart';
import 'package:privacycam/domain/models.dart';
import 'package:privacycam/state/providers.dart';
import 'package:share_handler/share_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('iOS imports staged screenshots on launch and on resume', (
    tester,
  ) async {
    final binding = tester.binding;
    final messenger = binding.defaultBinaryMessenger;
    const channel = MethodChannel('app.privacycam/incoming_share');
    final pending = <Map<String, Object?>?>[
      {
        'paths': ['/tmp/first.png'],
      },
      null,
      {
        'paths': ['/tmp/second.png'],
      },
      {
        'paths': ['/tmp/shared-video.mov'],
        'kind': 'video',
      },
    ];
    final calls = <String>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      return pending.removeAt(0);
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    final container = ProviderContainer();
    addTearDown(container.dispose);
    final shares = <SharedAttachment>[];
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    final subscription = container.listen(incomingShareProvider, (_, next) {
      next.whenData((share) => shares.addAll(share.files));
    });
    await tester.pump();
    expect(binding.lifecycleState, AppLifecycleState.resumed);
    expect(
      container.read(incomingShareProvider).hasError,
      isFalse,
      reason: container.read(incomingShareProvider).toString(),
    );
    expect(
      shares,
      hasLength(1),
      reason: container.read(incomingShareProvider).toString(),
    );
    expect(shares.single.path, '/tmp/first.png');
    expect(shares.single.type, SharedAttachmentType.image);

    for (var i = 0; i < 3; i++) {
      binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
    }
    expect(shares.map((file) => file.path), [
      '/tmp/first.png',
      '/tmp/second.png',
      '/tmp/shared-video.mov',
    ]);
    expect(shares.last.type, SharedAttachmentType.video);
    expect(calls, List.filled(4, 'takePendingShare'));
    subscription.close();
  }, variant: const TargetPlatformVariant({TargetPlatform.iOS}));

  testWidgets(
    'shortcut files are delivered even if the app is already active',
    (tester) async {
      const channel = MethodChannel('app.privacycam/incoming_share');
      const codec = StandardMethodCodec();
      final binding = tester.binding;
      final messenger = binding.defaultBinaryMessenger;
      final container = ProviderContainer();
      addTearDown(container.dispose);
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      Map<String, Object?>? pending;
      messenger.setMockMethodCallHandler(channel, (_) async {
        final share = pending;
        pending = null;
        return share;
      });

      final imports = <IncomingShare>[];
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      final subscription = container.listen(incomingShareProvider, (_, next) {
        next.whenData(imports.add);
      });
      await tester.pump();
      expect(imports, isEmpty);

      final examples = [
        ('image', '/tmp/shot.png', SharedAttachmentType.image),
        ('video', '/tmp/clip.m4v', SharedAttachmentType.video),
        ('pdf', '/tmp/document.pdf', SharedAttachmentType.file),
      ];
      for (final (kind, path, attachmentType) in examples) {
        pending = {
          'paths': [path],
          'fromShortcut': true,
          'kind': kind,
        };
        await messenger.handlePlatformMessage(
          channel.name,
          codec.encodeMethodCall(const MethodCall('shortcutReady')),
          (_) {},
        );
        await tester.pump();
        final share = imports.last;
        expect(share.fromShortcut, isTrue);
        expect(share.files.single.path, path);
        expect(share.files.single.type, attachmentType);
      }
      expect(imports, hasLength(examples.length));
      subscription.close();
    },
    variant: const TargetPlatformVariant({TargetPlatform.iOS}),
  );

  testWidgets('shared videos and shortcut files open their scan flow', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final imports = StreamController<IncomingShare>();
    final router = GoRouter(
      routes: [
        for (final route in ['/', '/scan', '/video/scan', '/pdf/scan'])
          GoRoute(
            path: route,
            builder: (context, state) {
              final extra = state.extra;
              final path = extra is BatchScanRequest
                  ? extra.paths.single
                  : extra;
              return Scaffold(body: Text('$route $path'));
            },
          ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(preferences),
          routerProvider.overrideWithValue(router),
          incomingShareProvider.overrideWith((_) => imports.stream),
        ],
        child: const PrivacyCamApp(),
      ),
    );

    final examples = [
      (SharedAttachmentType.image, '/tmp/shot.png', '/scan', true),
      (SharedAttachmentType.video, '/tmp/clip.mov', '/video/scan', true),
      (SharedAttachmentType.file, '/tmp/document.pdf', '/pdf/scan', true),
      (SharedAttachmentType.video, '/tmp/shared.mov', '/video/scan', false),
    ];
    for (final (type, path, route, fromShortcut) in examples) {
      imports.add((
        files: [SharedAttachment(path: path, type: type)],
        fromShortcut: fromShortcut,
      ));
      await tester.pumpAndSettle();
      expect(find.text('$route $path'), findsOneWidget);
    }
    await tester.pumpWidget(const SizedBox.shrink());
    unawaited(imports.close());
    await tester.pump();
  }, variant: const TargetPlatformVariant({TargetPlatform.iOS}));
}
