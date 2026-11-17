import 'package:bingochess_client/chess_widget.dart';
import 'package:flutter/material.dart';
import 'package:zugclient/zug_user.dart';
import 'bingo_game.dart';
import 'bingo_model.dart';
import 'bingo_widget.dart';

class GamePage extends StatefulWidget {
  final BingoModel model;
  const GamePage(this.model, {super.key});

  @override
  State<StatefulWidget> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage> {
  @override
  Widget build(BuildContext context) {
    final BingoGame game = widget.model.currentGame;
    final UniqueName? me = widget.model.userName;
    final myCard = game.getBoardsByUser(me).firstOrNull;

    final board = ChessBoardWidget(widget.model, 500);
    final bingo = myCard == null ? const SizedBox.shrink() : BingoBoardWidget(myCard, size: 360);

    return LayoutBuilder(builder: (context, c) {
      final wide = c.maxWidth > 950;
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Flex(
            direction: wide ? Axis.horizontal : Axis.vertical,
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [board, const SizedBox(width: 24, height: 24), bingo],
          ),
        ),
      );
    });
  }
}
