import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../domain/models.dart';
import '../../domain/pdf_models.dart';
import '../../services/pdf_service.dart';
import '../../state/pdf_providers.dart';
import '../../state/providers.dart';
import '../widgets/adaptive_ui.dart';
import '../widgets/privacy_loader.dart';

class PdfScanningScreen extends ConsumerStatefulWidget {
  const PdfScanningScreen({super.key, required this.path});

  final String path;

  @override
  ConsumerState<PdfScanningScreen> createState() => _PdfScanningScreenState();
}

class _PdfScanningScreenState extends ConsumerState<PdfScanningScreen> {
  PdfScanProgress progress = const PdfScanProgress(
    page: 1,
    totalPages: 1,
    stage: ScanStage.preparing,
  );
  bool cancelled = false;
  bool running = false;
  _PdfScanFailure? failure;
  String? _password;

  @override
  void initState() {
    super.initState();
    scheduleMicrotask(_start);
  }

  Future<void> _start() async {
    if (running) return;
    setState(() {
      running = true;
      cancelled = false;
      failure = null;
      progress = const PdfScanProgress(
        page: 1,
        totalPages: 1,
        stage: ScanStage.preparing,
      );
    });
    try {
      final inspection = await _inspectWithPassword();
      if (inspection == null) return;
      if (!mounted) return;
      if (inspection.pageCount > pdfFreePageLimit &&
          !ref.read(batchAccessProvider)) {
        final unlocked = await context.push<bool>('/pro');
        if (!mounted) return;
        if (unlocked != true) {
          context.go('/home');
          return;
        }
      }
      await ref
          .read(pdfSessionProvider.notifier)
          .importAndScan(
            widget.path,
            password: _password,
            shouldCancel: () => cancelled,
            onProgress: (value) {
              if (mounted) setState(() => progress = value);
            },
          );
      if (mounted && !cancelled) context.go('/pdf/review');
    } catch (error) {
      if (!mounted) return;
      setState(() => failure = _failureFor(error));
    } finally {
      if (mounted) setState(() => running = false);
    }
  }

  Future<PdfInspection?> _inspectWithPassword() async {
    var incorrect = false;
    while (mounted) {
      try {
        return await ref
            .read(pdfServiceProvider)
            .inspect(widget.path, password: _password);
      } on PdfPasswordRequiredException {
        incorrect = false;
      } on PdfPasswordIncorrectException {
        incorrect = true;
      }

      if (!mounted) return null;
      final password = await showDialog<String>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _PdfPasswordDialog(
          fileName: widget.path.split(RegExp(r'[/\\]')).last,
          incorrect: incorrect,
        ),
      );
      if (!mounted) return null;
      if (password == null) {
        context.go('/home');
        return null;
      }
      _password = password;
    }
    return null;
  }

  _PdfScanFailure _failureFor(Object error) {
    if (error is PdfFeatureException) {
      return _PdfScanFailure(
        title: 'This PDF could not be prepared',
        message: error.message,
      );
    }
    if (error is FileSystemException) {
      return const _PdfScanFailure(
        title: 'PrivacyCam lost access to this PDF',
        message:
            'Choose the PDF again and keep it on your device while it is being prepared.',
      );
    }
    if (error is PlatformException) {
      return const _PdfScanFailure(
        title: 'A privacy check could not start',
        message:
            'Try again. If it still fails, choose another PDF and review every page carefully.',
      );
    }
    return const _PdfScanFailure(
      title: 'This PDF could not be prepared',
      message:
          'The file may be damaged, unusually complex, or use an unsupported PDF feature. Try again or choose another PDF.',
    );
  }

  Future<void> _chooseAnotherPdf() async {
    cancelled = true;
    await ref.read(pdfSessionProvider.notifier).clear();
    if (!mounted) return;
    final path = await ref.read(pdfServiceProvider).pickPdf();
    if (path != null && mounted) context.go('/pdf/scan', extra: path);
  }

  Future<void> _cancel() async {
    cancelled = true;
    await ref.read(pdfSessionProvider.notifier).clear();
    if (mounted) context.go('/home');
  }

  String get _label => switch (progress.stage) {
    ScanStage.preparing => 'Preparing PDF page',
    ScanStage.faces => 'Detecting faces',
    ScanStage.people => 'Detecting people',
    ScanStage.text => 'Reading visible text',
    ScanStage.sensitiveInfo => 'Checking sensitive information',
    ScanStage.numberPlates => 'Detecting number plates',
    ScanStage.codes => 'Detecting QR codes and barcodes',
    ScanStage.complete => 'Finishing page review',
  };

  double get _stageProgress => switch (progress.stage) {
    ScanStage.preparing => 0,
    ScanStage.faces => .12,
    ScanStage.people => .26,
    ScanStage.text => .42,
    ScanStage.sensitiveInfo => .56,
    ScanStage.numberPlates => .72,
    ScanStage.codes => .88,
    ScanStage.complete => 1,
  };

  double get _overallProgress =>
      ((progress.page - 1) + _stageProgress) / progress.totalPages;

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(pdfSessionProvider);
    final page = session?.currentPage;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (page != null)
                    Image.file(File(page.image.sourcePath), fit: BoxFit.contain)
                  else
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFFE7F5EF), Color(0xFFF8F7F1)],
                        ),
                      ),
                    ),
                  Container(color: Colors.black.withValues(alpha: .28)),
                  Center(
                    child: Container(
                      margin: const EdgeInsets.all(24),
                      padding: const EdgeInsets.fromLTRB(30, 28, 30, 30),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .97),
                        borderRadius: BorderRadius.circular(30),
                        boxShadow: const [
                          BoxShadow(
                            color: Colors.black12,
                            blurRadius: 30,
                            offset: Offset(0, 12),
                          ),
                        ],
                      ),
                      child: failure == null
                          ? PrivacyLoader(
                              label: _label,
                              progress: _overallProgress.clamp(0, 1),
                              detail:
                                  'Page ${progress.page} of ${progress.totalPages} · Everything stays on this device',
                            )
                          : _PdfFailureCard(
                              failure: failure!,
                              retry: _start,
                              chooseAnother: _chooseAnotherPdf,
                            ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: AdaptiveButton(
                style: AdaptiveButtonStyle.secondary,
                onPressed: running ? _cancel : null,
                child: const Text('Cancel'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PdfScanFailure {
  const _PdfScanFailure({required this.title, required this.message});

  final String title;
  final String message;
}

class _PdfPasswordDialog extends StatefulWidget {
  const _PdfPasswordDialog({required this.fileName, required this.incorrect});

  final String fileName;
  final bool incorrect;

  @override
  State<_PdfPasswordDialog> createState() => _PdfPasswordDialogState();
}

class _PdfPasswordDialogState extends State<_PdfPasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  final _controller = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _controller.clear();
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.of(context).pop(_controller.text);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    icon: const Icon(Icons.lock_outline_rounded, size: 34),
    title: const Text('Unlock PDF'),
    content: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 400),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.incorrect
                  ? 'That password did not unlock ${widget.fileName}. Try again.'
                  : '${widget.fileName} is password protected. Enter its password to continue.',
              style: TextStyle(
                color: widget.incorrect
                    ? Theme.of(context).colorScheme.error
                    : null,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _controller,
              autofocus: true,
              obscureText: _obscure,
              keyboardType: TextInputType.visiblePassword,
              textInputAction: TextInputAction.done,
              autocorrect: false,
              enableSuggestions: false,
              decoration: InputDecoration(
                labelText: 'PDF password',
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  tooltip: _obscure ? 'Show password' : 'Hide password',
                  onPressed: () => setState(() => _obscure = !_obscure),
                  icon: Icon(
                    _obscure
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                ),
              ),
              validator: (value) => value == null || value.isEmpty
                  ? 'Enter the PDF password.'
                  : null,
              onFieldSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 12),
            const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.shield_outlined, size: 18, color: Colors.black54),
                SizedBox(width: 7),
                Expanded(
                  child: Text(
                    'The password is used only to open this PDF on your device. PrivacyCam does not save it. The exported copy will not be password protected.',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: Colors.black54,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Cancel'),
      ),
      FilledButton.icon(
        onPressed: _submit,
        icon: const Icon(Icons.lock_open_rounded),
        label: const Text('Unlock'),
      ),
    ],
  );
}

class _PdfFailureCard extends StatelessWidget {
  const _PdfFailureCard({
    required this.failure,
    required this.retry,
    required this.chooseAnother,
  });

  final _PdfScanFailure failure;
  final VoidCallback retry;
  final VoidCallback chooseAnother;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 420),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 62,
          height: 62,
          decoration: const BoxDecoration(
            color: Color(0xFFFFE8E5),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.description_outlined,
            color: Color(0xFFB42318),
            size: 31,
          ),
        ),
        const SizedBox(height: 18),
        Text(
          failure.title,
          textAlign: TextAlign.center,
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        Text(
          failure.message,
          textAlign: TextAlign.center,
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: Colors.black87, height: 1.4),
        ),
        const SizedBox(height: 22),
        SizedBox(
          width: double.infinity,
          child: AdaptiveButton(
            onPressed: retry,
            icon: const Icon(Icons.refresh_rounded),
            child: const Text('Try again'),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: AdaptiveButton(
            style: AdaptiveButtonStyle.secondary,
            onPressed: chooseAnother,
            icon: const Icon(Icons.folder_open_outlined),
            child: const Text('Choose another PDF'),
          ),
        ),
      ],
    ),
  );
}
