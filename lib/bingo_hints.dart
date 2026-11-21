import 'package:flutter/material.dart';
import 'package:flutter_chess_board/flutter_chess_board.dart' show PlayerColor;
import 'package:zugclient/zug_user.dart';
import 'bingo_game.dart';

/// What landing on one board square would do for each card.
class SquareHint {
  String? mine, theirs;                          // required piece letter ("" = any piece), null = not on that card
  double mineUrgency = 0, theirsUrgency = 0;     // 0..1: how close the best line through it is to completing
}

enum HintSide { both, mine, theirs }

Map<String, SquareHint> computeHints(BingoGame game, UniqueName? me, {HintSide side = HintSide.both}) {
  final color = game.chessGame?.getUserColor(me);
  final fen = game.fen;
  if (color == null || fen == null || !game.playing) return const {};   // spectators and pregame get nothing
  final owned = _ownedPieces(fen, color);
  final hints = <String, SquareHint>{};

  void collect(BingoCard card, bool forMe) {
    final urgency = lineUrgency(card);
    for (var i = 0; i < card.squares.length; i++) {
      final s = card.squares[i];
      if (s.isChecked || s.chessSqr == '?') continue;          // done, or a blank-style square
      final sq = s.chessSqr.toLowerCase();
      if (!_satisfiable(s.pieceType, sq, owned)) continue;
      final h = hints.putIfAbsent(sq, SquareHint.new);
      if (forMe) { h.mine = s.pieceType; h.mineUrgency = urgency[i]; }
      else { h.theirs = s.pieceType; h.theirsUrgency = urgency[i]; }
    }
  }

  if (side != HintSide.theirs) {
    for (final c in game.getBoardsByUser(me)) {
      collect(c, true);
    }
  }
  if (side != HintSide.mine) {
    for (final c in game.getOtherBoards(me)) {
      collect(c, false);
    }
  }

  return hints;
}

/// 0..1 per square: 1.0 means it's the last unchecked square of some line.
List<double> lineUrgency(BingoCard card) {
  final d = card.dim;
  final u = List.filled(card.squares.length, 0.0);
  if (d < 2 || card.squares.length != d * d) return u;
  final lines = <List<int>>[
    for (var r = 0; r < d; r++) [for (var c = 0; c < d; c++) r * d + c],
    for (var c = 0; c < d; c++) [for (var r = 0; r < d; r++) r * d + c],
    [for (var i = 0; i < d; i++) i * d + i],
    [for (var i = 0; i < d; i++) i * d + (d - 1 - i)],
  ];
  for (final line in lines) {
    final frac = line.where((i) => card.squares[i].isChecked).length / (d - 1);
    for (final i in line) {
      if (!card.squares[i].isChecked && frac > u[i]) u[i] = frac;
    }
  }
  return u;
}

/// square name -> upper-case piece letter, for one side's pieces only.
Map<String, String> _ownedPieces(String fen, PlayerColor color) {
  final out = <String, String>{};
  final rows = fen.split(' ').first.split('/');                 // rank 8 first
  for (var r = 0; r < 8; r++) {
    var file = 0;
    for (final ch in rows[r].split('')) {
      final n = int.tryParse(ch);
      if (n != null) { file += n; continue; }
      if ((ch == ch.toUpperCase()) == (color == PlayerColor.white)) {
        out['${'abcdefgh'[file]}${8 - r}'] = ch.toUpperCase();
      }
      file++;
    }
  }
  return out;
}

bool _satisfiable(String req, String sq, Map<String, String> owned) {
  if (req.isEmpty) return true;                                 // any piece will do
  if (!owned.containsValue(req)) return false;                  // you no longer have that piece type
  if (req != 'B') return true;
  bool dark(String s) => ('abcdefgh'.indexOf(s[0]) + int.parse(s[1])) % 2 == 1;
  return owned.entries.any((e) => e.value == 'B' && dark(e.key) == dark(sq));   // a bishop never changes colour
}

class HintPainter extends CustomPainter {
  final Map<String, SquareHint> hints;
  final PlayerColor orientation;
  const HintPainter(this.hints, this.orientation);

  static const _gold = Color(0xFFFFC857);
  static const _blue = Color(0xFF4DA3FF);
  static const _glyph = {'P': 'I', 'N': 'K', 'B': 'J', 'R': 'L', 'Q': 'M', 'K': 'N'};   // same mapping as BingoSquare

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / 8;
    final white = orientation == PlayerColor.white;
    hints.forEach((sq, h) {
      final file = sq.codeUnitAt(0) - 97, rank = int.parse(sq[1]) - 1;
      final r = Rect.fromLTWH((white ? file : 7 - file) * cell, (white ? 7 - rank : rank) * cell, cell, cell);

      // Piece letter, or a star for "any piece". Mine bottom-left, theirs top-right.
      if (h.mine != null) _glyphAt(canvas, h.mine!, r, _gold, h.mineUrgency, bottomLeft: true);
      if (h.theirs != null) _glyphAt(canvas, h.theirs!, r, _blue, h.theirsUrgency, bottomLeft: false);

      void ring(Color c, double inset) => canvas.drawRect(r.deflate(inset),
          Paint()..style = PaintingStyle.stroke..strokeWidth = 2..color = c.withValues(alpha: .85));
      if (h.mineUrgency >= 1) ring(_gold, 1.5);                  // this square completes a line
      if (h.theirsUrgency >= 1) ring(_blue, h.mineUrgency >= 1 ? 4.5 : 1.5);
    });
  }

  void _glyphAt(Canvas canvas, String piece, Rect r, Color c, double urgency, {required bool bottomLeft}) {
    final color = c.withValues(alpha: .8 + .2 * urgency);        // urgency now only nudges brightness
    final any = piece.isEmpty;
    const icon = Icons.star_rounded;
    final tp = TextPainter(
      text: TextSpan(
        text: any ? String.fromCharCode(icon.codePoint) : (_glyph[piece] ?? piece),
        style: any
            ? TextStyle(fontFamily: icon.fontFamily, package: icon.fontPackage, fontSize: r.width * .26, color: color)
            : TextStyle(fontFamily: 'Chess', fontSize: r.width * .28, color: color),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final d = (tp.width > tp.height ? tp.width : tp.height) + r.width * .10;   // badge diameter
    final pad = r.width * .04;
    final origin = bottomLeft
        ? Offset(r.left + pad, r.bottom - d - pad)
        : Offset(r.right - d - pad, r.top + pad);
    final center = origin + Offset(d / 2, d / 2);

    canvas.drawCircle(center, d / 2, Paint()..color = const Color(0xCC15171E));          // dark badge
    canvas.drawCircle(center, d / 2, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = color.withValues(alpha: .6));                                          // thin colored rim
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(HintPainter old) => true;                   // cheap, and the map is rebuilt every update anyway
}
