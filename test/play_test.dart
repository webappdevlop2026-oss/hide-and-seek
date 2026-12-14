import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lukochuri/main.dart';
import 'package:lukochuri/game.dart';

void main() {
  testWidgets(
    'seeker result, reward, restart and home with a simulated native surface',
    (tester) async {
      // Use the bundled font for the same text metrics as the game.
      await tester.runAsync(() async {
        final loader = FontLoader('Roboto')
          ..addFont(rootBundle.load('assets/fonts/Roboto_400Regular.ttf'))
          ..addFont(rootBundle.load('assets/fonts/Roboto_700Bold.ttf'));
        await loader.load();
      });
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(960, 540);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      String? stored;
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(
        const MethodChannel('lukochuri/game'),
        (m) async {
          if (m.method == 'read') return stored;
          if (m.method == 'save') {
            stored = m.arguments;
            return null;
          }
          return true;
        },
      );
      messenger.setMockMethodCallHandler(SystemChannels.platform_views, (
        m,
      ) async {
        if (m.method == 'create') return 1;
        if (m.method == 'resize') return {'width': 960.0, 'height': 540.0};
        return null;
      });
      await tester.pumpWidget(const Lukochuri());
      Future<void> frames() async {
        for (int i = 0; i < 4; i++) {
          await tester.pump(const Duration(milliseconds: 34));
        }
      }

      await frames();
      await tester.tap(find.text('SEEKER'));
      await frames();
      await tester.tap(find.text('PLAY'));
      await frames();
      await tester.tap(find.text('SKIP COUNTDOWN'));
      await frames();
      final dynamic play = tester.state(find.byType(Play));
      final Round game = play.game;
      expect(game.seeking, isTrue);
      for (final kid in game.kids.skip(1)) {
        kid
          ..x = 12
          ..z = 11
          ..nextThink = 2
          ..route.clear();
        await frames();
        await tester.tap(find.text('TAG'));
        await frames();
      }
      expect(find.text('You win!'), findsOneWidget);
      expect(find.text('+50 coins'), findsOneWidget);
      await frames();
      expect(jsonDecode(stored!)['coins'], 300);
      expect(jsonDecode(stored!)['wins'], 1);
      await tester.tap(find.text('Play again'));
      await frames();
      expect(find.text('SKIP COUNTDOWN'), findsOneWidget);
      await tester.tapAt(const Offset(911, 35));
      await frames();
      await tester.tap(find.text('Home'));
      await frames();
      expect(find.text('300'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    },
  );
}
