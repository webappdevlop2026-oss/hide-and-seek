import 'dart:collection';
import 'dart:math' as math;

const size = 25;
const mapNames = ['Mango Lane', 'Kite Square', 'Lantern Mela'];
const int hideTime = 20, huntTime = 120;

class Board {
  final List<String> data;
  final List<int> open = [], corners = [];
  Board(int layout) : data = _build(layout) {
    for (int i = 0; i < size * size; i++) {
      if (!solid(i)) {
        open.add(i);
        if (around(i).length <= 2) corners.add(i);
      }
    }
  }
  static List<String> _build(int mode) {
    final cells = List.filled(size * size, '.');
    void block(int x, int z, int width, int depth, String material) {
      for (int j = z; j < z + depth; j++) {
        for (int i = x; i < x + width; i++) {
          cells[j * size + i] = material;
        }
      }
    }

    // Four roofed rooms, with doorways facing the central lane.
    void shop(int x, int z, bool south) {
      block(x, z, 5, 1, 'W');
      block(x, z + 4, 5, 1, 'W');
      block(x, z, 1, 5, 'W');
      block(x + 4, z, 1, 5, 'W');
      block(x + 2, z + (south ? 4 : 0), 1, 1, '.');
      block(x + 1, z + 2, 1, 1, 'C');
    }

    if (mode == 2) {
      // The fair has a central avenue, three rooms with side paths and market stalls.
      shop(2, 2, true);
      shop(18, 2, true);
      shop(2, 16, false);
      for (final (x, z, w, d, t) in [
        (9, 3, 2, 1, 'B'),
        (14, 3, 2, 1, 'B'),
        (12, 5, 1, 2, 'H'),
        (2, 8, 3, 1, 'C'),
        (7, 7, 2, 1, 'H'),
        (16, 7, 2, 1, 'H'),
        (20, 8, 2, 1, 'C'),
        (4, 11, 2, 1, 'B'),
        (8, 10, 1, 2, 'R'),
        (10, 9, 1, 1, 'T'),
        (14, 9, 1, 1, 'T'),
        (16, 11, 2, 1, 'B'),
        (20, 11, 2, 1, 'B'),
        (1, 13, 2, 1, 'H'),
        (6, 13, 2, 1, 'C'),
        (10, 14, 1, 2, 'H'),
        (14, 14, 1, 2, 'H'),
        (18, 14, 1, 2, 'R'),
        (21, 14, 2, 1, 'C'),
        (8, 17, 2, 1, 'B'),
        (15, 17, 2, 1, 'B'),
        (19, 17, 2, 2, 'T'),
        (22, 18, 1, 2, 'H'),
        (9, 19, 1, 2, 'C'),
        (16, 20, 2, 1, 'C'),
        (20, 21, 2, 1, 'B'),
        (12, 22, 2, 1, 'H'),
        (6, 22, 2, 1, 'T'),
      ]) {
        block(x, z, w, d, t);
      }
    } else if (mode == 0) {
      shop(3, 3, true);
      shop(17, 3, true);
      shop(3, 16, false);
      shop(17, 16, false);
      for (final (x, z, w, d, t) in [
        (10, 2, 1, 3, 'C'),
        (14, 2, 2, 1, 'H'),
        (13, 6, 2, 2, 'T'),
        (9, 8, 2, 1, 'C'),
        (1, 10, 3, 1, 'C'),
        (6, 10, 1, 4, 'H'),
        (3, 12, 1, 2, 'T'),
        (15, 11, 1, 2, 'R'),
        (8, 12, 2, 1, 'C'),
        (16, 10, 2, 1, 'C'),
        (19, 12, 1, 3, 'H'),
        (21, 10, 2, 2, 'T'),
        (21, 14, 2, 1, 'C'),
        (10, 15, 1, 3, 'C'),
        (13, 14, 2, 1, 'H'),
        (15, 17, 1, 2, 'T'),
        (13, 19, 1, 1, 'C'),
        (9, 21, 2, 1, 'H'),
        (14, 22, 3, 1, 'C'),
        (2, 22, 2, 1, 'H'),
      ]) {
        block(x, z, w, d, t);
      }
    } else {
      shop(3, 9, true);
      shop(17, 9, true);
      shop(10, 2, true);
      for (final (x, z, w, d, t) in [
        (2, 3, 1, 3, 'C'),
        (5, 3, 2, 2, 'T'),
        (7, 6, 2, 1, 'H'),
        (16, 3, 1, 4, 'C'),
        (19, 5, 3, 1, 'H'),
        (20, 2, 2, 1, 'C'),
        (9, 10, 1, 3, 'H'),
        (11, 8, 3, 1, 'C'),
        (14, 10, 1, 3, 'T'),
        (2, 16, 3, 1, 'H'),
        (7, 16, 3, 1, 'C'),
        (6, 17, 1, 2, 'R'),
        (14, 16, 3, 1, 'C'),
        (20, 16, 2, 2, 'T'),
        (4, 19, 2, 3, 'T'),
        (9, 19, 1, 2, 'H'),
        (14, 19, 1, 2, 'H'),
        (18, 19, 1, 3, 'C'),
        (21, 21, 2, 1, 'C'),
        (11, 22, 3, 1, 'C'),
      ]) {
        block(x, z, w, d, t);
      }
    }
    block(0, 0, size, 1, '#');
    block(0, size - 1, size, 1, '#');
    block(0, 0, 1, size, '#');
    block(size - 1, 0, 1, size, '#');
    return cells;
  }

  bool solid(int i) => i < 0 || i >= data.length || data[i] != '.';
  bool wall(double x, double z) =>
      x < .5 ||
      z < .5 ||
      x >= size - 1.5 ||
      z >= size - 1.5 ||
      solid(z.round() * size + x.round());
  bool fits(double x, double z) {
    const r = .205;
    return !wall(x - r, z - r) &&
        !wall(x + r, z - r) &&
        !wall(x - r, z + r) &&
        !wall(x + r, z + r);
  }

  List<int> around(int i) =>
      [i - 1, i + 1, i - size, i + size].where((j) => !solid(j)).toList();
  // Exact segment traversal. At diagonal corners, test both adjoining cells.
  bool clear(double x, double z, double endX, double endZ) {
    int ix = x.round(), iz = z.round(), tx = endX.round(), tz = endZ.round();
    final dx = endX - x, dz = endZ - z;
    int sx = dx < 0 ? -1 : 1, sz = dz < 0 ? -1 : 1;
    double a = dx == 0 ? double.infinity : 1 / dx.abs(),
        b = dz == 0 ? double.infinity : 1 / dz.abs();
    double ax = (.5 + sx * (ix - x)) * a, az = (.5 + sz * (iz - z)) * b;
    while (ix != tx || iz != tz) {
      if ((ax - az).abs() < 1e-8 &&
          (solid(iz * size + ix + sx) || solid((iz + sz) * size + ix)))
        return false;
      if ((ax < az && ix != tx) || iz == tz) {
        ix += sx;
        ax += a;
      } else {
        iz += sz;
        az += b;
      }
      if (solid(iz * size + ix)) return false;
    }
    return true;
  }

  List<int> path(int start, int goal) {
    if (start == goal || solid(goal)) return [];
    final from = List.filled(data.length, -1), q = Queue<int>()..add(start);
    from[start] = start;
    while (q.isNotEmpty) {
      int i = q.removeFirst();
      if (i == goal) break;
      for (final j in [i - 1, i + 1, i - size, i + size]) {
        if (!solid(j) && from[j] < 0) {
          from[j] = i;
          q.add(j);
        }
      }
    }
    if (from[goal] < 0) return [];
    final out = <int>[];
    for (int j = goal; j != start; j = from[j]) {
      out.add(j);
    }
    return out.reversed.toList();
  }
}

class Kid {
  double x,
      z,
      face,
      walk = 0,
      height = 0,
      v = 0,
      nextThink = 0,
      evade = 0,
      stuck = 0;
  bool down = false, found = false, moving = false;
  int destination = -1;
  List<int> route = [];
  Kid(this.x, this.z, [this.face = 0]);
  int get tile => x.round() + size * z.round();
  double distance(Kid p) =>
      math.sqrt(math.pow(x - p.x, 2) + math.pow(z - p.z, 2));
  double angleTo(Kid p) => math.atan2(p.x - x, z - p.z);
  List<num> toView() => [
    x,
    z,
    face,
    walk,
    height,
    down ? 1 : 0,
    found ? 1 : 0,
    moving ? 1 : 0,
  ];
}

class Round {
  final bool seeking;
  final Board board;
  final math.Random rng;
  final kids = [
    Kid(12, 12, math.pi),
    Kid(12, 20),
    Kid(10, 20),
    Kid(14, 21),
    Kid(12, 18),
  ];
  Kid get me => kids[seeking ? 0 : 1];
  Kid get seeker => kids.first;
  Iterable<Kid> get free => kids.skip(1).where((k) => !k.found);
  int get caught => 4 - free.length;
  double hide = hideTime.toDouble(),
      remaining = huntTime.toDouble(),
      yaw = 0,
      stamina = 1,
      scanDelay = 0,
      peek = 0,
      noticeTime = 0,
      alert = 0,
      elapsed = 0;
  double moveX = 0, moveY = 0, turn = 0, stepSound = 0;
  bool lamp = true, run = false, tired = false, paused = false, spotted = false;
  bool? won;
  String notice = '';
  List<String> sounds = [];
  List<int> prints = [];
  int lastSeen = -1;
  double chase = 0;
  double get pace => [.79, 1.0, 1.17][difficulty];
  bool get counting => hide > 0;
  bool get frozen => counting && seeking;
  bool get active => !paused && won == null;
  final bool quick;
  final int difficulty;
  final List<int> kites = [];
  static const maxKites = 5;
  int get collected => maxKites - kites.length;
  bool firstPerson = false;
  double pitch = 0, powerTimer = 0, powerDelay = 0;
  bool get radarActive => seeking && powerTimer > 0;
  bool get dashing => !seeking && powerTimer > 0;
  int get reward =>
      10 * collected +
      (won == true ? (difficulty == 2 ? 75 : 50) : (seeking ? caught * 5 : 0));
  Round({
    required this.seeking,
    int layout = 0,
    int? seed,
    this.quick = false,
    this.difficulty = 1,
  }) : board = Board(layout),
       rng = math.Random(seed) {
    if (quick) {
      hide = 10;
      remaining = 60;
    }
    // Distribute one collectible per district and one easy-to-find starter.
    final starter = (seeking ? 10 : 17) * size + 12;
    if (!board.solid(starter)) kites.add(starter);
    for (final (x0, z0) in [(2, 2), (14, 2), (2, 14), (14, 14)]) {
      final spots = board.open
          .where(
            (i) =>
                i % size >= x0 &&
                i % size <= x0 + 8 &&
                i ~/ size >= z0 &&
                i ~/ size <= z0 + 8 &&
                !kids.any((k) => k.tile == i) &&
                !kites.contains(i),
          )
          .toList();
      kites.add(spots[rng.nextInt(spots.length)]);
    }
    if (kites.length < maxKites)
      kites.add(
        board.open.firstWhere(
          (i) => !kites.contains(i) && !kids.any((k) => k.tile == i),
        ),
      );
    if (seeking) {
      seeker.face = 0;
    }
    for (final k in free) {
      if (k != me) plan(k, cover(k));
    }
  }
  void resetInput() {
    moveX = moveY = turn = 0;
    run = false;
  }

  void say(String msg, [double sec = 1.5]) {
    notice = msg;
    noticeTime = sec;
  }

  void finish(bool success) {
    if (won != null) return;
    won = success;
    resetInput();
    sounds.add(success ? 'win' : 'lose');
  }

  void skip() {
    if (!frozen || !active) return;
    // Advance the other four characters normally during a skipped countdown.
    while (counting) {
      step(1 / 30);
    }
  }

  void power() {
    if (!active || frozen || powerDelay > 0) return;
    powerTimer = seeking ? 4 : .62;
    powerDelay = seeking ? 18 : 10;
    if (!seeking) {
      me.down = false;
      peek = 0;
    }
    say(seeking ? 'Radar on • Check the map' : 'Dash!', seeking ? 1.8 : .62);
    sounds.add(seeking ? 'scan' : 'dash');
  }

  void camera() {
    if (!active || frozen) return;
    firstPerson = !firstPerson;
    peek = 0;
    pitch = 0;
    say(firstPerson ? 'First person' : 'Follow camera', .9);
  }

  void look(double dx, double dy) {
    if (!active || frozen) return;
    yaw += dx;
    pitch = (pitch - dy).clamp(-.52, .61);
  }

  void collect() {
    for (int i = 0; i < kites.length; i++) {
      final t = kites[i], dx = me.x - t % size, dz = me.z - t ~/ size;
      if (dx * dx + dz * dz < .34) {
        kites.removeAt(i);
        sounds.add('kite');
        say(
          kites.isEmpty ? 'All five kites!  +10' : 'Kite   $collected/5   +10',
          1.15,
        );
        break;
      }
    }
  }

  void jump() {
    if (!active || frozen || me.height > 0 || me.v > 0) return;
    me.down = false;
    me.v = 3.75;
    sounds.add('jump');
  }

  void toggle() {
    if (!active || frozen) return;
    if (seeking) {
      lamp = !lamp;
    } else {
      me.down = !me.down;
      run = false;
    }
    sounds.add('tap');
  }

  bool sees(Kid target, {bool player = false}) {
    final d = target.distance(seeker);
    if (counting ||
        target.found ||
        d >
            (player
                ? 12
                : target.down
                ? 4.1 * pace
                : 8.3 * pace))
      return false;
    return (d < 1.25 ||
            math.cos(seeker.angleTo(target) - (player ? yaw : seeker.face)) >
                (player ? .22 : .38)) &&
        board.clear(seeker.x, seeker.z, target.x, target.z);
  }

  Kid? get reachable {
    if (!seeking || counting) return null;
    for (final k in free) {
      if (k.distance(me) <= 2.15 && sees(k, player: true)) return k;
    }
    return null;
  }

  void take(Kid kid) {
    kid.found = true;
    sounds.add('tag');
    say('Found!   $caught / 4');
    chase = 0;
    lastSeen = -1;
    prints = [];
    scanDelay = 0;
    if (kid == me || caught == 4) {
      finish(seeking);
    }
  }

  void action() {
    if (!active || frozen) return;
    if (!seeking) {
      peek = peek > 0 ? 0 : 2.6;
      sounds.add('tap');
      return;
    }
    final near = reachable;
    if (near != null) {
      take(near);
      return;
    }
    if (scanDelay > 0) {
      say('Get closer to tag', .85);
      return;
    }
    List<int>? shortest;
    for (final k in free) {
      final route = board.path(me.tile, k.tile);
      if (shortest == null || route.length < shortest.length) shortest = route;
    }
    prints = (shortest ?? []).take(9).toList();
    scanDelay = [3.5, 5.5, 7.0][difficulty];
    sounds.add('scan');
    say('Follow the footprints');
  }

  int cover(Kid kid, {bool flee = false}) {
    double best = -1e9;
    int goal = kid.tile;
    for (int n = 0; n < 40; n++) {
      final options = n < 20 && board.corners.isNotEmpty
          ? board.corners
          : board.open;
      final i = options[rng.nextInt(options.length)];
      final x = (i % size).toDouble(), z = (i ~/ size).toDouble();
      final ds = math.sqrt(
        math.pow(x - seeker.x, 2) + math.pow(z - seeker.z, 2),
      );
      final dk = math.sqrt(math.pow(x - kid.x, 2) + math.pow(z - kid.z, 2));
      if (flee && dk > 8) continue;
      double score =
          math.min(10.0, ds) * .6 +
          (board.clear(x, z, seeker.x, seeker.z) ? 0 : 5) +
          (4 - board.around(i).length) * 1.2 +
          rng.nextDouble() * 5 -
          dk * (flee ? .55 : .04);
      for (final other in free) {
        if (other == kid || other.destination < 0) continue;
        if (((other.destination % size) - x).abs() +
                ((other.destination ~/ size) - z).abs() <
            5)
          score -= 7;
      }
      if (score > best) {
        best = score;
        goal = i;
      }
    }
    return goal;
  }

  void plan(Kid k, int dest) {
    k.destination = dest;
    k.route = board.path(k.tile, dest);
    if (k.route.isNotEmpty &&
        ((k.x - k.x.round()).abs() > .23 || (k.z - k.z.round()).abs() > .23)) {
      k.route.insert(0, k.tile);
    }
  }

  void slide(Kid k, double dx, double dz) {
    final ox = k.x, oz = k.z;
    if (board.fits(k.x + dx, k.z)) k.x += dx;
    if (board.fits(k.x, k.z + dz)) k.z += dz;
    final d = math.sqrt((k.x - ox) * (k.x - ox) + (k.z - oz) * (k.z - oz));
    k.moving = d > .00001;
    k.walk += d * 5.8;
  }

  void follow(Kid k, double speed, double dt, {Kid? target}) {
    if (target == null && k.route.isEmpty) {
      k.moving = false;
      return;
    }
    final dx = target != null ? target.x - k.x : k.route.first % size - k.x;
    final dz = target != null ? target.z - k.z : k.route.first ~/ size - k.z;
    final d = math.sqrt(dx * dx + dz * dz);
    if (d < .06) {
      if (target == null) k.route.removeAt(0);
      return;
    }
    k.face = math.atan2(dx, -dz);
    final s = math.min(speed * dt, d) / d;
    slide(k, dx * s, dz * s);
    k.stuck = k.moving ? 0 : k.stuck + dt;
    if (k.stuck > .25) {
      k.stuck = 0;
      plan(k, k.destination);
    }
  }

  void hiderAI(Kid k, double dt) {
    k.nextThink -= dt;
    k.evade -= dt;
    if (k.nextThink <= 0) {
      k.nextThink = .25 + rng.nextDouble() * .22;
      if (!counting && k.distance(seeker) < 4.4 && k.evade <= 0 && sees(k)) {
        plan(k, cover(k, flee: true));
        k.evade = 4 + rng.nextDouble() * 3;
      } else if (!counting && k.route.isEmpty && rng.nextDouble() < .006) {
        plan(k, cover(k));
      }
    }
    k.down = k.route.isEmpty;
    follow(k, (k.evade > 0 ? 1.65 : 1.98) * (seeking ? pace : 1.0), dt);
  }

  void seekerAI(double dt) {
    final s = seeker;
    s.nextThink -= dt;
    chase -= dt;
    Kid? prey;
    for (final k in free) {
      if (sees(k) && (prey == null || s.distance(k) < s.distance(prey)))
        prey = k;
    }
    if (prey != null) {
      lastSeen = prey.tile;
      chase = 2.3;
      if (s.distance(prey) < .91) {
        take(prey);
        s.route.clear();
        return;
      }
      if (s.stuck < .15) {
        follow(s, 2.38 * pace, dt, target: prey);
        return;
      }
    }
    if (s.nextThink <= 0) {
      s.nextThink = .36;
      if (chase > 0 && lastSeen >= 0) {
        plan(s, lastSeen);
      } else if (s.route.isEmpty) {
        // Check promising hiding areas, without reading a hidden player's current location.
        final options = rng.nextBool() && board.corners.isNotEmpty
            ? board.corners
            : board.open;
        plan(s, options[rng.nextInt(options.length)]);
      }
    }
    follow(s, (chase > 0 ? 2.38 : 1.94) * pace, dt);
  }

  void step(double dt) {
    if (!active) return;
    elapsed += dt;
    noticeTime -= dt;
    powerTimer = math.max(0, powerTimer - dt);
    powerDelay = math.max(0, powerDelay - dt);
    peek = math.max(0, peek - dt);
    scanDelay = math.max(0, scanDelay - dt);
    if (scanDelay < 1.5) prints.clear();
    if (counting) {
      hide = math.max(0, hide - dt);
      if (!counting) {
        sounds.add('start');
        say(seeking ? 'Find all four!' : 'The seeker is coming!');
      }
    } else {
      remaining = math.max(0, remaining - dt);
      if (remaining == 0) {
        finish(!seeking);
        return;
      }
    }
    if (!frozen) {
      yaw += turn * dt * 2.75;
      final input = math.sqrt(moveX * moveX + moveY * moveY);
      final mx = dashing && input < .15 ? 0.0 : moveX,
          my = dashing && input < .15 ? 1.0 : moveY;
      final mag = math.sqrt(mx * mx + my * my);
      final fast = run && !tired && mag > .05 && !me.down;
      stamina = (stamina + (fast ? -.21 : .14) * dt).clamp(0.0, 1.0);
      if (stamina <= 0) tired = true;
      if (stamina > .34) tired = false;
      final stride =
          dt *
          (dashing
              ? 6.15
              : me.down
              ? 1.18
              : fast
              ? 3.78
              : 2.46) /
          math.max(1, mag);
      slide(
        me,
        (mx * math.cos(yaw) + my * math.sin(yaw)) * stride,
        (mx * math.sin(yaw) - my * math.cos(yaw)) * stride,
      );
      me.face = seeking || mag < .05 ? yaw : yaw + math.atan2(mx, my);
      collect();
      me.v -= 10.5 * dt;
      me.height = math.max(0, me.height + me.v * dt);
      if (me.height == 0) me.v = 0;
      if (me.moving && me.height == 0 && me.walk >= stepSound) {
        stepSound = me.walk + 3.14;
        sounds.add('step');
      }
    }
    for (final k in free) {
      if (k != me) hiderAI(k, dt);
    }
    if (!seeking && !counting) {
      seekerAI(dt);
    }
    final seen = !seeking && sees(me);
    if (seen && !spotted) {
      sounds.add('alert');
    }
    spotted = seen;
    alert = math.max(0, alert - dt);
    if (seen) alert = .8;
  }

  Map<String, dynamic> snapshot() => {
    'kids': kids.map((k) => k.toView()).toList(),
    'p': seeking ? 0 : 1,
    'yaw': yaw,
    'peek': peek > 0,
    'lamp': lamp,
    'marks': prints,
    'time': elapsed,
    'first': firstPerson,
    'pitch': pitch,
    'dash': dashing,
    'kites': kites,
  };
}
