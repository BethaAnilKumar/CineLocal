import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class KeyboardHandler extends StatelessWidget {
  final Widget child;
  final VoidCallback? onSearch;

  const KeyboardHandler({super.key, required this.child, this.onSearch});

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyF, control: true): () {
          if (onSearch != null) onSearch!();
        },
        const SingleActivator(LogicalKeyboardKey.escape): () {
          // If a dialog is open or we are in a detail screen, pop?
          // Using Navigator.maybePop check
          Navigator.maybePop(context);
        },
      },
      child: Focus(autofocus: true, child: child),
    );
  }
}
