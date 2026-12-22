import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// His name, everywhere it appears. Change it here.
const mascotName = 'Maurice Maupassant';

/// What the mascot is doing. Changing it eases him from one pose to the next.
enum MascotMood {
  idle,    // the pose from the original drawing
  wave,
  point,   // right hand out, towards the board
  think,   // twirling the mustache
  cheer,   // both hands up, hat hopping
  oops,    // shrug
}

/// The BingoChess mascot, redrawn from the original 512x512 picture as vector shapes so that he is
/// sharp at any size and his arms, eyes, mouth, mustache and hat can move.
///
/// Honours the system's "reduce motion" setting: he still changes pose, but nothing loops.
class Mascot extends StatefulWidget {
  final MascotMood mood;
  final bool talking;
  final double size;
  final Offset look;      // where the eyes point, -1..1 on each axis; zero = as drawn

  const Mascot({super.key, this.mood = MascotMood.idle, this.talking = false, this.size = 240, this.look = Offset.zero});

  @override
  State<Mascot> createState() => _MascotState();
}

class _MascotState extends State<Mascot> with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  late final _Figure _fig = _Figure(_poses[widget.mood]!);
  Duration _last = Duration.zero;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(Mascot old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    if (MediaQuery.disableAnimationsOf(context)) {
      _ticker.stop();
      _last = Duration.zero;
      _fig.still(_poses[widget.mood]!, widget.look);
    } else if (!_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    }
  }

  void _tick(Duration now) {
    final dt = min(0.05, (now - _last).inMicroseconds / 1e6);
    _last = now;
    _fig.advance(dt, widget.mood, widget.talking, widget.look);
  }

  @override
  void dispose() {
    _ticker.dispose();
    _fig.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$mascotName, the BingoChess mascot',
    image: true,
    child: RepaintBoundary(
      child: CustomPaint(size: Size.square(widget.size), painter: _MascotPainter(_fig)),
    ),
  );
}

/// Joint positions, in the original picture's coordinates.
class _Pose {
  final List<Offset> left, right;      // arms, shoulder to wrist (4 points each)
  final double brow;                   // raise, in pixels
  final double browTilt;               // worried (+) or stern (-)
  final double mouth;                  // 0 = the drawn smirk, 1 = wide open
  final double tilt;                   // head lean, radians
  const _Pose(this.left, this.right, {this.brow = 0, this.browTilt = 0, this.mouth = 0, this.tilt = 0});

  static _Pose lerp(_Pose a, _Pose b, double t) {
    double d(double x, double y) => x + (y - x) * t;
    List<Offset> l(List<Offset> x, List<Offset> y) => [for (var i = 0; i < x.length; i++) Offset.lerp(x[i], y[i], t)!];
    return _Pose(l(a.left, b.left), l(a.right, b.right),
        brow: d(a.brow, b.brow), browTilt: d(a.browTilt, b.browTilt), mouth: d(a.mouth, b.mouth), tilt: d(a.tilt, b.tilt));
  }
}

const _restL = [Offset(122, 415), Offset(106, 330), Offset(112, 243), Offset(84, 192)];
const _restR = [Offset(384, 424), Offset(410, 396), Offset(436, 383), Offset(463, 391)];

const Map<MascotMood, _Pose> _poses = {
  MascotMood.idle: _Pose(_restL, _restR),
  MascotMood.wave: _Pose([Offset(122, 415), Offset(88, 345), Offset(94, 260), Offset(78, 190)], _restR, brow: 4, mouth: 0.35, tilt: -0.03),
  MascotMood.point: _Pose(_restL, [Offset(384, 424), Offset(416, 396), Offset(442, 364), Offset(470, 338)], brow: 3, tilt: 0.04),
  MascotMood.think: _Pose(_restL, [Offset(384, 424), Offset(446, 398), Offset(420, 336), Offset(362, 312)], brow: 2, browTilt: -3, tilt: 0.03),
  MascotMood.cheer: _Pose([Offset(122, 415), Offset(74, 340), Offset(88, 240), Offset(68, 150)],
      [Offset(384, 424), Offset(436, 345), Offset(424, 245), Offset(444, 152)], brow: 8, mouth: 1),
  MascotMood.oops: _Pose([Offset(122, 415), Offset(88, 398), Offset(72, 362), Offset(48, 338)],
      [Offset(384, 424), Offset(422, 400), Offset(440, 364), Offset(464, 340)], brow: 5, browTilt: 5, tilt: -0.05),
};

/// The live state between frames; the painter listens to it.
class _Figure extends ChangeNotifier {
  _Pose pose;
  Offset look = Offset.zero;
  double time = 0, talk = 0, lift = 0, hat = 0, breath = 0, lid = 1, twirl = 0;
  double _cheer = 0, _wave = 0, _think = 0, _nextBlink = 2.5;
  final _rnd = Random();

  _Figure(this.pose);

  void still(_Pose p, Offset l) {
    pose = p;
    look = l;
    talk = lift = hat = breath = twirl = _cheer = _wave = _think = 0;
    lid = 1;
    notifyListeners();
  }

  void advance(double dt, MascotMood mood, bool talking, Offset target) {
    time += dt;
    final k = 1 - exp(-dt * 9);                          // eases about 90% of the way in a quarter second
    double ease(double v, bool on) => v + ((on ? 1 : 0) - v) * k;
    _cheer = ease(_cheer, mood == MascotMood.cheer);
    _wave = ease(_wave, mood == MascotMood.wave);
    _think = ease(_think, mood == MascotMood.think);

    // The moving parts of a mood are added to its target, so they fade in and out with it.
    final base = _poses[mood]!;
    final sway = sin(time * 1.7) * 3, swing = sin(time * 9) * 24 * _wave, pump = sin(time * 11) * 10 * _cheer;
    final fiddle = Offset(cos(time * 7), sin(time * 7)) * 5 * _think;
    pose = _Pose.lerp(pose, _Pose(
      [base.left[0], base.left[1], base.left[2] + Offset(sway + swing * 0.3, 0), base.left[3] + Offset(sway + swing, swing.abs() * 0.15 - pump)],
      [base.right[0], base.right[1], base.right[2] + Offset(0, sway * 0.6), base.right[3] + Offset(0, sway + pump) + fiddle],
      brow: base.brow, browTilt: base.browTilt, mouth: base.mouth, tilt: base.tilt,
    ), k);

    look = Offset.lerp(look, target, k)!;
    breath = sin(time * 2.1);
    talk += ((talking ? 0.35 + 0.45 * (sin(time * 17) * sin(time * 6.3)).abs() : 0) - talk) * min(1, dt * 22);
    lift = sin(time * 8).abs() * 14 * _cheer;
    hat = max(0.0, sin(time * 8 - 0.7)) * 16 * _cheer;
    twirl = sin(time * 7) * 0.05 * _think;

    _nextBlink -= dt;
    if (_nextBlink < -0.16) _nextBlink = 1.8 + _rnd.nextDouble() * 3.2;
    lid = _nextBlink < 0 ? max(0.08, (1 - sin(-_nextBlink / 0.16 * pi))) : 1;
    notifyListeners();
  }
}

class _MascotPainter extends CustomPainter {
  final _Figure f;
  _MascotPainter(this.f) : super(repaint: f);

  static const _ink = Color(0xFF49372C), _skin = Color(0xFFE8D4AA), _gold = Color(0xFFC49A45), _wood = Color(0xFF98734E),
      _eye = Color(0xFFFFF8E8), _cloth = Color(0xFFFFF3DC), _green = Color(0xFF80FF80), _red = Color(0xFFA83C39),
      _lips = Color(0xFF790000), _teeth = Color(0xFFFFF3DC);

  // Outlines traced from the drawing.
  static final Path _head = _trace(const [324, 178, 317, 174, 268, 176, 250, 183, 221, 201, 210, 224, 196, 254, 190, 280, 183, 313, 176, 346, 173, 370, 173, 392, 243, 402, 301, 402, 366, 390, 368, 364, 369, 323, 361, 265, 348, 220, 335, 194]);
  static final Path _base = _trace(const [109, 461, 393, 461, 389, 424, 383, 414, 368, 400, 356, 394, 301, 398, 218, 396, 170, 389, 157, 389, 142, 395, 130, 402, 117, 421, 111, 436]);
  static final Path _hatTop = _trace(const [250, 117, 262, 105, 284, 87, 299, 71, 314, 83, 327, 98, 338, 117]);
  static final Path _hatLow = _trace(const [249, 118, 253, 131, 263, 149, 268, 175, 318, 174, 332, 146, 339, 117]);
  static final Path _mustache = _trace(const [349, 295, 344, 284, 336, 277, 325, 271, 305, 271, 281, 287, 254, 272, 233, 272, 221, 281, 212, 290, 210, 306, 223, 316, 236, 312, 254, 303, 283, 297, 307, 302, 325, 312, 336, 315, 347, 308]);
  static final Path _collar = _trace(const [172, 378, 187, 381, 243, 393, 301, 394, 335, 387, 364, 376, 361, 397, 341, 403, 301, 408, 218, 407, 189, 403, 173, 394]);
  static final Path _tag = _trace(const [267, 407, 285, 407, 285, 398, 271, 398]);
  static final Path _wire = _line(const [122, 415, 145, 428, 190, 433, 265, 432, 330, 428, 372, 427, 384, 424]);
  static final Path _smirk = _line(const [241, 326, 256, 327, 288, 334, 304, 334, 313, 323]);
  static final Path _handL = _trace(const [62, 163, 62, 167, 65, 172, 65, 177, 60, 172, 55, 172, 55, 176, 62, 184, 64, 191, 74, 197, 82, 195, 88, 189, 89, 184, 87, 179, 92, 174, 93, 166, 89, 166, 84, 175, 82, 173, 79, 161, 75, 161, 76, 172, 71, 173, 67, 163]);
  static final Path _handR = _trace(const [469, 380, 463, 384, 460, 395, 463, 403, 470, 409, 471, 417, 475, 417, 475, 407, 479, 410, 484, 410, 484, 406, 477, 400, 479, 398, 488, 400, 487, 395, 480, 394, 479, 388, 486, 387, 487, 382, 476, 384]);

  static List<Offset> _pts(List<num> v) => [for (var i = 0; i < v.length; i += 2) Offset(v[i].toDouble(), v[i + 1].toDouble())];

  /// Closed outline: rounded through gentle bends, sharp at real corners.
  static Path _trace(List<num> v) {
    final p = _pts(v), n = p.length;
    Offset tangent(int i) {
      final a = p[i] - p[(i + n - 1) % n], b = p[(i + 1) % n] - p[i];
      final turn = atan2(a.dx * b.dy - a.dy * b.dx, a.dx * b.dx + a.dy * b.dy).abs();
      return turn > 0.95 ? Offset.zero : (a / a.distance + b / b.distance) / 2;
    }

    final path = Path()..moveTo(p[0].dx, p[0].dy);
    for (var i = 0; i < n; i++) {
      final a = p[i], b = p[(i + 1) % n], d = (b - a).distance / 3;
      final c1 = a + tangent(i) * d, c2 = b - tangent((i + 1) % n) * d;
      path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, b.dx, b.dy);
    }
    return path..close();
  }

  static Path _line(List<num> v) => _spline(_pts(v));

  static Path _spline(List<Offset> p) {
    final path = Path()..moveTo(p[0].dx, p[0].dy);
    for (var i = 0; i + 1 < p.length; i++) {
      final before = p[max(0, i - 1)], after = p[min(p.length - 1, i + 2)];
      final c1 = p[i] + (p[i + 1] - before) / 6, c2 = p[i + 1] - (after - p[i]) / 6;
      path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, p[i + 1].dx, p[i + 1].dy);
    }
    return path;
  }

  static Paint _fill(Color c) => Paint()..color = c;
  static Paint _stroke(Color c, double w) => Paint()
    ..color = c
    ..strokeWidth = w
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  static void _shape(Canvas c, Path p, Color fill, {double line = 4.5}) {
    c.drawPath(p, _fill(fill));
    c.drawPath(p, _stroke(_ink, line));
  }

  void _arm(Canvas c, List<Offset> arm, List<Offset> rest, Path hand) {
    c.drawPath(_spline(arm), _stroke(_ink, 5.5));
    final turn = (arm[3] - arm[2]).direction - (rest[3] - rest[2]).direction;
    c.save();
    c.translate(arm[3].dx, arm[3].dy);
    c.rotate(turn);
    c.translate(-rest[3].dx, -rest[3].dy);
    c.drawPath(hand, _fill(_green));
    c.restore();
  }

  void _oval(Canvas c, double x, double y, double rx, double ry, Paint p) =>
      c.drawOval(Rect.fromCenter(center: Offset(x, y), width: rx * 2, height: ry * 2), p);

  void _eyeAt(Canvas c, double x, double y, Offset pupil, Offset glint) {
    c.save();
    c.translate(x, y);
    c.scale(1, f.lid);
    c.translate(-x, -y);
    _oval(c, x, y, 14.5, 28, _fill(_eye));
    final shift = Offset(f.look.dx * 7, f.look.dy * 15);
    _oval(c, pupil.dx + shift.dx, pupil.dy + shift.dy, 6.5, 8, _fill(_ink));
    _oval(c, glint.dx + shift.dx, glint.dy + shift.dy, 2, 3, _fill(_eye));
    _oval(c, x, y, 14.5, 28, _stroke(_ink, 1.5));
    c.restore();
  }

  void _brow(Canvas c, List<num> v, double inner) {
    c.save();
    c.translate(0, -f.pose.brow - f.talk * 2);
    final p = _pts(v);
    final ends = [for (var i = 0; i < p.length; i++) p[i] - Offset(0, f.pose.browTilt * (inner > 0 ? i / 3 : 1 - i / 3))];
    c.drawPath(_spline(ends), _stroke(_ink, 4));
    c.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 512);
    canvas.translate(0, 14 - f.lift);           // centres him, and leaves headroom for the jump

    // base, with the wire that runs across it from arm to arm
    _shape(canvas, _base, _skin);
    canvas.drawPath(_wire, _stroke(_ink, 4.5));
    _arm(canvas, f.pose.left, _restL, _handL);

    // head
    canvas.save();
    canvas.translate(270, 400);
    canvas.rotate(f.pose.tilt + f.breath * 0.006);
    canvas.scale(1 - f.breath * 0.004, 1 + f.breath * 0.008);
    canvas.translate(-270, -400);

    canvas.save();
    canvas.translate(0, -f.hat);
    _shape(canvas, _hatLow, _wood);
    canvas.drawLine(const Offset(255, 122), const Offset(315, 171), _stroke(_gold, 4.5));
    canvas.drawLine(const Offset(333, 122), const Offset(272, 171), _stroke(_gold, 4.5));
    canvas.drawPath(_hatLow, _stroke(_ink, 4));
    _shape(canvas, _hatTop, _skin, line: 4);
    canvas.drawLine(const Offset(271, 84), const Offset(339, 83), _stroke(_ink, 3));
    _oval(canvas, 299.5, 101.5, 12.5, 9.5, _fill(_red));
    _oval(canvas, 299.5, 101.5, 12.5, 9.5, _stroke(_gold, 2.5));
    canvas.restore();

    _shape(canvas, _head, _skin);
    _eyeAt(canvas, 268, 221, const Offset(270.5, 228), const Offset(272.5, 226));
    _eyeAt(canvas, 309, 223, const Offset(305.5, 230), const Offset(304, 232));
    _brow(canvas, const [253, 194, 262, 189, 273, 189, 279, 192], 1);
    _brow(canvas, const [295, 189, 300, 184, 310, 183, 316, 187], -1);

    // mouth: the drawn smirk opens into an oval when he talks or cheers
    final open = max(f.pose.mouth, f.talk);
    if (open > 0.12) {
      final r = Rect.fromCenter(center: Offset(279, 328 + open * 9), width: 38 + open * 14, height: 8 + open * 30);
      canvas.drawOval(r, _fill(_teeth));
      canvas.drawOval(r, _stroke(_lips, 4.5));
    } else {
      canvas.drawPath(_smirk, _stroke(_wood, 4.5));
    }

    canvas.save();
    canvas.translate(281, 290 - f.talk * 4);
    canvas.rotate(f.twirl + f.talk * 0.03);
    canvas.translate(-281, -290);
    _shape(canvas, _mustache, _gold, line: 4);
    canvas.restore();
    canvas.restore();

    _shape(canvas, _collar, _cloth, line: 4);
    canvas.drawPath(_tag, _fill(_green));
    canvas.drawPath(_tag, _stroke(_ink, 3));
    _arm(canvas, f.pose.right, _restR, _handR);   // last, so he can reach his mustache
    canvas.restore();
  }

  @override
  bool shouldRepaint(_MascotPainter old) => old.f != f;
}
