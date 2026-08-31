import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/models.dart';
import '../../state/providers.dart';
import 'adaptive_ui.dart';

const _visibleStyles = [
  RedactionStyle.blur,
  RedactionStyle.pixelate,
  RedactionStyle.blackout,
  RedactionStyle.emoji,
];

class RedactionStylePicker extends ConsumerWidget {
  const RedactionStylePicker({
    super.key,
    required this.value,
    required this.onChanged,
    this.enabled = true,
  });

  final RedactionStyle value;
  final ValueChanged<RedactionStyle> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasProAccess = ref.watch(proAccessProvider);
    return SizedBox(
      height: 42,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _visibleStyles.length,
        separatorBuilder: (_, _) => const SizedBox(width: 5),
        itemBuilder: (context, index) {
          final style = _visibleStyles[index];
          final selected =
              value == style ||
              (style == RedactionStyle.emoji &&
                  value == RedactionStyle.flowers);
          return ChoiceChip(
            avatar: _avatar(
              style,
              flowerSelected: value == RedactionStyle.flowers,
            ),
            label: Text(_label(style, emojiLocked: !hasProAccess)),
            selected: selected,
            onSelected: enabled
                ? (_) => style == RedactionStyle.emoji
                      ? _chooseEmoji(context, hasProAccess: hasProAccess)
                      : onChanged(style)
                : null,
          );
        },
      ),
    );
  }

  Future<void> _chooseEmoji(
    BuildContext context, {
    required bool hasProAccess,
  }) async {
    if (!hasProAccess) {
      final unlocked = await context.push<bool>('/pro');
      if (unlocked != true || !context.mounted) return;
    }
    final selected = await showAdaptiveActionSheet<RedactionStyle>(
      context: context,
      title: 'Choose emoji',
      message: 'Choose the emoji used to cover the selected area.',
      actions: const [
        AdaptiveAction(label: '💛  Heart', value: RedactionStyle.emoji),
        AdaptiveAction(label: '🌸  Flower', value: RedactionStyle.flowers),
      ],
    );
    if (selected != null) onChanged(selected);
  }

  Widget _avatar(
    RedactionStyle style, {
    required bool flowerSelected,
  }) => switch (style) {
    RedactionStyle.blur => const Icon(Icons.blur_on_outlined, size: 17),
    RedactionStyle.pixelate => const Icon(Icons.grid_4x4_outlined, size: 17),
    RedactionStyle.blackout => const Icon(Icons.crop_square, size: 17),
    RedactionStyle.emoji => Text(
      flowerSelected ? '🌸' : '💛',
      style: const TextStyle(fontSize: 15),
    ),
    RedactionStyle.flowers => const Text('🌸', style: TextStyle(fontSize: 15)),
  };

  String _label(RedactionStyle style, {required bool emojiLocked}) =>
      switch (style) {
        RedactionStyle.blur => 'Blur',
        RedactionStyle.pixelate => 'Pixelate',
        RedactionStyle.blackout => 'Blackout',
        RedactionStyle.emoji => emojiLocked ? 'Emoji · Pro' : 'Emoji',
        RedactionStyle.flowers => 'Flowers',
      };
}
