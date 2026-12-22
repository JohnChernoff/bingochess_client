import 'dart:async';
import 'dart:math';
import 'package:chess/chess.dart' as ch;
import 'package:flutter/material.dart';
import 'package:flutter_chess_board/flutter_chess_board.dart' as cb;
import 'bingo_butt.dart';
import 'bingo_game.dart';
import 'bingo_widget.dart';
import 'mascot.dart';

enum TutorialSound { move, tick, wrong, bingo, victory }

/// One move of the scripted game: what the player must do, and what the bot answers.
class TutorialStep {
  final String from, to;
  final int cell;               // the card square this move ticks (index, row by row)
  final String say;             // the mascot, before the move
  final String wrongPiece;      // the mascot, if some other piece goes to the right square
  final String? replyFrom, replyTo;
  const TutorialStep(this.from, this.to, this.cell, this.say, this.wrongPiece, [this.replyFrom, this.replyTo]);
}

/// The whole tutorial game: 1.e4 c5 2.Bc4 d6 3.Nc3 Nf6 4.Nb5 a6 5.Nxd6+, which completes a line,
/// and the queen it earns lands on b5, the square the knight just left: checkmate.
/// test/tutorial_test.dart checks that every move is legal, ticks its square, and ends in mate.
class TutorialScript {
  static const reward = 'Q';

  static const steps = [
    TutorialStep('e2', 'e4', 5,
        'Every square on your card is a square on the board. Land there and you tick it off. '
            "Start with e4: push your king's pawn.",
        'Right square!', 'c7', 'c5'),
    TutorialStep('f1', 'c4', 6,
        'Ticked! Now, some squares are fussy. This one shows a bishop, so only a bishop landing on c4 will do.',
        'Right square, wrong piece! That one has a bishop on it, so it wants a bishop.', 'd7', 'd6'),
    TutorialStep('b1', 'c3', 7,
        'You want five in a row: across, down or diagonal. Next in line is a knight on c3.',
        'Right square, wrong piece! That one has a knight on it, so it wants a knight.', 'g8', 'f6'),
    TutorialStep('c3', 'b5', 8,
        'Three down, two to go. No piece on this one, so anybody can tick it. Hop your knight over to b5.',
        'That would tick it too! But trust me, we want the knight there.', 'a7', 'a6'),
    TutorialStep('b5', 'd6', 9,
        'See the tiny gold queen on d6? Finish your line there and she is yours. '
            'Captures count, so take that pawn with your knight!',
        'Right square, wrong piece!'),
  ];

  // Our row is the second one. The rest is filler that none of the five moves touches.
  static const _cells = [
    'g3:R', 'Rd1:N', 'a4:B', 'Nf5:R', 'h3:Q',
    'e4:N', 'Bc4:R', 'Nc3:B', 'b5:N', 'd6:$reward',
    'd4:B', 'Qg4:R', 'Kf1:N', 'Re1:B', 'c5:R',
    'f3:Q', 'b4:N', 'Be3:B', 'g5:R', 'Qd2:N',
    'Nd5:B', 'a3:R', 'e5:N', 'Rb1:B', 'f4:R',
  ];

  static BingoCard card(int ticked) => BingoCard(null, [
        for (var i = 0; i < _cells.length; i++) _square(_cells[i], steps.take(ticked).any((s) => s.cell == i)),
      ], 5, title: 'Your card');

  static BingoSquare _square(String code, bool checked) {
    final [where, prize] = code.split(':');
    final split = where.length - 2;
    return BingoSquare(where.substring(split), where.substring(0, split), checked ? 1 : 0, reward: prize);
  }

  /// [fen] with White's bonus piece standing on [square]; Black is still to move, as on the server.
  static String withBonus(String fen, String square) {
    final g = ch.Chess.fromFEN(fen);
    g.put(ch.Piece(ch.Chess.PIECE_TYPES[reward.toLowerCase()]!, ch.Color.WHITE), square);
    return ch.Chess.fromFEN(g.fen).fen;
  }
}

enum _Stage { intro, playing, bingo, mate }

/// A five-move game against a scripted opponent, talked through by the mascot. Needs no server.
class TutorialPage extends StatefulWidget {
  final VoidCallback onExit;
  final void Function(TutorialSound)? onSound;
  const TutorialPage({super.key, required this.onExit, this.onSound});

  @override
  State<TutorialPage> createState() => _TutorialPageState();
}

class _TutorialPageState extends State<TutorialPage> with TickerProviderStateMixin {
  final _root = GlobalKey(), _boardKey = GlobalKey(), _cardKey = GlobalKey();
  final _shown = cb.ChessBoardController();          // what the board displays; the real game is [_game]
  ch.Chess _game = ch.Chess();
  late final _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));
  late final _party = AnimationController(vsync: this, duration: const Duration(milliseconds: 3200));

  _Stage _stage = _Stage.intro;
  int _step = 0, _ticked = 0;
  bool _busy = false, _showArrow = false;
  String _text = '';
  MascotMood _mood = MascotMood.wave;
  bool _talking = false;
  Offset _pressed = Offset.zero;
  String? _selected;                                 // tap-to-move
  _Flight? _flight;                                  // the piece sliding across the board
  _Prize? _prize;                                    // the bonus piece on its way from card to board
  (String, String)? _lastMove;
  Timer? _hush, _nudge;
  int _run = 0;                                      // bumped by restart and dispose, so old sequences stop

  TutorialStep get _now => TutorialScript.steps[_step];
  bool get _yourTurn => _stage == _Stage.playing && !_busy;

  @override
  void initState() {
    super.initState();
    _restart(first: true);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _pulse.stop();
      _pulse.value = 0.5;
    } else if (!_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _run++;
    _hush?.cancel();
    _nudge?.cancel();
    _pulse.dispose();
    _party.dispose();
    _shown.dispose();
    super.dispose();
  }

  // ---- the script ----------------------------------------------------------------------------

  void _restart({bool first = false}) {
    _run++;
    _nudge?.cancel();
    _party.reset();
    _game = ch.Chess();
    _shown.loadFen(_game.fen);
    _stage = _Stage.intro;
    _step = _ticked = 0;
    _busy = _showArrow = false;
    _selected = _lastMove = _flight = _prize = null;
    _say("Bonjour! I'm $mascotName. Bingo Chess is a normal game of chess, except you are also holding a bingo card. "
        'Let me show you how to win in five moves.', MascotMood.wave);
    if (!first) setState(() {});
  }

  void _say(String text, MascotMood mood) {
    _text = text;
    _mood = mood;
    _talking = true;
    _hush?.cancel();
    _hush = Timer(Duration(milliseconds: min(5000, 500 + text.length * 32)), () {
      if (mounted) setState(() => _talking = false);
    });
  }

  void _beginStep(int step) {
    setState(() {
      _stage = _Stage.playing;
      _step = step;
      _busy = false;
      _showArrow = step == 0;                        // the first move is shown outright
      _say(_now.say, MascotMood.point);
    });
    _nudge?.cancel();
    _nudge = Timer(const Duration(seconds: 12), () {
      if (mounted && _yourTurn) setState(() => _showArrow = true);
    });
  }

  /// The board only calls this for legal moves, which it has already played on [_shown].
  void _onDrag(String from, String to, String? promotion) => _attempt(from, to, dragged: true);

  void _attempt(String from, String to, {bool dragged = false}) {
    if (!_yourTurn) return;
    if (from == _now.from && to == _now.to) {
      _play(dragged);
      return;
    }
    _shown.loadFen(_game.fen);
    widget.onSound?.call(TutorialSound.wrong);
    setState(() {
      _selected = null;
      _showArrow = true;
      _say(to == _now.to ? _now.wrongPiece : 'A fine chess move, but it is not the one we need. Follow the arrow to ${_now.to}.',
          MascotMood.oops);
    });
  }

  void _onTap(String square) {
    if (!_yourTurn) return;
    final piece = _game.get(square);
    if (piece?.color == ch.Color.WHITE) {
      setState(() => _selected = square == _selected ? null : square);
    } else if (_selected != null) {
      if (_legalFrom(_selected!).contains(square)) {
        _attempt(_selected!, square);
      } else {
        setState(() => _selected = null);
      }
    }
  }

  Set<String> _legalFrom(String square) => {
        for (final m in _game.moves({'square': square, 'verbose': true})) (m as Map)['to'] as String,
      };

  Future<void> _play(bool dragged) async {
    final run = _run, step = _now;
    Future<bool> wait(int ms) async {
      await Future.delayed(Duration(milliseconds: ms));
      return mounted && run == _run;
    }

    _nudge?.cancel();
    setState(() {
      _busy = true;
      _showArrow = false;
      _selected = null;
    });
    if (!await _move(step.from, step.to, slide: !dragged, run: run)) return;

    widget.onSound?.call(TutorialSound.tick);
    final last = _step == TutorialScript.steps.length - 1;
    setState(() {
      _ticked = _step + 1;
      if (!last) _say(const ['One down!', 'Two down!', 'Three!', 'Four! Just one more...'][_step], MascotMood.cheer);
      if (last) {
        _stage = _Stage.bingo;
        _say('BINGO! Five in a row! Your queen arrives on the square your knight just left...', MascotMood.cheer);
        widget.onSound?.call(TutorialSound.bingo);
      }
    });
    if (last) {
      _finale(step, wait);
      return;
    }

    if (!await wait(900)) return;
    setState(() => _mood = MascotMood.think);
    if (!await wait(700)) return;
    if (!await _move(step.replyFrom!, step.replyTo!, slide: true, run: run)) return;
    if (!await wait(350)) return;
    _beginStep(_step + 1);
  }

  Future<void> _finale(TutorialStep step, Future<bool> Function(int) wait) async {
    if (!await wait(2100)) return;
    final from = _rectOf(_cardKey, (box) => _cellRect(box.width, box.height, step.cell));
    final to = _rectOf(_boardKey, (box) => _squareRect(step.from, box.width));
    if (from != null && to != null) {
      setState(() => _prize = _Prize(from, to));
      if (!await wait(_Prize.time.inMilliseconds)) return;
    }
    _game = ch.Chess.fromFEN(TutorialScript.withBonus(_game.fen, step.from));
    _shown.loadFen(_game.fen);
    widget.onSound?.call(TutorialSound.victory);
    if (mounted && !MediaQuery.disableAnimationsOf(context)) _party.forward(from: 0);
    setState(() {
      _prize = null;
      _stage = _Stage.mate;
      _say('Checkmate! Knight and queen both give check, and the king is stuck. A knight always guards the square it '
          'just left, so your prize arrived protected. Now try it on a real opponent!', MascotMood.cheer);
    });
    if (!await wait(4200)) return;
    setState(() => _mood = MascotMood.wave);
  }

  /// Plays a move in the real game and shows it, sliding the piece unless the player already dragged it there.
  Future<bool> _move(String from, String to, {required bool slide, required int run}) async {
    final piece = _game.get(from)!;
    if (slide && !MediaQuery.disableAnimationsOf(context)) {
      final without = ch.Chess.fromFEN(_game.fen)..remove(from);
      _shown.loadFen(without.fen);
      setState(() => _flight = _Flight(piece, from, to));
      await Future.delayed(_Flight.time);
      if (!mounted || run != _run) return false;
    }
    _game.move({'from': from, 'to': to});
    _shown.loadFen(_game.fen);
    widget.onSound?.call(TutorialSound.move);
    setState(() {
      _flight = null;
      _lastMove = (from, to);
    });
    return true;
  }

  // ---- geometry ------------------------------------------------------------------------------

  static Rect _squareRect(String sq, double board) {
    final cell = board / 8;
    return Rect.fromLTWH((sq.codeUnitAt(0) - 97) * cell, (8 - int.parse(sq[1])) * cell, cell, cell);
  }

  /// Where BingoBoardWidget draws a card square: a 5x5 grid of 6 px gaps against the bottom of a 13 px inset.
  static Rect _cellRect(double w, double h, int i) {
    const inset = 13.0, gap = 6.0;
    final cell = (w - 2 * inset - 4 * gap) / 5, top = h - inset - (w - 2 * inset);
    return Rect.fromLTWH(inset + (i % 5) * (cell + gap), top + (i ~/ 5) * (cell + gap), cell, cell);
  }

  Rect? _rectOf(GlobalKey key, Rect Function(Size) part) {
    final box = key.currentContext?.findRenderObject() as RenderBox?;
    final root = _root.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || root == null) return null;
    final r = part(box.size);
    return r.shift(box.localToGlobal(Offset.zero, ancestor: root));
  }

  // ---- widgets -------------------------------------------------------------------------------

  Widget _pieceImage(ch.Piece p) => cb.ChessBoard.getPieceImage('leipzig', p.type, p.color);

  Widget _board(double size) {
    final target = _yourTurn ? _now.to : null;
    final mated = _stage == _Stage.mate;
    return SizedBox(
      key: _boardKey,
      width: size,
      height: size,
      child: Stack(clipBehavior: Clip.none, children: [
        Listener(                                      // not a GestureDetector: the board has its own, which would win
          onPointerDown: (d) => _pressed = d.localPosition,
          onPointerUp: (d) {
            if ((d.localPosition - _pressed).distance > 10) return;      // that was a drag
            final f = (d.localPosition.dx / size * 8).floor().clamp(0, 7), r = 7 - (d.localPosition.dy / size * 8).floor().clamp(0, 7);
            _onTap('${String.fromCharCode(97 + f)}${r + 1}');
          },
          child: cb.ChessBoard(
            lightSquare: BingoTheme.boardLight,
            darkSquare: BingoTheme.boardDark,
            controller: _shown,
            size: size,
            boardColor: cb.BoardColor.green,
            blackPieceColor: Colors.white,
            enableUserMoves: _yourTurn,
            onMove: _onDrag,
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _pulse,
              builder: (_, __) => CustomPaint(
                painter: _BoardMarks(
                  pulse: _pulse.value,
                  target: target,
                  selected: _selected,
                  dots: _selected == null ? const {} : _legalFrom(_selected!),
                  last: _lastMove,
                  arrows: mated
                      ? const [('b5', 'e8'), ('d6', 'e8')]
                      : [if (_showArrow && _yourTurn) (_now.from, _now.to)],
                  mated: mated ? 'e8' : null,
                ),
              ),
            ),
          ),
        ),
        if (_flight case final f?)
          TweenAnimationBuilder<double>(
            key: ValueKey('${f.from}${f.to}'),
            tween: Tween(begin: 0, end: 1),
            duration: _Flight.time,
            curve: Curves.easeInOutCubic,
            builder: (_, t, child) =>
                Positioned.fromRect(rect: Rect.lerp(_squareRect(f.from, size), _squareRect(f.to, size), t)!, child: child!),
            child: IgnorePointer(child: _pieceImage(f.piece)),
          ),
      ]),
    );
  }

  Widget _card(double size) {
    final target = _yourTurn ? _now.cell : null;
    return SizedBox(
      key: _cardKey,
      width: size,
      child: Stack(children: [
        BingoBoardWidget(TutorialScript.card(_ticked), size: size, onTurn: _yourTurn),
        if (target != null)
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _pulse,
                builder: (_, __) => CustomPaint(painter: _CellGlow(target, _pulse.value)),
              ),
            ),
          ),
      ]),
    );
  }

  Widget _guide(double size) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,                    // a lit backdrop, so his dark arms show up on the dark page
          gradient: RadialGradient(colors: [const Color(0xFF3F8A81), BingoTheme.boardDark.withValues(alpha: 0.55)]),
        ),
        child: Mascot(
          size: size,
          mood: _mood,
          talking: _talking,
          look: switch (_mood) {
            MascotMood.point => const Offset(0.7, 0.1),
            MascotMood.think => const Offset(0.3, -0.6),
            _ => Offset.zero,
          },
        ),
      );

  Widget _speech({double font = 17}) => AnimatedSize(
        duration: const Duration(milliseconds: 180),
        alignment: Alignment.topCenter,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: BingoTheme.text, borderRadius: BorderRadius.circular(14)),
          child: Semantics(
            liveRegion: true,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              layoutBuilder: (current, _) => current ?? const SizedBox(),
              child: Text(_text,
                  key: ValueKey(_text),
                  style: TextStyle(color: const Color(0xFF241B16), fontSize: font, height: 1.35, fontWeight: FontWeight.w500)),
            ),
          ),
        ),
      );

  Widget _buttons({bool small = false}) => switch (_stage) {
        _Stage.intro => BingoButton("Let's play", kind: BingoButtonKind.primary, width: 190, height: 48, onTap: () => _beginStep(0)),
        _Stage.mate => Wrap(spacing: 10, runSpacing: 10, alignment: WrapAlignment.center, children: [
            BingoButton(small ? 'Lobby' : 'To the lobby', kind: BingoButtonKind.primary, width: small ? 118 : 190, height: 48, onTap: widget.onExit),
            BingoButton('Again', width: small ? 110 : 120, height: 48, onTap: () => _restart()),
          ]),
        _ => const SizedBox.shrink(),
      };

  Widget _topBar(bool narrow) => SizedBox(
        height: 48,
        child: Row(children: [
          BingoButton(narrow ? 'Skip' : 'Skip tutorial', width: narrow ? 84 : 190, height: 38, onTap: widget.onExit),
          const Spacer(),
          for (var i = 0; i < TutorialScript.steps.length; i++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              margin: const EdgeInsets.only(left: 8),
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i < _ticked ? BingoTheme.teal : BingoTheme.surfaceHover,
                border: Border.all(color: i <= _ticked ? BingoTheme.teal : BingoTheme.border, width: 1.5),
              ),
            ),
          const SizedBox(width: 10),
          Text('$_ticked of 5', style: const TextStyle(color: BingoTheme.textDim, fontSize: 14)),
        ]),
      );

  Widget _wide(double w, double h) {
    const gap = 24.0;
    final side = (w * 0.25).clamp(250.0, 380.0);
    final board = min(w - 2 * side - 2 * gap, h).clamp(280.0, 900.0);
    return Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      SizedBox(
        width: side,
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            // Bottom-aligned with some height in reserve, so he stays put when the text changes length.
            Container(constraints: const BoxConstraints(minHeight: 150), alignment: Alignment.bottomCenter, child: _speech()),
            CustomPaint(size: const Size(26, 14), painter: _Tail()),
            const SizedBox(height: 4),
            _guide(min(side, h * 0.5)),
            const SizedBox(height: 16),
            _buttons(),
          ]),
        ),
      ),
      const SizedBox(width: gap),
      _board(board),
      const SizedBox(width: gap),
      SizedBox(width: side, child: Center(child: SingleChildScrollView(child: _card(min(side, h - 44))))),
    ]);
  }

  /// Short and wide: a phone on its side, or a small laptop window.
  Widget _medium(double w, double h) {
    final board = max(240.0, min(h, w * 0.52));
    final side = w - board - 16;
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _board(board),
      const SizedBox(width: 16),
      SizedBox(
        width: side,
        height: h,
        child: SingleChildScrollView(
          child: Column(children: [_talkRow(84), const SizedBox(height: 10), _card(min(side, 320))]),
        ),
      ),
    ]);
  }

  /// Phone upright: guide, board and card all in view at once where they fit.
  Widget _narrow(double w, double h) {
    final room = h - 152 - 20;                       // what the talking row and the gaps leave
    final board = min(w, max(270.0, room * 0.54));
    final card = min(w, max(220.0, room - board - 36));
    return SingleChildScrollView(
      child: Column(children: [
        ConstrainedBox(constraints: const BoxConstraints(minHeight: 152), child: _talkRow(112)),
        const SizedBox(height: 10),
        _board(board),
        const SizedBox(height: 10),
        _card(card),
      ]),
    );
  }

  Widget _talkRow(double mascot) => Row(children: [
        _guide(mascot),
        const SizedBox(width: 10),
        Expanded(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            _speech(font: 14.5),
            if (_stage == _Stage.intro || _stage == _Stage.mate) Padding(padding: const EdgeInsets.only(top: 8), child: _buttons(small: true)),
          ]),
        ),
      ]);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BingoTheme.bg,
      body: SafeArea(
        child: Stack(key: _root, children: [
          Positioned.fill(
            child: LayoutBuilder(builder: (context, c) {
              final narrow = c.maxWidth < 700 && c.maxHeight >= c.maxWidth;
              final pad = narrow ? 10.0 : 20.0;
              final w = c.maxWidth - 2 * pad, h = c.maxHeight - 48 - 2 * pad - 8;
              return Padding(
                padding: EdgeInsets.symmetric(horizontal: pad, vertical: narrow ? 6 : 12),
                child: Column(children: [
                  _topBar(narrow),
                  const SizedBox(height: 8),
                  Expanded(child: narrow ? _narrow(w, h) : (w >= 860 && h >= 440 ? _wide(w, h) : _medium(w, h))),
                ]),
              );
            }),
          ),
          if (_prize case final p?)
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: _Prize.time,
              curve: Curves.easeInOutCubic,
              builder: (_, t, child) => Positioned.fromRect(rect: p.at(t), child: child!),
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: [
                    BoxShadow(color: BingoTheme.gold.withValues(alpha: 0.75), blurRadius: 34, spreadRadius: 4),
                  ]),
                  child: _pieceImage(ch.Piece(ch.PieceType.QUEEN, ch.Color.WHITE)),
                ),
              ),
            ),
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(animation: _party, builder: (_, __) => CustomPaint(painter: _Confetti(_party.value))),
            ),
          ),
        ]),
      ),
    );
  }
}

class _Flight {
  static const time = Duration(milliseconds: 420);
  final ch.Piece piece;
  final String from, to;
  const _Flight(this.piece, this.from, this.to);
}

class _Prize {
  static const time = Duration(milliseconds: 1300);
  final Rect from, to;
  const _Prize(this.from, this.to);

  /// Arcs up and over, swelling in the middle of the flight.
  Rect at(double t) {
    final flat = Rect.lerp(from, to, t)!, arc = sin(t * pi);
    final size = flat.width * (1 + arc * 0.7);
    return Rect.fromCenter(center: flat.center - Offset(0, arc * 70), width: size, height: size);
  }
}

/// The little tail that joins the speech bubble to the mascot.
class _Tail extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) => canvas.drawPath(
      Path()
        ..moveTo(0, 0)
        ..lineTo(s.width, 0)
        ..lineTo(s.width * 0.55, s.height)
        ..close(),
      Paint()..color = BingoTheme.text);

  @override
  bool shouldRepaint(_Tail old) => false;
}

/// Pulsing gold frame around the card square to go for.
class _CellGlow extends CustomPainter {
  final int cell;
  final double pulse;
  const _CellGlow(this.cell, this.pulse);

  @override
  void paint(Canvas canvas, Size size) {
    final r = RRect.fromRectAndRadius(
        _TutorialPageState._cellRect(size.width, size.height, cell).inflate(pulse * 2), const Radius.circular(BingoTheme.radius));
    canvas.drawRRect(
        r,
        Paint()
          ..color = BingoTheme.gold.withValues(alpha: 0.35 + pulse * 0.4)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 7
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));
    canvas.drawRRect(
        r,
        Paint()
          ..color = BingoTheme.gold
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5);
  }

  @override
  bool shouldRepaint(_CellGlow old) => old.cell != cell || old.pulse != pulse;
}

/// Everything drawn over the board: coordinates, last move, target square, legal moves, arrows, mated king.
class _BoardMarks extends CustomPainter {
  final double pulse;
  final String? target, selected, mated;
  final Set<String> dots;
  final (String, String)? last;
  final List<(String, String)> arrows;
  const _BoardMarks({required this.pulse, this.target, this.selected, this.mated, required this.dots, this.last, required this.arrows});

  static const _arrow = Color(0xFFF08A24);

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / 8;
    Rect at(String sq) => _TutorialPageState._squareRect(sq, size.width);
    void tint(String sq, Color c) => canvas.drawRect(at(sq), Paint()..color = c);
    void frame(String sq, Color c, double w) => canvas.drawRect(
        at(sq).deflate(w / 2),
        Paint()
          ..color = c
          ..style = PaintingStyle.stroke
          ..strokeWidth = w);

    if (last case (final a, final b)) {
      tint(a, BingoTheme.gold.withValues(alpha: 0.16));
      tint(b, BingoTheme.gold.withValues(alpha: 0.22));
    }
    if (selected case final s?) frame(s, BingoTheme.lime, cell * 0.07);
    for (final d in dots) {
      canvas.drawCircle(at(d).center, cell * 0.13, Paint()..color = const Color(0x77000000));
    }
    if (target case final t?) {
      tint(t, BingoTheme.gold.withValues(alpha: 0.15 + pulse * 0.25));
      frame(t, BingoTheme.gold, cell * (0.06 + pulse * 0.04));
    }
    if (mated case final m?) {
      tint(m, Colors.red.withValues(alpha: 0.35 + pulse * 0.2));
      frame(m, Colors.red, cell * 0.07);
    }
    for (final (a, b) in arrows) {
      final from = at(a).center, to = at(b).center, dir = (to - from) / (to - from).distance, side = Offset(-dir.dy, dir.dx);
      final tip = to - dir * cell * 0.12, neck = tip - dir * cell * 0.38, start = from + dir * cell * 0.3;
      final w = cell * 0.075, head = cell * 0.2;
      Offset p(Offset o, double s) => o + side * s;
      canvas.drawPath(
          Path()..addPolygon([p(start, w), p(neck, w), p(neck, head), tip, p(neck, -head), p(neck, -w), p(start, -w)], true),
          Paint()..color = _arrow.withValues(alpha: 0.85));
    }

    void label(String s, Offset o, bool onDark) {
      final t = TextPainter(
          text: TextSpan(
              text: s,
              style: TextStyle(
                  fontSize: max(9, cell * 0.19),
                  height: 1,
                  fontWeight: FontWeight.w700,
                  color: onDark ? BingoTheme.boardLight : BingoTheme.boardDark)),
          textDirection: TextDirection.ltr)
        ..layout();
      t.paint(canvas, Offset(o.dx - (o.dx > cell / 2 && o.dy > size.height - cell / 2 ? t.width : 0), o.dy - (o.dy > size.height - cell / 2 ? t.height : 0)));
    }

    for (var i = 0; i < 8; i++) {
      label('${8 - i}', Offset(cell * 0.05, i * cell + cell * 0.05), i.isOdd);
      label(String.fromCharCode(97 + i), Offset((i + 1) * cell - cell * 0.05, size.height - cell * 0.05), i.isEven);
    }
  }

  @override
  bool shouldRepaint(_BoardMarks old) => true;
}

class _Confetti extends CustomPainter {
  final double t;
  const _Confetti(this.t);
  static const _colors = [BingoTheme.teal, BingoTheme.gold, BingoTheme.lime, BingoTheme.text, Color(0xFFA83C39)];

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || t >= 1) return;
    final rnd = Random(7);
    for (var i = 0; i < 110; i++) {
      final x = rnd.nextDouble(), delay = rnd.nextDouble() * 0.35, speed = 0.8 + rnd.nextDouble() * 0.7, spin = rnd.nextDouble() * 14;
      final k = (t - delay) / (1 - delay);
      if (k <= 0) continue;
      canvas.save();
      canvas.translate(size.width * x + sin(k * 6 + i) * 22, size.height * (k * speed * 1.15) - 20);
      canvas.rotate(k * spin);
      canvas.drawRect(Rect.fromCenter(center: Offset.zero, width: 9, height: 5 + 5 * cos(k * spin).abs()),
          Paint()..color = _colors[i % _colors.length].withValues(alpha: (1 - t) < 0.2 ? (1 - t) * 5 : 1));
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_Confetti old) => old.t != t;
}
