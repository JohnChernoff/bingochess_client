import 'dart:math';
import 'package:chess/chess.dart' as ch;
import 'bingo_game.dart';

/// The position, cards and clocks after one ply (frame 0 = before the first move).
class ReplayFrame {
  final String fen;
  final Map<String, List<BingoSquare>> cards;   // "w" / "b" -> squares, row by row; a side may be absent
  final Map<String, String?> clocks;            // "w" / "b" -> H:MM:SS
  final String? lastSquare;                     // destination of the move that led here (for highlighting)
  const ReplayFrame(this.fen, this.cards, this.clocks, this.lastSquare);
}

/// A BingoChess PGN, parsed for replay. Reads the extensions written by the server's BingoRecord:
/// [%card w ...] [%tick w e4] [%bingo w N@g1] [%fen ...] [%clk 0:04:58].
class BingoReplay {
  final Map<String, String> tags;
  final List<MoveEntry> moves;
  final List<ReplayFrame> frames;
  final String? error;                          // set if the movetext stopped making sense partway
  final String pgn;
  BingoReplay._(this.tags, this.moves, this.frames, this.error, this.pgn);

  String get white => tags['White'] ?? '?';
  String get black => tags['Black'] ?? '?';
  String get result => tags['Result'] ?? '*';

  static const _startFen = 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1';
  static final _tagRx = RegExp(r'^\[(\w+)\s+"((?:[^"\\]|\\.)*)"\]\s*$');
  static final _cmdRx = RegExp(r'\[%(\w+)\s+([^\]]*)\]');
  static final _tokenRx = RegExp(r'\{[^}]*\}|\S+');
  static final _cellRx = RegExp(r'^([KQRBN]?)([a-h][1-8])(?::([KQRBN]))?$');
  static final _results = {'1-0', '0-1', '1/2-1/2', '*'};

  factory BingoReplay.parse(String pgn) {
    final tags = <String, String>{};
    final movetext = StringBuffer();
    for (final line in pgn.split('\n')) {
      final m = _tagRx.firstMatch(line.trim());
      if (m != null) {
        tags[m.group(1)!] = m.group(2)!.replaceAll(r'\"', '"').replaceAll(r'\\', r'\');
      } else {
        movetext.writeln(line);
      }
    }

    final game = ch.Chess();
    var fen = tags['FEN'] ?? _startFen;
    game.load(fen);
    var cards = <String, List<BingoSquare>>{};
    var clocks = <String, String?>{'w': null, 'b': null};
    final moves = <MoveEntry>[];
    final frames = <ReplayFrame>[];
    String? error;
    bool started = false;            // has the first move been played?
    String? pendingSide;             // side of the ply whose comment we may be reading
    String? lastSquare;
    String? bonus;

    void applyNotes(String comment) {
      for (final c in _cmdRx.allMatches(comment)) {
        final args = c.group(2)!.trim().split(RegExp(r'\s+'));
        switch (c.group(1)) {
          case 'card':
            if (args.length >= 2) cards = {...cards, args[0]: _parseCard(args[1])};
          case 'tick':
            if (args.length >= 2 && cards[args[0]] != null) {
              final sq = args[1].toUpperCase();
              cards = {...cards, args[0]: [
                for (final s in cards[args[0]]!)
                  s.chessSqr == sq ? BingoSquare(s.chessSqr, s.pieceType, s.checked + 1, reward: s.reward) : s
              ]};
            }
          case 'bingo':
            if (args.length >= 2) bonus = args[1];
          case 'fen':
            fen = args.join(' ');
            game.load(fen);
          case 'clk':
            if (pendingSide != null) clocks = {...clocks, pendingSide!: args.first};
        }
      }
    }

    void closePly() {                 // snapshot after a ply and its comment
      if (!started) return;
      if (bonus != null && moves.isNotEmpty) {
        final last = moves.removeLast();
        moves.add(MoveEntry(last.white, last.san, bonus));
      }
      frames.add(ReplayFrame(game.fen, cards, clocks, lastSquare));
      bonus = null;
    }

    for (final tok in _tokenRx.allMatches(movetext.toString()).map((m) => m.group(0)!)) {
      if (error != null) break;
      if (tok.startsWith('{')) {
        applyNotes(tok);
        continue;
      }
      if (RegExp(r'^\d+\.+$').hasMatch(tok) || _results.contains(tok)) continue;
      // a SAN: finish the previous ply, then play this one
      if (!started) {
        frames.add(ReplayFrame(game.fen, cards, clocks, null));   // frame 0: cards dealt, no moves yet
        started = true;
      } else {
        closePly();
      }
      final white = game.turn == ch.Color.WHITE;
      final to = _play(game, tok);
      if (to == null) {
        error = 'Could not play $tok (move ${moves.length ~/ 2 + 1})';
        break;
      }
      pendingSide = white ? 'w' : 'b';
      lastSquare = to;
      moves.add(MoveEntry(white, tok, null));
    }
    if (started) {
      closePly();
    } else {
      frames.add(ReplayFrame(game.fen, cards, clocks, null));
    }
    return BingoReplay._(tags, moves, frames, error, pgn);
  }

  /// Plays a SAN (or UCI fallback) move; returns the destination square, or null if it isn't legal here.
  static String? _play(ch.Chess game, String san) {
    String norm(String s) => s.replaceAll(RegExp(r'[+#!?]'), '');
    final want = norm(san);
    for (final m in game.generate_moves()) {
      final uci = '${m.fromAlgebraic}${m.toAlgebraic}${m.promotion?.name ?? ''}';
      if (norm(game.move_to_san(m)) == want || uci == san.toLowerCase()) {
        game.move(m);
        return m.toAlgebraic;
      }
    }
    return null;
  }

  static List<BingoSquare> _parseCard(String code) {
    final cells = <BingoSquare>[];
    for (final cell in code.split(',')) {
      final m = _cellRx.firstMatch(cell.trim());
      if (m == null) {
        cells.add(BingoSquare('?', '', 0));
      } else {
        cells.add(BingoSquare(m.group(2)!.toUpperCase(), m.group(1)!, 0, reward: m.group(3)));
      }
    }
    return cells;
  }

  static int dimOf(List<BingoSquare> squares) => sqrt(squares.length).round();
}
