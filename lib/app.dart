import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_handler/share_handler.dart';

import 'core/router.dart';
import 'core/theme.dart';
import 'domain/models.dart';
import 'presentation/widgets/adaptive_ui.dart';
import 'state/pdf_providers.dart';
import 'state/providers.dart';
import 'state/video_providers.dart';

class PrivacyCamApp extends ConsumerStatefulWidget {
  const PrivacyCamApp({super.key});

  @override
  ConsumerState<PrivacyCamApp> createState() => _PrivacyCamAppState();
}

class _PrivacyCamAppState extends ConsumerState<PrivacyCamApp> {
  Future<void> _importQueue = Future.value();

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);
    ref.watch(proPurchaseProvider);
    ref.listen(incomingShareProvider, (_, next) {
      next.whenOrNull(error: (_, _) => _showImportError(router));
      next.whenData((share) {
        _importQueue = _importQueue.then((_) async {
          if (!mounted) return;
          try {
            await _openShare(router, share);
          } catch (_) {
            if (mounted) _showImportError(router);
          }
        });
      });
    });
    return MaterialApp.router(
      title: 'PrivacyCam',
      debugShowCheckedModeBanner: false,
      theme: privacyCamTheme(defaultTargetPlatform),
      routerConfig: router,
    );
  }

  void _showImportError(GoRouter router) {
    final context = router.routerDelegate.navigatorKey.currentContext;
    if (context != null) {
      showAdaptiveMessage(
        context,
        'Couldn’t open the shared file.',
        error: true,
      );
    }
  }

  Future<void> _openShare(GoRouter router, IncomingShare share) async {
    final files = share.files;
    if (files.isEmpty || files.length > 10) return;
    if (files.length == 1 &&
        (share.fromShortcut ||
            (defaultTargetPlatform == TargetPlatform.iOS &&
                files.single.type == SharedAttachmentType.video))) {
      await _openSingleFile(router, files.single);
      return;
    }
    final isPdf =
        files.length == 1 &&
        files.single.type == SharedAttachmentType.file &&
        files.single.path.toLowerCase().endsWith('.pdf');
    if (!isPdf &&
        files.any((file) => file.type != SharedAttachmentType.image)) {
      return;
    }
    if (defaultTargetPlatform != TargetPlatform.iOS) {
      await ShareHandler.instance.resetInitialSharedMedia();
    }
    if (isPdf) {
      await ref.read(sessionProvider.notifier).clear();
      await ref.read(videoEditorProvider.notifier).clear();
      await ref.read(pdfSessionProvider.notifier).clear();
      if (mounted) router.go('/pdf/scan', extra: files.single.path);
      return;
    }
    await ref.read(pdfSessionProvider.notifier).clear();
    if (!mounted) return;
    final batch = ref.read(batchProvider);
    final remaining = 10 - batch.items.length;
    if (remaining <= 0) {
      router.go('/batch');
      return;
    }
    final request = BatchScanRequest(
      paths: [for (final file in files.take(remaining)) file.path],
      append: !batch.isEmpty,
    );
    final wouldCreateBatch = batch.items.length + request.paths.length > 1;
    router.go(
      wouldCreateBatch && !ref.read(batchAccessProvider) ? '/pro' : '/scan',
      extra: request,
    );
  }

  Future<void> _openSingleFile(GoRouter router, SharedAttachment file) async {
    final hasDraft =
        !ref.read(batchProvider).isEmpty ||
        ref.read(videoEditorProvider).session != null ||
        ref.read(pdfSessionProvider) != null;
    if (hasDraft) {
      if (router.routerDelegate.navigatorKey.currentContext == null) {
        await WidgetsBinding.instance.endOfFrame;
      }
      if (!mounted) return;
      final context = router.routerDelegate.navigatorKey.currentContext;
      if (context == null || !context.mounted) return;
      final replace = await showAdaptiveActionSheet<bool>(
        context: context,
        title: 'Open the shared file?',
        message:
            'Starting a new edit will discard your current PrivacyCam draft.',
        cancelLabel: 'Keep editing',
        actions: const [
          AdaptiveAction(
            label: 'Discard draft and open file',
            value: true,
            destructive: true,
          ),
        ],
      );
      if (!mounted) return;
      if (replace != true) {
        await ref.read(imageIoProvider).deleteIfTemporary(file.path);
        return;
      }
    }

    await ref.read(sessionProvider.notifier).clear();
    await ref.read(videoEditorProvider.notifier).clear();
    await ref.read(pdfSessionProvider.notifier).clear();
    if (!mounted) return;
    switch (file.type) {
      case SharedAttachmentType.image:
        router.go('/scan', extra: BatchScanRequest(paths: [file.path]));
      case SharedAttachmentType.video:
        router.go('/video/scan', extra: file.path);
      case SharedAttachmentType.file:
        router.go('/pdf/scan', extra: file.path);
      default:
        _showImportError(router);
    }
  }
}
