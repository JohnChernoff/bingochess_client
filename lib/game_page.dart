import 'package:bingochess_client/chess_widget.dart';
import 'package:flutter/material.dart';
import 'package:zugclient/zug_user.dart';
import 'bingo_butt.dart';
import 'bingo_fields.dart';
import 'bingo_game.dart';
import 'bingo_hints.dart';
import 'bingo_model.dart';
import 'bingo_widget.dart';
import 'move_list.dart';

enum HintType {
  noHints,hints,hintsOnly
}

class GamePage extends StatefulWidget {
  final BingoModel model;
  const GamePage(this.model, {super.key});

  @override
  State<StatefulWidget> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage> {
  HintType mode = HintType.noHints;
  HintSide hintSide = HintSide.mine;

  @override
  Widget build(BuildContext context) {
    final BingoGame game = widget.model.currentGame;
    final UniqueName? me = widget.model.userName;
    final myCard = game.getBoardsByUser(me).firstOrNull;
    final otherCards = game.getOtherBoards(me);
    int? scoredBy(BingoCard c) => game.bingMate ? null : game.playerNamed(c.playerName)?.bingos;

    final board = SizedBox(
      width: 500,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 8),
          ChessBoardWidget(widget.model, 500, hintType: mode, hintSide: otherCards.isEmpty ? HintSide.mine : hintSide),
          const SizedBox(height: 8),
          MoveListWidget(game.moves, width: 500, height: 150),
          const SizedBox(height: 8),
          BingoButton('Resign', width: 120, height: 40, onTap: () => widget.model.areaCmd(GameMsg.resign)),
          const SizedBox(height: 8),
          HintModeSelector(value: mode, onChanged: (m) => setState(() => mode = m)),
          const SizedBox(height: 8),
          if (mode != HintType.noHints && otherCards.isNotEmpty) HintSideSelector(value: hintSide, onChanged: (hs) => setState(() => hintSide = hs)),        ],
      ),
    );

    final cards = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (myCard != null) BingoBoardWidget(myCard, size: 360, scored: scoredBy(myCard)),
        for (final other in otherCards) ...[
          const SizedBox(height: 16),
          BingoBoardWidget(other, size: 240, compact: true, scored: scoredBy(other)),
        ],
      ],
    );

    return LayoutBuilder(builder: (context, c) {
      final wide = c.maxWidth > 950;
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Flex(
            direction: wide ? Axis.horizontal : Axis.vertical,
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: wide ? CrossAxisAlignment.start : CrossAxisAlignment.center,
            children: [board, const SizedBox(width: 24, height: 24), cards],
          ),
        ),
      );
    });
  }
}

ButtonStyle _bingoSegStyle() => SegmentedButton.styleFrom(
  backgroundColor: BingoTheme.surface,
  foregroundColor: BingoTheme.textDim,
  selectedBackgroundColor: BingoTheme.teal.withValues(alpha: 0.15),
  selectedForegroundColor: BingoTheme.teal,
  side: const BorderSide(color: BingoTheme.border),
  shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(BingoTheme.radius)),
  textStyle: const TextStyle(fontSize: 13),
);

class HintModeSelector extends StatelessWidget {
  final HintType value;
  final ValueChanged<HintType> onChanged;
  const HintModeSelector(
      {super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<HintType>(
      showSelectedIcon: false,
      style: _bingoSegStyle(),
      segments: const [
        ButtonSegment(
            value: HintType.noHints,
            icon: Icon(Icons.lightbulb_outline, size: 16),
            label: Text('Off')),
        ButtonSegment(
            value: HintType.hints,
            icon: Icon(Icons.lightbulb, size: 16),
            label: Text('Hints')),
        ButtonSegment(
            value: HintType.hintsOnly,
            icon: Icon(Icons.grid_on, size: 16),
            label: Text('Only')),
      ],
      selected: {value},
      onSelectionChanged: (s) => onChanged(s.first),
    );
  }
}

class HintSideSelector extends StatelessWidget {
  final HintSide value;
  final ValueChanged<HintSide> onChanged;
  const HintSideSelector(
      {super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<HintSide>(
      style: _bingoSegStyle(),
      showSelectedIcon: false,
      segments: const [
        ButtonSegment(value: HintSide.mine, label: Text('Mine')),
        ButtonSegment(value: HintSide.both, label: Text('Both')),
        ButtonSegment(value: HintSide.theirs, label: Text('Theirs')),
      ],
      selected: {value},
      onSelectionChanged: (s) => onChanged(s.first),
    );
  }
}
