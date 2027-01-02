import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:glowlapse/app/app.dart';
import 'package:glowlapse/data/data_deps.dart';

import 'support/test_env.dart';

/// Drift answers queries on real time, which widget tests fake. Let real
/// time pass, then render what arrived.
Future<void> settleData(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Unmounts the app so database streams close, then lets drift's delayed
/// stream cleanup run.
Future<void> unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  testWidgets('first launch invites you to create an album', (tester) async {
    final env = await tester.runAsync(TestEnv.create);

    await tester.pumpWidget(
      ProviderScope(overrides: env!.overrides, child: const GlowlapseApp()),
    );
    await settleData(tester);

    expect(find.text('Your progress'), findsOneWidget);
    expect(find.text('Create your first album'), findsOneWidget);

    await unmount(tester);
  });

  testWidgets('a new album shows up as a folder', (tester) async {
    final env = await tester.runAsync(TestEnv.create);
    final container = ProviderContainer(overrides: env!.overrides);
    addTearDown(container.dispose);
    await tester.runAsync(() => container
        .read(DataDeps.albumRepository)
        .create(name: 'Balcony garden', color: 0xffBFD8AF));

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const GlowlapseApp(),
      ),
    );
    await settleData(tester);

    expect(find.text('Balcony garden'), findsOneWidget);
    expect(find.text('No photos yet'), findsOneWidget);

    await unmount(tester);
  });

  group('album limit', () {
    Future<TestEnv> withTwoAlbums(WidgetTester tester, {bool pro = false}) async {
      final env = (await tester.runAsync(TestEnv.create))!;
      env.proCache.unlocked = pro;
      final container = ProviderContainer(overrides: env.overrides);
      addTearDown(container.dispose);
      await tester.runAsync(() async {
        final albums = container.read(DataDeps.albumRepository);
        await albums.create(name: 'Skin', color: 0xffBFD8AF);
        await albums.create(name: 'Gym', color: 0xffBFD8AF);
      });
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const GlowlapseApp(),
        ),
      );
      await settleData(tester);
      return env;
    }

    Future<void> tapNewAlbum(WidgetTester tester) async {
      await tester.tap(find.byTooltip('New album'));
      await settleData(tester);
      await tester.pumpAndSettle();
    }

    testWidgets('a third album asks for Pro on the free version',
        (tester) async {
      await withTwoAlbums(tester);
      await tapNewAlbum(tester);

      expect(find.text('Glowlapse Pro'), findsOneWidget);
      expect(find.text('New progress album'), findsNothing);
      await unmount(tester);
    });

    testWidgets('unlocking Pro there goes straight on to the new album',
        (tester) async {
      await withTwoAlbums(tester);
      await tapNewAlbum(tester);
      await tester.tap(find.textContaining('Unlock Pro'));
      await settleData(tester);
      await tester.pumpAndSettle();

      expect(find.text('New progress album'), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('Pro makes a third album without asking', (tester) async {
      await withTwoAlbums(tester, pro: true);
      await tapNewAlbum(tester);

      expect(find.text('Glowlapse Pro'), findsNothing);
      expect(find.text('New progress album'), findsOneWidget);
      await unmount(tester);
    });
  });
}
