import 'package:bingochess_client/chess_widget.dart';
import 'package:flutter/material.dart';
import 'package:zugclient/zug_user.dart';
import 'bingo_butt.dart';
import 'bingo_fields.dart';
import 'bingo_game.dart';
import 'bingo_hints.dart';
import 'bingo_model.dart';
import 'bingo_widget.dart';
import 'game_layout.dart';
import 'move_list.dart';
import 'update_check.dart';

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

    final hintSideNow = otherCards.isEmpty ? HintSide.mine : hintSide;

    return GameLayout(
      board: (size) => ChessBoardWidget(widget.model, size,
          infoHeight: size < 420 ? 30 : 36, hintType: mode, hintSide: hintSideNow),
      primaryCard: myCard == null ? null : (w) => BingoBoardWidget(myCard, size: w, scored: scoredBy(myCard)),
      secondaryCard: otherCards.isEmpty
          ? null
          : (w) => Column(mainAxisSize: MainAxisSize.min, children: [
                for (final other in otherCards) ...[
                  if (other != otherCards.first) const SizedBox(height: 12),
                  BingoBoardWidget(other, size: w, compact: true, scored: scoredBy(other)),
                ],
              ]),
      moves: (w, h) => MoveListWidget(game.moves, width: w, height: h),
      controls: (w) => Column(mainAxisSize: MainAxisSize.min, children: [
        UpdateBanner(widget.model.updates, compact: true),
        Wrap(
          spacing: 10,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            BingoButton('Resign', width: 110, height: 38, onTap: () => widget.model.areaCmd(GameMsg.resign)),
            HintModeSelector(value: mode, onChanged: (m) => setState(() => mode = m)),
            if (mode != HintType.noHints && otherCards.isNotEmpty)
              HintSideSelector(value: hintSide, onChanged: (hs) => setState(() => hintSide = hs)),
          ],
        ),
        RematchPanel(widget.model)
      ]),
    );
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

class RematchPanel extends StatelessWidget {
  final BingoModel model;
  const RematchPanel(this.model, {super.key});

  @override
  Widget build(BuildContext context) {
    final offer = model.rematch;
    if (offer == null) return const SizedBox.shrink();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          StreamBuilder(                                   // ticks the countdown once a second
            stream: Stream.periodic(const Duration(seconds: 1)),
            builder: (_, __) => Text("Rematch? (${offer.secondsLeft}s)"),
          ),
          const SizedBox(width: 12),
          FilledButton(onPressed: () => model.answerRematch(true), child: const Text("Rematch")),
          const SizedBox(width: 8),
          OutlinedButton(onPressed: () => model.answerRematch(false), child: const Text("Leave")),
        ]),
      ),
    );
  }
}
