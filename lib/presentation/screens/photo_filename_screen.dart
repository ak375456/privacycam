import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/photo_filename.dart';
import '../../state/providers.dart';
import '../widgets/adaptive_ui.dart';

class PhotoFilenameScreen extends ConsumerStatefulWidget {
  const PhotoFilenameScreen({super.key});

  @override
  ConsumerState<PhotoFilenameScreen> createState() =>
      _PhotoFilenameScreenState();
}

class _PhotoFilenameScreenState extends ConsumerState<PhotoFilenameScreen> {
  late final String _initialPattern;
  late final TextEditingController _controller;
  final _previewTime = DateTime.now();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _initialPattern = ref.read(settingsProvider).photoFilenamePattern;
    _controller = TextEditingController(text: _initialPattern);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _insert(String placeholder) {
    final selection = _controller.selection;
    final text = _controller.text;
    final start = selection.isValid ? selection.start : text.length;
    final end = selection.isValid ? selection.end : text.length;
    _controller.value = TextEditingValue(
      text: text.replaceRange(start, end, placeholder),
      selection: TextSelection.collapsed(offset: start + placeholder.length),
    );
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await ref
          .read(settingsProvider.notifier)
          .setPhotoFilenamePattern(_controller.text);
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      showAdaptiveMessage(
        context,
        'Could not save the filename pattern. Try again.',
        error: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cupertino = usesCupertinoUi(context);
    final extension =
        ref.watch(settingsProvider.select((s) => s.format)) == 'png'
        ? 'png'
        : 'jpg';
    return Scaffold(
      appBar: adaptiveNavigationBar(context, title: const Text('File name')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text('Filename pattern', style: theme.textTheme.titleMedium),
                const SizedBox(height: 6),
                const Text(
                  'Type your own words and add placeholders in any order.',
                ),
                const SizedBox(height: 12),
                Semantics(
                  label: 'Filename pattern',
                  child: cupertino
                      ? CupertinoTextField(
                          controller: _controller,
                          enabled: !_saving,
                          autocorrect: false,
                          smartDashesType: SmartDashesType.disabled,
                          smartQuotesType: SmartQuotesType.disabled,
                          placeholder: '{date}_redacted_{number}',
                          clearButtonMode: OverlayVisibilityMode.editing,
                          padding: const EdgeInsets.all(14),
                        )
                      : TextField(
                          controller: _controller,
                          enabled: !_saving,
                          autocorrect: false,
                          smartDashesType: SmartDashesType.disabled,
                          smartQuotesType: SmartQuotesType.disabled,
                          decoration: const InputDecoration(
                            hintText: '{date}_redacted_{number}',
                          ),
                        ),
                ),
                ValueListenableBuilder(
                  valueListenable: _controller,
                  builder: (context, value, _) {
                    final error = PhotoFilename.validate(value.text);
                    final preview = PhotoFilename.stem(
                      value.text,
                      _previewTime,
                    );
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (error != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              error,
                              style: TextStyle(color: theme.colorScheme.error),
                            ),
                          ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            for (final entry
                                in PhotoFilename.placeholders.entries)
                              ActionChip(
                                avatar: const Icon(Icons.add, size: 16),
                                label: Text(entry.key),
                                onPressed: _saving
                                    ? null
                                    : () => _insert(entry.value),
                              ),
                          ],
                        ),
                        const SizedBox(height: 22),
                        Card(
                          margin: EdgeInsets.zero,
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Preview',
                                  style: theme.textTheme.labelLarge,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  error == null
                                      ? '$preview.$extension'
                                      : 'Enter a valid pattern to see an example.',
                                  style: theme.textTheme.bodyLarge,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Date and Time use the export time. Number starts at 01.',
                        ),
                        const SizedBox(height: 24),
                        AdaptiveButton(
                          onPressed:
                              _saving ||
                                  error != null ||
                                  value.text.trim() == _initialPattern
                              ? null
                              : _save,
                          child: Text(_saving ? 'Saving…' : 'Save'),
                        ),
                        AdaptiveButton(
                          style: AdaptiveButtonStyle.plain,
                          onPressed:
                              _saving ||
                                  value.text == PhotoFilename.defaultPattern
                              ? null
                              : () => _controller.text =
                                    PhotoFilename.defaultPattern,
                          child: const Text('Reset to default'),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
