import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:lukochuri/game.dart';

void main() {
  for (int level = 0; level < mapNames.length; level++) {
    test('layout $level has connected rooms and safe spawns', () {
      final g = Round(seeking: true, layout: level, seed: 2);
      for (final k in g.kids) {
        expect(g.board.fits(k.x, k.z), isTrue);
      }
      for (final i in g.board.open.where((i) => i != g.me.tile)) {
        expect(g.board.path(g.me.tile, i), isNotEmpty);
      }
      g.skip();
      expect(g.frozen, isFalse);
      expect(g.remaining, 120);
      expect(g.caught, 0);
      expect(g.free.map((k) => k.tile).toSet().length, greaterThan(2));
      g.action();
      expect(g.prints, isNotEmpty);
      for (final j in g.prints) {
        expect(g.board.solid(j), isFalse);
      }
    });
    test('AI collision and clocks in layout $level', () {
      for (int seed = 0; seed < 5; seed++) {
        final g = Round(seeking: false, layout: level, seed: seed);
        g.me.down = true;
        for (int f = 0; f < 4300 && g.active; f++) {
          g.step(1 / 30);
          if (f % 15 == 0) {
            for (final k in g.kids) {
              expect(g.board.fits(k.x, k.z), isTrue);
            }
          }
        }
        expect(g.won, isNotNull);
        expect(g.elapsed, greaterThanOrEqualTo(20));
      }
    });
  }
  test('walls block sight and movement', () {
    final g = Round(seeking: true, seed: 9)..hide = 0;
    final k = g.kids[1];
    g.me
      ..x = 10
      ..z = 18;
    k
      ..x = 10
      ..z = 14;
    expect(g.sees(k, player: true), isFalse);
    g.moveY = 1;
    for (int i = 0; i < 120; i++) {
      g.step(1 / 60);
    }
    expect(g.me.z, greaterThan(17.5));
    expect(g.me.z, lessThan(18));
  });
  test('tagging requires proximity and all four tags win', () {
    final g = Round(seeking: true, seed: 4);
    g.action();
    expect(g.caught, 0);
    g.skip();
    for (final k in g.kids.skip(1)) {
      k
        ..x = 12
        ..z = 11;
      g.action();
      expect(k.found, isTrue);
    }
    expect(g.won, true);
    expect(g.reward, 50);
  });
  test('pause, gravity, sprint exhaustion, timer and timeout', () {
    final g = Round(seeking: true, seed: 42);
    g.paused = true;
    g.step(1 / 60);
    expect(g.hide, 20);
    g.paused = false;
    g.skip();
    g.jump();
    g.step(1 / 60);
    expect(g.me.height, greaterThan(0));
    g.run = true;
    g.moveX = 1;
    for (int i = 0; i < 295; i++) {
      g.step(1 / 60);
    }
    expect(g.me.height, 0);
    expect(g.tired, isTrue);
    g.remaining = .01;
    g.step(.02);
    expect(g.won, false);
    final h = Round(seeking: false, seed: 1)
      ..hide = 0
      ..remaining = .001;
    h.step(.016);
    expect(h.won, true);
  });
  test('AI can see and catch a player in its path', () {
    final g = Round(seeking: false, seed: 10)..hide = 0;
    g.me
      ..x = 12
      ..z = 12.7;
    g.seeker.face = pi;
    g.step(1 / 60);
    expect(g.won, false);
  });
}
