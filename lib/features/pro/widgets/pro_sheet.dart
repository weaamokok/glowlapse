import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/feedback/haptic.dart';
import '../../../core/widgets/zone_button.dart';
import '../pro_controller.dart';
import '../pro_deps.dart';
import '../pro_gate.dart';
import '../pro_offer.dart';

/// The one paywall. [reason] is what the person just tried, so the sheet
/// can start from it. Resolves to true once Pro is unlocked.
Future<bool> showProSheet(BuildContext context, {ProFeature? reason}) async {
  final unlocked = await showModalBottomSheet<bool>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => ProSheet(reason: reason),
  );
  return unlocked ?? false;
}

/// Asks for Pro only when [feature] needs it; true when it may go ahead.
Future<bool> ensurePro(
  BuildContext context,
  ProFeature feature, {
  required bool Function(ProGate gate) allowed,
}) async {
  final container = ProviderScope.containerOf(context, listen: false);
  await container.read(ProDeps.pro.notifier).ready;
  if (allowed(container.read(ProDeps.gate))) return true;
  if (!context.mounted) return false;
  return showProSheet(context, reason: feature);
}

class ProSheet extends ConsumerWidget {
  const ProSheet({super.key, this.reason});

  final ProFeature? reason;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(ProDeps.pro);
    final controller = ref.read(ProDeps.pro.notifier);
    final offer = ref.watch(ProDeps.offer);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    ref.listen(ProDeps.pro.select((s) => s.access), (_, access) {
      if (access == Access.pro) {
        Haptic.done.play();
        Navigator.of(context).pop(true);
      }
    });

    final product = state.product;
    final busy = state.activity != ProActivity.idle;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Glowlapse Pro',
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(
              switch (reason) {
                ProFeature.albums =>
                  'Free keeps ${offer.freeAlbums} albums. Pro makes room '
                      'for everything you track.',
                ProFeature.cleanVideo =>
                  'Take the mark off this video and every one after it.',
                null => 'One purchase, yours for good.',
              },
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge,
            ),
            const SizedBox(height: 20),
            for (final feature in ProFeature.values)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(feature.icon, color: scheme.primary),
                title: Text(
                  feature.title,
                  style: TextStyle(
                    fontWeight:
                        feature == reason ? FontWeight.bold : FontWeight.w600,
                  ),
                ),
                subtitle: Text(feature.detail),
              ),
            const SizedBox(height: 20),
            ZoneButton(
              label: product == null ? 'Unlock Pro' : 'Unlock Pro · ${product.price}',
              isLoading: state.activity == ProActivity.buying,
              onTap: product == null || busy ? null : controller.buy,
            ),
            const SizedBox(height: 8),
            Text(
              product == null
                  ? "Can't reach the store right now."
                  : 'One-time purchase. No subscription.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
            if (state.problem case final problem?) ...[
              const SizedBox(height: 12),
              Text(
                problem,
                textAlign: TextAlign.center,
                style: TextStyle(color: scheme.error),
              ),
            ],
            const SizedBox(height: 4),
            TextButton(
              onPressed: busy ? null : controller.restore,
              child: state.activity == ProActivity.restoring
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator.adaptive(strokeWidth: 2),
                    )
                  : const Text('Restore purchase'),
            ),
          ],
        ),
      ),
    );
  }
}
