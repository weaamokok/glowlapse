import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/feedback/haptic.dart';
import '../../../domain/domain.dart';
import '../../pro/pro_deps.dart';
import '../../pro/pro_offer.dart';
import '../../pro/widgets/pro_sheet.dart';
import '../export/export_controller.dart';
import '../playback_options.dart';
import '../timelapse_deps.dart';

/// Makes the video of [timeline] and closes with it once it's ready.
/// Closing the sheet any other way stops the export.
Future<File?> makeTimelapseVideo(
  BuildContext context, {
  required PhotoScope scope,
  required List<ProgressPhoto> timeline,
  required String name,
  required PlaybackSpeed speed,
  required FrameTransition transition,
}) {
  return showModalBottomSheet<File>(
    context: context,
    useRootNavigator: true,
    showDragHandle: true,
    builder: (_) => _ExportSheet(
      scope: scope,
      timeline: timeline,
      name: name,
      speed: speed,
      transition: transition,
    ),
  );
}

class _ExportSheet extends ConsumerStatefulWidget {
  const _ExportSheet({
    required this.scope,
    required this.timeline,
    required this.name,
    required this.speed,
    required this.transition,
  });

  final PhotoScope scope;
  final List<ProgressPhoto> timeline;
  final String name;
  final PlaybackSpeed speed;
  final FrameTransition transition;

  @override
  ConsumerState<_ExportSheet> createState() => _ExportSheetState();
}

class _ExportSheetState extends ConsumerState<_ExportSheet> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _start();
    });
  }

  void _start() => ref.read(TimelapseDeps.export(widget.scope).notifier).start(
        widget.timeline,
        name: widget.name,
        speed: widget.speed,
        transition: widget.transition,
      );

  /// The paywall goes over this sheet, so the video waits for it: a video
  /// finishing underneath would close the wrong sheet. Afterwards it is
  /// made again, without the mark if Pro was unlocked.
  Future<void> _removeMark() async {
    ref.read(TimelapseDeps.export(widget.scope).notifier).cancel();
    await showProSheet(context, reason: ProFeature.cleanVideo);
    if (mounted) _start();
  }

  @override
  Widget build(BuildContext context) {
    final provider = TimelapseDeps.export(widget.scope);
    final phase = ref.watch(provider);
    ref.listen(provider, (_, next) {
      if (next case ExportReady(:final video)) {
        Haptic.done.play();
        Navigator.of(context).pop(video);
      }
    });

    final text = Theme.of(context).textTheme;
    final details =
        '${widget.timeline.length} photos · ${widget.speed.label} · ${widget.transition.label}';

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: switch (phase) {
            ExportFailed() => [
                Text("Couldn't make the video", style: text.titleLarge),
                const SizedBox(height: 8),
                const Text(
                  'Your photos are fine. Try again, and if it keeps '
                  'happening, try fewer photos or another speed.',
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Close'),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(onPressed: _start, child: const Text('Try again')),
                  ],
                ),
              ],
            _ => [
                Text('Making your video', style: text.titleLarge),
                const SizedBox(height: 4),
                Text(details, style: text.bodyMedium),
                const SizedBox(height: 24),
                LinearProgressIndicator(
                  value: switch (phase) {
                    Exporting(:final progress) => progress,
                    _ => null,
                  },
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(4),
                  semanticsLabel: 'Making your video',
                ),
                const SizedBox(height: 16),
                if (ref.watch(ProDeps.gate).marksVideos) ...[
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Free videos carry a small Glowlapse mark.',
                          style: text.bodySmall,
                        ),
                      ),
                      TextButton(
                        onPressed: _removeMark,
                        child: const Text('Remove it'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                ],
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                ),
              ],
          },
        ),
      ),
    );
  }
}
