import 'package:enefty_icons/enefty_icons.dart';
import 'package:flutter/material.dart';

/// A centered icon, message and optional action, for empty and error states.
class StateMessage extends StatelessWidget {
  const StateMessage({
    super.key,
    required this.icon,
    required this.message,
    this.action,
  });

  /// The standard "something went wrong" message.
  const StateMessage.error({super.key, this.action})
      : icon = EneftyIcons.emoji_sad_outline,
        message = 'Something went wrong. Please try again.';

  final IconData icon;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Centered in the space above the nav bar, which pages draw under, and
    // scrolls clear of it at large text sizes.
    final bar = MediaQuery.paddingOf(context).bottom;
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: EdgeInsets.only(bottom: bar),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: (constraints.maxHeight - bar).clamp(0, double.infinity),
          ),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 96, color: theme.colorScheme.primary),
                  const SizedBox(height: 20),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyLarge,
                  ),
                  if (action case final action?) ...[
                    const SizedBox(height: 24),
                    action,
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
