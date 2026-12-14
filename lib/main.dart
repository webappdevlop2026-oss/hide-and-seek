import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'game.dart';
import 'surface.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  runApp(const Lukochuri());
}

const navy = Color(0xff191e50),
    mint = Color(0xff0dbaaf),
    gold = Color(0xffffc533),
    coral = Color(0xffff7845);
const colors = [0, 0xb15df7, 0xe53c56, 0x2485ec];
const outfits = ['Classic', 'Violet', 'Cherry', 'Ocean'];

class Lukochuri extends StatelessWidget {
  const Lukochuri({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Lukochuri',
    theme: ThemeData.dark(),
    home: const Play(),
  );
}

Text caption(String s, [double n = 20, Color color = Colors.white]) => Text(
  s,
  style: TextStyle(
    color: color,
    fontSize: n,
    height: 1.1,
    fontWeight: FontWeight.w900,
    letterSpacing: .3,
  ),
  textAlign: TextAlign.center,
);
Widget bar(
  Widget child, {
  Color color = navy,
  Color border = const Color(0x65ffffff),
  double pad = 12,
  double v = 7,
}) => DecoratedBox(
  decoration: BoxDecoration(
    border: Border.all(width: 2, color: border),
    color: color,
    borderRadius: BorderRadius.circular(52),
    boxShadow: const [
      BoxShadow(color: Color(0x40000020), blurRadius: 4, offset: Offset(0, 2)),
    ],
  ),
  child: Padding(
    padding: EdgeInsets.symmetric(horizontal: pad, vertical: v),
    child: child,
  ),
);
Widget line(List<Widget> children, {double gap = 7}) => Row(
  mainAxisSize: MainAxisSize.min,
  mainAxisAlignment: MainAxisAlignment.center,
  spacing: gap,
  children: children,
);
Widget actionButton(
  String name,
  IconData icon,
  VoidCallback onTap, {
  Color color = navy,
  double w = 172,
  double h = 54,
  double text = 19,
  Color? edge,
}) {
  final front = color == gold ? navy : Colors.white;
  return Semantics(
    button: true,
    label: name,
    child: MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          width: w,
          height: h,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color.lerp(color, Colors.white, color == navy ? .15 : .27)!,
                color,
                Color.lerp(color, Colors.black, .11)!,
              ],
            ),
            border: Border.all(
              color: edge ?? Color.lerp(color, Colors.white, .47)!,
              width: 2.8,
            ),
            borderRadius: BorderRadius.circular(64),
            boxShadow: [
              BoxShadow(
                color: Color.lerp(color, Colors.black, .48)!,
                offset: const Offset(0, 4),
              ),
              const BoxShadow(
                color: Colors.black26,
                blurRadius: 8,
                offset: Offset(0, 5),
              ),
            ],
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: line([
              Icon(icon, color: front, size: text * 1.24),
              if (name.isNotEmpty) caption(name, text, front),
            ]),
          ),
        ),
      ),
    ),
  );
}

class Play extends StatefulWidget {
  const Play({super.key});
  @override
  State<Play> createState() => _PlayState();
}

class _PlayState extends State<Play>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final Ticker ticker;
  late final Widget world;
  final keys = <LogicalKeyboardKey>{};
  Round? game, settled;
  bool seeking = false,
      day = false,
      music = true,
      effects = true,
      ready = false,
      drawing = false,
      failed = false;
  int layout = 2, coins = 250, skin = 0, wins = 0;
  int difficulty = 1, sensitivity = 1, totalKites = 0;
  bool quick = false, eco = false;
  static const levels = ['Easy', 'Classic', 'Expert'];
  static const speeds = ['Slow', 'Normal', 'Fast'];
  void rotate(Round g, Offset delta) {
    final factor = [.005, .008, .011][sensitivity];
    g.look(delta.dx * factor, delta.dy * factor * .57);
  }

  Set<int> owned = {0};
  String panel = '';
  double last = 0, tick = 0, waiting = 0;
  Offset stick = Offset.zero;
  int? finger;
  bool sprint = false;
  @override
  void initState() {
    super.initState();
    world = scene();
    WidgetsBinding.instance.addObserver(this);
    HardwareKeyboard.instance.addHandler(keyboard);
    ticker = createTicker(frame)..start();
    restore();
  }

  Future<void> restore() async {
    try {
      final raw = await readGame();
      if (raw == null || !mounted) return;
      final data = jsonDecode(raw);
      setState(() {
        coins = data['coins'];
        wins = data['wins'];
        skin = data['skin'];
        owned = Set<int>.from(data['owned']);
        day = data['day'];
        effects = data['fx'];
        music = data['music'];
        layout = data['layout'];
        quick = data['quick'] ?? false;
        difficulty = data['difficulty'] ?? 1;
        totalKites = data['kites'] ?? 0;
        sensitivity = data['sensitivity'] ?? 1;
        eco = data['eco'] ?? false;
      });
    } catch (_) {}
  }

  void save() => unawaited(
    saveGame(
      jsonEncode({
        'coins': coins,
        'wins': wins,
        'skin': skin,
        'owned': owned.toList(),
        'day': day,
        'fx': effects,
        'music': music,
        'layout': layout,
        'quick': quick,
        'difficulty': difficulty,
        'sensitivity': sensitivity,
        'kites': totalKites,
        'eco': eco,
      }),
    ),
  );
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    HardwareKeyboard.instance.removeHandler(keyboard);
    ticker.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed &&
        game != null &&
        game!.active &&
        ready)
      pause();
  }

  void clear() {
    keys.clear();
    finger = null;
    stick = Offset.zero;
    sprint = false;
    game?.resetInput();
  }

  void pause() {
    if (game == null || game!.won != null) return;
    setState(() {
      clear();
      game!.paused = !game!.paused;
    });
  }

  void home() {
    setState(() {
      clear();
      panel = '';
      game = null;
      settled = null;
      ready = false;
      failed = false;
    });
  }

  void start() {
    setState(() {
      clear();
      panel = '';
      settled = null;
      game = Round(
        seeking: seeking,
        layout: layout,
        quick: quick,
        difficulty: difficulty,
      );
      ready = false;
      failed = false;
      waiting = 0;
      tick = 0;
    });
  }

  void back() {
    if (panel.isNotEmpty) {
      setState(() => panel = '');
      return;
    }
    if (game == null) return;
    if (game!.won != null || failed || !ready) {
      home();
    } else {
      pause();
    }
  }

  bool keyboard(KeyEvent event) {
    final key = event.logicalKey, down = event is KeyDownEvent;
    if (event is KeyUpEvent) {
      keys.remove(key);
      return false;
    }
    if (down && key == LogicalKeyboardKey.escape) {
      back();
      return true;
    }
    final g = game;
    if (g == null) {
      if (down && panel.isEmpty) {
        if (key == LogicalKeyboardKey.enter) start();
        if (key == LogicalKeyboardKey.arrowLeft ||
            key == LogicalKeyboardKey.arrowRight)
          setState(() => seeking = key == LogicalKeyboardKey.arrowRight);
      }
      return false;
    }
    if (!ready) return false;
    if (down && key == LogicalKeyboardKey.keyP) {
      pause();
      return true;
    }
    if (!g.active) return false;
    keys.add(key);
    if (down) {
      if (key == LogicalKeyboardKey.space) {
        if (g.frozen) {
          g.skip();
        } else {
          g.action();
        }
      }
      if (key == LogicalKeyboardKey.keyE ||
          key == LogicalKeyboardKey.keyF ||
          key == LogicalKeyboardKey.keyC)
        g.toggle();
      if (key == LogicalKeyboardKey.keyJ) g.jump();
      if (key == LogicalKeyboardKey.keyV) g.camera();
      if (key == LogicalKeyboardKey.keyQ) g.power();
    }
    return true;
  }

  double held(LogicalKeyboardKey k, [LogicalKeyboardKey? b]) =>
      keys.contains(k) || keys.contains(b) ? 1 : 0;
  void frame(Duration elapsed) {
    final t = elapsed.inMicroseconds / 1e6;
    final delta = (t - last).clamp(0.0, .14);
    last = t;
    final g = game;
    if (g == null || failed || g.paused || settled == g) return;
    // A final tag can arrive from a button between ticks.
    // Account for it before stopping the clock.
    if (g.won != null) {
      settle(g);
      return;
    }
    tick += delta;
    if (tick < (eco ? 1 / 31 : 1 / 61)) return;
    final dt = tick;
    tick = 0;
    if (!ready) {
      waiting += dt;
      if (waiting > 14) {
        setState(() => failed = true);
        return;
      }
    }
    if (ready) {
      g.moveX =
          stick.dx +
          held(LogicalKeyboardKey.keyD) -
          held(LogicalKeyboardKey.keyA);
      g.moveY =
          -stick.dy +
          held(LogicalKeyboardKey.keyW, LogicalKeyboardKey.arrowUp) -
          held(LogicalKeyboardKey.keyS, LogicalKeyboardKey.arrowDown);
      g.turn =
          held(LogicalKeyboardKey.arrowRight) -
          held(LogicalKeyboardKey.arrowLeft);
      g.run =
          sprint ||
          held(LogicalKeyboardKey.shiftLeft, LogicalKeyboardKey.shiftRight) > 0;
      final n = (dt * 60).ceil();
      for (int i = 0; i < n; i++) {
        g.step(dt / n);
      }
      if (g.won != null) {
        settle(g);
        return;
      }
      setState(() {});
    }
    if (!drawing && (!g.frozen || !ready || g.won != null))
      unawaited(paintFrame(g));
  }

  void settle(Round g) {
    if (settled == g) return;
    settled = g;
    coins += g.reward;
    totalKites += g.collected;
    if (g.won == true) wins++;
    save();
    clear();
    setState(() {});
    unawaited(paintFrame(g));
  }

  Future<void> paintFrame(Round g) async {
    drawing = true;
    try {
      final obj = g.snapshot();
      if (!ready) {
        obj['map'] = g.board.data.join();
        obj['day'] = day;
        obj['eco'] = eco;
      }
      obj['music'] = music && ready;
      obj['color'] = colors[skin];
      if (effects &&
          g.sounds.any((f) => ['kite', 'tag', 'dash', 'alert'].contains(f))) {
        unawaited(HapticFeedback.lightImpact());
      }
      obj['fx'] = effects ? g.sounds.toList() : [];
      g.sounds.clear();
      final ok = await drawLane(jsonEncode(obj));
      if (mounted && g == game && ok && !ready) setState(() => ready = true);
    } catch (_) {
      if (mounted && game == g && ready) setState(() => failed = true);
    } finally {
      drawing = false;
    }
  }

  Widget place(double x, double y, Widget child) =>
      Positioned(left: x, top: y, child: child);
  Widget centered(double y, Widget child) => Positioned(
    left: 0,
    right: 0,
    top: y,
    child: Center(child: child),
  );
  Widget cover(
    String title,
    List<Widget> children, {
    double width = 490,
    IconData? medal,
  }) => Positioned.fill(
    child: ColoredBox(
      color: const Color(0x99101638),
      child: Center(
        child: Container(
          width: width,
          decoration: BoxDecoration(
            border: Border.all(color: const Color(0xff858cc0), width: 2.4),
            color: navy,
            borderRadius: BorderRadius.circular(32),
            boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 26)],
          ),
          padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 15,
            children: [
              if (medal != null) Icon(medal, size: 60, color: gold),
              caption(title, 32, gold),
              ...children,
            ],
          ),
        ),
      ),
    ),
  );
  List<Widget> lobby() => [
    Positioned.fill(
      child: Image.asset(
        'assets/lobby.png',
        fit: BoxFit.fill,
        filterQuality: FilterQuality.medium,
      ),
    ),
    place(
      68,
      9,
      Container(
        width: 127,
        height: 59,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: navy,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            caption('Chandan', 20),
            caption('Lv. ${1 + wins ~/ 3}', 15),
          ],
        ),
      ),
    ),
    place(
      759,
      10,
      actionButton(
        '$coins',
        Icons.stars_rounded,
        () => setState(() => panel = 'style'),
        w: 132,
        h: 51,
        text: 23,
        edge: gold,
      ),
    ),
    place(
      895,
      10,
      actionButton(
        '',
        Icons.settings_rounded,
        () => setState(() => panel = 'options'),
        w: 57,
        h: 52,
        text: 26,
      ),
    ),
    place(
      84,
      443,
      actionButton(
        'HIDER',
        seeking ? Icons.visibility_off_rounded : Icons.check_circle_rounded,
        () => setState(() => seeking = false),
        w: 236,
        h: 76,
        color: seeking ? navy : mint,
        edge: mint,
        text: 32,
      ),
    ),
    place(
      324,
      431,
      actionButton(
        'PLAY',
        Icons.play_arrow_rounded,
        start,
        w: 305,
        h: 91,
        text: 44,
        color: gold,
        edge: const Color(0xffffed91),
      ),
    ),
    place(
      642,
      443,
      actionButton(
        'SEEKER',
        seeking ? Icons.check_circle_rounded : Icons.flashlight_on_rounded,
        () => setState(() => seeking = true),
        w: 239,
        h: 76,
        color: seeking ? coral : navy,
        edge: coral,
        text: 32,
      ),
    ),
    centered(
      317,
      actionButton(
        quick ? 'RUSH  •  60s' : 'CLASSIC  •  2m',
        Icons.bolt_rounded,
        () {
          setState(() => quick = !quick);
          save();
        },
        color: quick ? coral : navy,
        w: 200,
        h: 39,
        text: 17,
        edge: gold,
      ),
    ),
    centered(
      368,
      actionButton(
        mapNames[layout],
        day ? Icons.wb_sunny_rounded : Icons.nights_stay_rounded,
        () => setState(() => panel = 'options'),
        w: 200,
        h: 42,
        text: 18,
      ),
    ),
    if (panel == 'style') wardrobe(),
    if (panel == 'options') options(),
    if (panel == 'help') help(),
  ];
  Widget options() => cover('Game settings', [
    line([
      for (int i = 0; i < mapNames.length; i++)
        actionButton(
          mapNames[i],
          i == 2 ? Icons.festival_rounded : Icons.location_on_rounded,
          () {
            setState(() => layout = i);
            save();
          },
          w: 178,
          h: 47,
          color: layout == i ? mint : navy,
          text: 18,
        ),
    ]),
    line([
      for (int i = 0; i < levels.length; i++)
        actionButton(
          levels[i],
          i == 0
              ? Icons.spa_rounded
              : i == 1
              ? Icons.sports_esports
              : Icons.local_fire_department,
          () {
            setState(() => difficulty = i);
            save();
          },
          w: 178,
          h: 47,
          color: difficulty == i ? coral : navy,
          text: 18,
        ),
    ]),
    line([
      actionButton(
        day ? 'Day' : 'Dusk',
        day ? Icons.sunny : Icons.nights_stay,
        () {
          setState(() => day = !day);
          save();
        },
        w: 130,
        h: 45,
        text: 17,
      ),
      actionButton(
        'Music',
        music ? Icons.music_note : Icons.music_off,
        () {
          setState(() => music = !music);
          save();
        },
        w: 130,
        h: 45,
        color: music ? mint : navy,
        text: 17,
      ),
      actionButton(
        'Sound',
        effects ? Icons.volume_up : Icons.volume_off,
        () {
          setState(() => effects = !effects);
          save();
        },
        w: 130,
        h: 45,
        color: effects ? mint : navy,
        text: 17,
      ),
      actionButton(
        eco ? 'Eco' : 'HD',
        eco ? Icons.battery_saver : Icons.high_quality,
        () {
          setState(() => eco = !eco);
          save();
        },
        w: 130,
        h: 45,
        text: 17,
      ),
    ]),
    line([
      actionButton(
        'Turn: ${speeds[sensitivity]}',
        Icons.swipe,
        () {
          setState(() => sensitivity = (sensitivity + 1) % 3);
          save();
        },
        w: 178,
        h: 46,
        text: 17,
      ),
      actionButton(
        'Outfits',
        Icons.checkroom,
        () => setState(() => panel = 'style'),
        w: 178,
        h: 46,
        text: 17,
      ),
      actionButton(
        'How to play',
        Icons.help,
        () => setState(() => panel = 'help'),
        w: 178,
        h: 46,
        text: 17,
      ),
    ]),
    caption('$wins wins   •   $totalKites kites   •   $coins coins', 17),
    actionButton('DONE', Icons.check, back, color: gold),
  ], width: 630);
  Widget wardrobe() => cover('Outfits  •  $coins coins', [
    for (int i = 0; i < 4; i++)
      line([
        Icon(
          Icons.checkroom_rounded,
          color: i == 0 ? mint : Color(colors[i] + 0xff000000),
          size: 33,
        ),
        SizedBox(width: 105, child: caption(outfits[i], 20)),
        actionButton(
          skin == i
              ? 'Equipped'
              : owned.contains(i)
              ? 'Wear'
              : '100 coins',
          owned.contains(i) ? Icons.check_circle : Icons.stars,
          () {
            if (!owned.contains(i) && coins < 100) return;
            setState(() {
              if (owned.add(i)) coins -= 100;
              skin = i;
            });
            save();
          },
          color: skin == i ? mint : navy,
          w: 170,
          h: 46,
        ),
      ]),
    caption('Win 50 coins, or 75 on Expert. Each kite adds 10.', 16),
    actionButton('DONE', Icons.check, back, color: gold),
  ]);
  Widget help() => cover('How to play', [
    caption(
      'Tap the mode above PLAY to switch between a 2-minute round and a 60-second Rush.',
      18,
    ),
    caption(
      'Hider  •  Hide before the chase starts. Crouch, PEEK above cover, or DASH forward to escape.',
      18,
    ),
    caption(
      'Seeker  •  SEARCH shows footprints. RADAR shows the four hiders for 4 seconds. Get close and TAG each one.',
      18,
    ),
    caption(
      'Collect kites for 10 coins each. Swipe to aim. Tap the camera to switch views. Hold the runner to sprint.',
      18,
    ),
    caption(
      'WASD move • Arrows turn • Shift sprint • J jump\nSpace action • E light/crouch • V camera • Q power • P pause',
      16,
      mint,
    ),
    actionButton(
      'GOT IT',
      Icons.check,
      () => setState(() => panel = 'options'),
      color: gold,
    ),
  ], width: 590);
  Widget pad(Round g) => place(
    32,
    356,
    Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (e) {
        if (finger == null) {
          finger = e.pointer;
          drag(e.localPosition);
        }
      },
      onPointerMove: (e) {
        if (finger == e.pointer) drag(e.localPosition);
      },
      onPointerUp: (e) {
        if (finger == e.pointer) release();
      },
      onPointerCancel: (e) {
        if (finger == e.pointer) release();
      },
      child: Container(
        width: 151,
        height: 151,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: const Color(0x77182046),
          border: Border.all(color: Colors.white70, width: 3),
          shape: BoxShape.circle,
        ),
        child: Transform.translate(
          offset: stick * 43,
          child: Container(
            width: 66,
            height: 66,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                colors: [Colors.white, Color(0xffbfc6e7)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
              boxShadow: const [
                BoxShadow(color: Colors.black38, blurRadius: 12),
              ],
            ),
          ),
        ),
      ),
    ),
  );
  void release() {
    finger = null;
    stick = Offset.zero;
  }

  void drag(Offset o) {
    final delta = o - const Offset(75.5, 75.5);
    final r = delta.distance;
    stick = r < 6 ? Offset.zero : delta / r * ((r - 6) / 41).clamp(0.0, 1.0);
  }

  Widget roundKey(
    IconData icon,
    VoidCallback onTap, {
    bool on = false,
    double d = 78,
  }) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: d,
      height: d,
      decoration: BoxDecoration(
        color: on ? mint : const Color(0xb31b204b),
        shape: BoxShape.circle,
        border: Border.all(width: 2.5, color: Colors.white70),
        boxShadow: const [BoxShadow(blurRadius: 7, color: Colors.black26)],
      ),
      child: Icon(icon, color: Colors.white, size: d * .6),
    ),
  );
  List<Widget> hud(Round g) {
    final sec = (g.counting ? g.hide : g.remaining).ceil();
    final timer =
        '${(sec ~/ 60).toString().padLeft(2, '0')}:${(sec % 60).toString().padLeft(2, '0')}';
    final tag = g.reachable != null;
    final state = g.counting
        ? 'FIND COVER'
        : g.seeking
        ? 'SEEKER'
        : g.alert > 0
        ? 'SPOTTED!'
        : g.me.down
        ? 'CROUCHING'
        : 'HIDDEN';
    return [
      Positioned.fill(
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerMove: (e) {
            if (e.down && !g.frozen && g.active) rotate(g, e.localDelta);
          },
        ),
      ),
      if (!g.frozen)
        place(
          20,
          17,
          CustomPaint(size: const Size.square(126), painter: Radar(g)),
        ),
      if (!g.frozen) ...[
        place(
          151,
          18,
          bar(
            line([
              const Icon(Icons.diamond_rounded, color: gold, size: 21),
              caption('${g.collected}/5', 18),
            ]),
            pad: 9,
          ),
        ),
        place(
          158,
          70,
          roundKey(
            g.firstPerson
                ? Icons.videocam_rounded
                : Icons.switch_camera_rounded,
            g.camera,
            d: 57,
            on: g.firstPerson,
          ),
        ),
        if (g.radarActive)
          place(
            14,
            151,
            bar(
              caption('RADAR  ${g.powerTimer.ceil()}s', 15),
              color: const Color(0xff04877e),
            ),
          ),
        if (g.alert > 0)
          const Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    radius: .74,
                    colors: [Colors.transparent, Color(0x75ff3d27)],
                    stops: [.49, 1],
                  ),
                ),
              ),
            ),
          ),
      ],
      centered(
        11,
        bar(
          line([
            const Icon(Icons.timer_rounded, color: gold, size: 27),
            caption(timer, 31, sec < 10 ? coral : Colors.white),
          ]),
          pad: 22,
          v: 8,
        ),
      ),
      if (!g.frozen)
        centered(
          68,
          bar(
            line([
              Icon(
                g.seeking
                    ? Icons.search
                    : g.alert > 0
                    ? Icons.visibility
                    : Icons.visibility_off,
                color: Colors.white,
                size: 19,
              ),
              caption(state, 16),
            ]),
            color: g.seeking || g.alert > 0
                ? const Color(0xffdb502e)
                : const Color(0xff008b86),
            v: 4,
          ),
        ),
      place(
        748,
        16,
        bar(
          line([
            const Icon(Icons.people_alt, size: 27, color: Colors.white),
            caption('${g.seeking ? g.caught : g.free.length}/4', 23),
          ]),
          pad: 16,
          v: 10,
        ),
      ),
      place(
        882,
        12,
        actionButton('', Icons.pause_rounded, pause, w: 59, h: 57, text: 29),
      ),
      if (g.frozen) ...[
        const Positioned.fill(child: ColoredBox(color: navy)),
        centered(
          91,
          const Icon(Icons.visibility_off_rounded, color: mint, size: 75),
        ),
        centered(182, caption('They are hiding!', 36)),
        centered(236, caption(timer, 64, gold)),
        centered(
          321,
          caption(
            g.quick
                ? 'Find all four players in 60 seconds.'
                : 'Find all four players in 2 minutes.',
            20,
          ),
        ),
        centered(
          386,
          actionButton(
            'SKIP COUNTDOWN',
            Icons.fast_forward_rounded,
            g.skip,
            w: 262,
            color: gold,
          ),
        ),
        place(
          882,
          12,
          actionButton('', Icons.pause_rounded, pause, w: 59, h: 57, text: 29),
        ),
      ] else ...[
        pad(g),
        place(
          44,
          518,
          SizedBox(
            width: 128,
            child: LinearProgressIndicator(
              value: g.stamina,
              minHeight: 7,
              borderRadius: BorderRadius.circular(7),
              backgroundColor: navy,
              color: g.tired ? coral : mint,
            ),
          ),
        ),
        place(
          755,
          333,
          actionButton(
            !g.seeking
                ? (g.peek > 0 ? 'BACK' : 'PEEK')
                : tag
                ? 'TAG'
                : g.scanDelay > .01
                ? 'SCAN ${g.scanDelay.ceil()}'
                : 'SEARCH',
            !g.seeking
                ? Icons.visibility_rounded
                : tag
                ? Icons.touch_app
                : Icons.search_rounded,
            g.action,
            color: tag ? mint : gold,
            w: 175,
            h: 60,
            text: 23,
          ),
        ),
        place(
          611,
          338,
          actionButton(
            g.powerDelay > 0
                ? '${g.powerDelay.ceil()}s'
                : g.seeking
                ? 'RADAR'
                : 'DASH',
            g.seeking ? Icons.radar_rounded : Icons.bolt_rounded,
            g.power,
            color: g.powerDelay > 0 ? navy : mint,
            w: 131,
            h: 54,
            text: 19,
          ),
        ),
        place(666, 429, roundKey(Icons.arrow_upward_rounded, g.jump, d: 67)),
        place(
          751,
          420,
          roundKey(
            g.seeking
                ? Icons.flashlight_on_rounded
                : Icons.airline_seat_legroom_reduced_rounded,
            g.toggle,
            on: g.seeking ? g.lamp : g.me.down,
          ),
        ),
        place(
          849,
          420,
          Listener(
            onPointerDown: (_) {
              sprint = true;
              g.me.down = false;
            },
            onPointerCancel: (_) => sprint = false,
            onPointerUp: (_) => sprint = false,
            child: roundKey(Icons.directions_run_rounded, () {}, on: sprint),
          ),
        ),
        if (g.noticeTime > 0)
          centered(
            121,
            bar(caption(g.notice, 19), color: const Color(0xcd1c1f48)),
          )
        else if (g.elapsed < 5 || (g.seeking && g.elapsed < 26))
          centered(
            475,
            bar(
              caption(
                g.seeking
                    ? 'Search, follow prints, then TAG'
                    : 'Drag to look around',
                16,
              ),
              color: const Color(0xb51a1d48),
            ),
          ),
      ],
      if (g.paused)
        cover('Paused', [
          caption(
            '${mapNames[layout]}   •   ${g.seeking ? "Seeker" : "Hider"}',
            19,
          ),
          actionButton('RESUME', Icons.play_arrow, pause, color: gold, w: 216),
          line([
            actionButton('Restart', Icons.replay, start),
            actionButton('Home', Icons.home, home),
          ]),
          caption('Drag to turn. Hold the running button to sprint.', 15),
        ]),
      if (g.won != null)
        cover(
          g.won!
              ? 'You win!'
              : g.seeking
              ? 'Time is up!'
              : 'Found you!',
          [
            caption(
              g.seeking
                  ? '${g.caught} of 4 found'
                  : g.won!
                  ? 'You stayed hidden!'
                  : 'Try another hiding spot.',
              22,
            ),
            line([
              const Icon(Icons.stars_rounded, color: gold, size: 31),
              caption('+${g.reward} coins', 23, gold),
            ]),
            caption(
              '${g.collected}/5 kites   •   ${levels[g.difficulty]}   •   ${g.quick ? "Rush" : "Classic"}',
              16,
            ),
            line([
              actionButton('Home', Icons.home, home),
              actionButton('Play again', Icons.replay, start, color: gold),
            ]),
          ],
          medal: g.won!
              ? Icons.emoji_events_rounded
              : Icons.sports_esports_rounded,
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final g = game;
    return PopScope(
      canPop: g == null && panel.isEmpty,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) back();
      },
      child: Material(
        color: navy,
        child: LayoutBuilder(
          builder: (context, box) {
            final w = box.maxWidth, h = box.maxHeight;
            final scale = math.min(w / 960, h / 540);
            final panelWidth = g == null ? 960.0 : w / scale;
            return Stack(
              fit: StackFit.expand,
              children: [
                if (g != null)
                  Positioned.fill(child: IgnorePointer(child: world)),
                if (g != null &&
                    (!ready || g.frozen || g.won != null || g.paused))
                  ColoredBox(
                    color: !ready || g.frozen ? navy : const Color(0x47111638),
                  ),
                if (w < h) const ColoredBox(color: navy),
                if (w < h)
                  Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 14,
                      children: [
                        const Icon(
                          Icons.screen_rotation,
                          color: gold,
                          size: 72,
                        ),
                        caption('Rotate to play', 26),
                      ],
                    ),
                  )
                else
                  Center(
                    child: SizedBox(
                      width: panelWidth * scale,
                      height: 540 * scale,
                      child: FittedBox(
                        child: SizedBox(
                          width: panelWidth,
                          height: 540,
                          child: Stack(
                            children: [
                              if (g != null)
                                Positioned.fill(
                                  child: Listener(
                                    behavior: HitTestBehavior.opaque,
                                    onPointerMove: (e) {
                                      if (e.down && g.active && !g.frozen)
                                        rotate(g, e.localDelta);
                                    },
                                  ),
                                ),
                              Center(
                                child: SizedBox(
                                  width: 960,
                                  height: 540,
                                  child: Stack(
                                    clipBehavior: Clip.none,
                                    children: [
                                      if (g == null)
                                        ...lobby()
                                      else if (failed)
                                        cover('Could not load 3D', [
                                          caption(
                                            'Check that Android System WebView or your browser supports WebGL.',
                                            18,
                                          ),
                                          actionButton(
                                            'Home',
                                            Icons.home,
                                            home,
                                            color: gold,
                                          ),
                                        ])
                                      else if (!ready) ...[
                                        const Positioned.fill(
                                          child: ColoredBox(color: navy),
                                        ),
                                        centered(
                                          203,
                                          const CircularProgressIndicator(
                                            color: mint,
                                          ),
                                        ),
                                        centered(
                                          271,
                                          caption(
                                            'Opening ${mapNames[layout]}...',
                                            23,
                                          ),
                                        ),
                                      ] else
                                        ...hud(g),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class Radar extends CustomPainter {
  final Round g;
  Radar(this.g);
  @override
  void paint(Canvas c, Size s) {
    final r = s.width / 2, center = Offset(r, r);
    c.drawCircle(center, r, Paint()..color = Colors.white70);
    c.drawCircle(center, r - 2, Paint()..color = navy);
    c.save();
    c.clipPath(Path()..addOval(Rect.fromCircle(center: center, radius: r - 6)));
    c.drawColor(const Color(0xff3c4773), BlendMode.srcOver);
    c.translate(r, r);
    c.rotate(-g.yaw);
    c.scale(g.radarActive ? 2.35 : 7.6);
    c.translate(-g.me.x, -g.me.z);
    final paint = Paint();
    for (int i = 0; i < g.board.data.length; i++) {
      final char = g.board.data[i];
      if (char == '.') continue;
      paint.color = switch (char) {
        'T' || 'H' => const Color(0xff409276),
        'C' || 'B' => const Color(0xffdf9954),
        _ => const Color(0xff988398),
      };
      c.drawRect(
        Rect.fromLTWH(i % size - .49, i ~/ size - .49, .98, .98),
        paint,
      );
    }
    if (g.radarActive) {
      for (final k in g.free) {
        c.drawCircle(Offset(k.x, k.z), 1.76, paint..color = Colors.white);
        c.drawCircle(Offset(k.x, k.z), 1.32, paint..color = coral);
      }
    } else {
      for (final i in g.kites) {
        c.drawCircle(
          Offset((i % size).toDouble(), (i ~/ size).toDouble()),
          .48,
          paint..color = gold,
        );
      }
    }
    for (int i in g.prints)
      c.drawCircle(
        Offset((i % size).toDouble(), (i ~/ size).toDouble()),
        .17,
        paint..color = mint,
      );
    if (!g.seeking && !g.counting) {
      final k = g.seeker;
      c.save();
      c.translate(k.x, k.z);
      c.rotate(k.face);
      c.drawArc(
        Rect.fromCircle(center: Offset.zero, radius: 5),
        -2.5,
        1.85,
        true,
        paint..color = const Color(0x66ffb844),
      );
      c.drawCircle(Offset.zero, .65, paint..color = coral);
      c.restore();
    }
    c.restore();
    c.save();
    c.translate(r, r);
    final arrow = Path()
      ..moveTo(0, -11)
      ..lineTo(8, 8)
      ..lineTo(0, 5)
      ..lineTo(-8, 8)
      ..close();
    if (g.radarActive) c.scale(.55);
    c.drawPath(
      arrow,
      paint
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = 3.5,
    );
    c.drawPath(
      arrow,
      paint
        ..color = g.seeking ? coral : mint
        ..style = PaintingStyle.fill,
    );
    c.restore();
  }

  @override
  bool shouldRepaint(Radar old) => true;
}
