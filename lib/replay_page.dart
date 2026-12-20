import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_chess_board/flutter_chess_board.dart' as cb;
import 'package:zugclient/zug_chat.dart';
import 'bingo_butt.dart';
import 'bingo_game.dart';
import 'bingo_model.dart';
import 'bingo_pgn.dart';
import 'bingo_widget.dart';
import 'dialogs.dart';
import 'main.dart';
import 'game_layout.dart';
import 'gif_export.dart';
import 'move_list.dart';

/// Steps through an archived BingoChess game: board, both cards and clocks at every ply.
class ReplayPage extends StatefulWidget {
  final BingoModel model;
  const ReplayPage(this.model, {super.key});

  @override
  State<ReplayPage> createState() => _ReplayPageState();
}

class _ReplayPageState extends State<ReplayPage> {
  final cb.ChessBoardController _board = cb.ChessBoardController();
  BingoReplay? _shown;               // the replay _index belongs to
  int _index = 0;                    // frame: 0 = before move 1, n = after ply n
  bool _flipped = false;

  BingoReplay? get replay => widget.model.replay;

  @override
  void initState() {
    super.initState();
    widget.model.addListener(_onModel);
  }

  void _onModel() { if (mounted) setState(() {}); }

  @override
  void dispose() {
    widget.model.removeListener(_onModel);
    _board.dispose();
    super.dispose();
  }

  void _goto(int i) {
    final r = replay;
    if (r == null) return;
    setState(() => _index = i.clamp(0, r.frames.length - 1));
    _board.loadFen(r.frames[_index].fen);
  }

  @override
  Widget build(BuildContext context) {
    final r = replay;
    if (r == null) return const Center(child: Text('No game loaded'));
    if (!identical(r, _shown)) {     // a new game was opened: start from the final position
      _shown = r;
      _index = r.frames.length - 1;
      _flipped = widget.model.replayFlipped;
      final fen = r.frames[_index].fen;
      WidgetsBinding.instance.addPostFrameCallback((_) { if (mounted) _board.loadFen(fen); });   // not during build
    }
    final frame = r.frames[_index];
    final bottomWhite = !_flipped;

    Widget playerBar(bool white) => Container(
          height: 32,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(children: [
            Text(white ? '○ ${r.white} ${r.tags['WhiteElo'] ?? ''}' : '● ${r.black} ${r.tags['BlackElo'] ?? ''}',
                style: const TextStyle(color: BingoTheme.text, fontWeight: FontWeight.w600)),
            const Spacer(),
            Text(frame.clocks[white ? 'w' : 'b'] ?? '',
                style: const TextStyle(color: BingoTheme.textDim, fontFeatures: [FontFeature.tabularFigures()])),
          ]),
        );

    Widget navButton(IconData icon, VoidCallback onTap, String tip) => IconButton(
          tooltip: tip,
          icon: Icon(icon, color: BingoTheme.text),
          onPressed: onTap,
        );

    Widget card(String side, String name, double width) {
      final squares = frame.cards[side];
      if (squares == null || squares.isEmpty) return const SizedBox();
      return BingoBoardWidget(BingoCard(null, squares, BingoReplay.dimOf(squares), title: name), size: width);
    }

    final layout = GameLayout(
      board: (size) => SizedBox(
        width: size,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          playerBar(!bottomWhite),
          cb.ChessBoard(
            controller: _board,
            size: size,
            boardOrientation: bottomWhite ? cb.PlayerColor.white : cb.PlayerColor.black,
            lightSquare: BingoTheme.boardLight,
            darkSquare: BingoTheme.boardDark,
            boardColor: cb.BoardColor.green,
            blackPieceColor: Colors.white,
            onMove: (from, to, prom) => _board.loadFen(frame.fen),     // view only: put the piece back
            onSquareSelect: (sqr, selected) {},
          ),
          playerBar(bottomWhite),
        ]),
      ),
      // the bottom player's card is the main one, as in a live game
      primaryCard: frame.cards[bottomWhite ? 'w' : 'b'] == null
          ? null
          : (w) => card(bottomWhite ? 'w' : 'b', bottomWhite ? r.white : r.black, w),
      secondaryCard: frame.cards[bottomWhite ? 'b' : 'w'] == null
          ? null
          : (w) => card(bottomWhite ? 'b' : 'w', bottomWhite ? r.black : r.white, w),
      secondaryLabel: bottomWhite ? 'Black' : 'White',
      moves: (w, h) => MoveListWidget(r.moves, width: w, height: h,
          selected: _index == 0 ? null : _index - 1, onTap: (ply) => _goto(ply + 1)),
      controls: (w) => Column(mainAxisSize: MainAxisSize.min, children: [
        Wrap(alignment: WrapAlignment.center, children: [
          navButton(Icons.first_page, () => _goto(0), 'Start'),
          navButton(Icons.chevron_left, () => _goto(_index - 1), 'Back (←)'),
          navButton(Icons.chevron_right, () => _goto(_index + 1), 'Forward (→)'),
          navButton(Icons.last_page, () => _goto(r.frames.length - 1), 'End'),
          const SizedBox(width: 12),
          navButton(Icons.swap_vert, () => setState(() => _flipped = !_flipped), 'Flip board'),
          navButton(Icons.movie_creation_outlined,
              () => showGifExport(context, widget.model, r, bottomWhite: bottomWhite), 'Export GIF'),
          navButton(Icons.copy, () {
            Clipboard.setData(ClipboardData(text: r.pgn));
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('PGN copied')));
          }, 'Copy PGN'),
        ]),
        if (r.error != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(r.error!, style: const TextStyle(color: Color(0xFFE0605A), fontSize: 12)),
          ),
        const SizedBox(height: 8),
        RematchPanel(widget.model),
      ]),
      //chat: ZugChat(widget.model)
    );

    final header = Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Row(children: [
        widget.model.postgame
            ? BingoButton('Lobby', icon: Icons.arrow_back, width: 160, height: 40,
            onTap: widget.model.leavePostgame)
            : BingoButton('My Games', icon: Icons.arrow_back, width: 160, height: 40,
            onTap: () => widget.model.gotoPage(BingoPage.games)),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            '${r.white} vs ${r.black}   ${r.result}   ${r.tags['Termination'] ?? ''}',
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: BingoTheme.textDim),
          ),
        ),
      ]),
    );

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowLeft): () => _goto(_index - 1),
        const SingleActivator(LogicalKeyboardKey.arrowRight): () => _goto(_index + 1),
        const SingleActivator(LogicalKeyboardKey.home): () => _goto(0),
        const SingleActivator(LogicalKeyboardKey.end): () => _goto(r.frames.length - 1),
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          backgroundColor: BingoTheme.bg,
          body: SafeArea(
            child: Column(children: [
              header,
              Expanded(child: layout),
            ]),
          ),
        ),
      ),
    );
  }
}
