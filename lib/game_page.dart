import 'package:bingochess_client/chess_widget.dart';
import 'package:flutter/material.dart';
import 'package:zugclient/zug_user.dart';
import 'bingo_fields.dart';
import 'bingo_game.dart';
import 'bingo_model.dart';
import 'bingo_widget.dart';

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

  void _cycleMode() => setState(() {
    mode = HintType.values[(mode.index + 1) % HintType.values.length];
  });

  IconData get _modeIcon => switch (mode) {
    HintType.noHints => Icons.lightbulb_outline,
    HintType.hints => Icons.lightbulb,
    HintType.hintsOnly => Icons.grid_on,
  };

  @override
  Widget build(BuildContext context) {
    final BingoGame game = widget.model.currentGame;
    final UniqueName? me = widget.model.userName;
    final myCard = game.getBoardsByUser(me).firstOrNull;
    final otherCards = game.getOtherBoards(me);

    final board = SizedBox(
      width: 500,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 8),
          ChessBoardWidget(widget.model, 500, hintType: mode),
          const SizedBox(height: 8),
          ElevatedButton(
            onPressed: () => widget.model.areaCmd(GameMsg.resign),
            child: const Text("resign",style: TextStyle(color: Colors.white70)) //ZugUtils.buttonImg(path: buttPath, 'resign'),
          ),
          IconButton(
            padding: EdgeInsets.zero,
            iconSize: 20,
            color: Colors.white,
            tooltip: 'Hints: ${mode.name}',
            icon: Icon(_modeIcon),
            onPressed: _cycleMode,
          ),
        ],
      ),
    );

    final cards = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (myCard != null) BingoBoardWidget(myCard, size: 360),
        for (final other in otherCards) ...[
          const SizedBox(height: 16),
          BingoBoardWidget(other, size: 240, compact: true),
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
