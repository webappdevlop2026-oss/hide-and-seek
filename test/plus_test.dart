import 'package:flutter_test/flutter_test.dart';
import 'package:lukochuri/game.dart';

void main() {
  test('the five kites can be reached on both teams in each neighbourhood', () {
    for (int layout = 0; layout < mapNames.length; layout++) {
      for (bool seeking in [true, false]) {
        for (int seed = 0; seed < 8; seed++) {
          final g = Round(seeking: seeking, layout: layout, seed: seed);
          expect(g.kites.toSet().length, 5);
          for (final k in g.kites) {
            expect(g.board.path(g.me.tile, k), isNotEmpty);
          }
          if (seeking) g.skip();
          for (final tile in [...g.kites]) {
            g.me
              ..x = (tile % size).toDouble()
              ..z = (tile ~/ size).toDouble();
            g.collect();
            g.collect();
          }
          expect(g.collected, 5);
          g.finish(true);
          expect(g.reward, 100);
        }
      }
    }
  });
  test('quick match gives 10 seconds of hiding, then a 60 second search', () {
    final g = Round(seeking: true, layout: 2, quick: true, difficulty: 2);
    expect(g.hide, 10);
    g.power();
    expect(g.radarActive, isFalse);
    g.skip();
    expect(g.remaining, 60);
    g.power();
    expect(g.radarActive, isTrue);
    expect(g.powerDelay, 18);
    g.paused = true;
    g.step(.1);
    expect(g.powerTimer, 4);
    g.paused = false;
    for (int i = 0; i < 250; i++) {
      g.step(1 / 60);
    }
    expect(g.radarActive, isFalse);
    g.power();
    expect(g.radarActive, isFalse);
    for (int i = 0; i < 900; i++) {
      g.step(1 / 60);
    }
    g.power();
    expect(g.radarActive, true);
    g.finish(true);
    expect(g.reward, 75);
  });
  test('dash works without a held stick and cannot go through the stall', () {
    final g = Round(seeking: false, layout: 2);
    g.me
      ..x = 8
      ..z = 18;
    g.power();
    expect(g.dashing, true);
    for (int i = 0; i < 50; i++) {
      g.step(1 / 60);
    }
    expect(g.me.z, lessThan(18));
    expect(g.me.z, greaterThan(17.68));
    expect(g.dashing, false);
    g.power();
    expect(g.dashing, false);
  });
  test('camera can tilt, reset, and change while controls are active', () {
    final g = Round(seeking: false);
    g.look(1, 4);
    expect(g.pitch, -.52);
    g.camera();
    expect(g.firstPerson, true);
    expect(g.pitch, 0);
    g.paused = true;
    g.camera();
    g.look(3, 3);
    expect(g.firstPerson, true);
    expect(g.yaw, 1);
  });
}
