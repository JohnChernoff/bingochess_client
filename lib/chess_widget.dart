import 'package:bingochess_client/bingo_butt.dart';
import 'package:bingochess_client/game_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_chess_board/flutter_chess_board.dart' as cb;
import 'bingo_clock.dart';
import 'bingo_fields.dart';
import 'bingo_hints.dart';
import 'bingo_model.dart';
import 'chess_game.dart';

class ChessBoardWidget extends StatefulWidget {
  final double boardSize, infoHeight, borderWidth;
  final BingoModel model;
  final HintType hintType;
  final HintSide hintSide;

  const ChessBoardWidget(this.model, this.boardSize,
      {super.key, this.infoHeight = 36, this.borderWidth = 0,
        this.hintType = HintType.noHints, this.hintSide = HintSide.both});

  @override
  State<StatefulWidget> createState() => _ChessBoardWidgetState();
}

class _ChessBoardWidgetState extends State<ChessBoardWidget> {

  final cb.ChessBoardController _blank = cb.ChessBoardController();   // empty board for hintsOnly

  @override
  void initState() {
    super.initState();
    _blank.loadFen('8/8/8/8/8/8/8/8 w - - 0 1');
  }

  @override
  void dispose() {
    _blank.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bingo = widget.model.currentGame;
    ChessGame? game = bingo.chessGame;
    if (game == null) return const Text("Ergh");
    cb.PlayerColor bottomColor = game.getOrientation(widget.model.userName);
    cb.PlayerColor topColor = bottomColor == cb.PlayerColor.white ? cb.PlayerColor.black : cb.PlayerColor.white;
    final hints = (widget.hintType == HintType.noHints)
        ? const <String, SquareHint>{}
        : computeHints(bingo, widget.model.userName, side: widget.hintSide);
    final boardPx = widget.boardSize - widget.borderWidth * 2;   // boardSize is the board's width; clocks go above and below
    final showPieces = widget.hintType != HintType.hintsOnly;
    return Container(
        decoration: BoxDecoration(
          border: (widget.borderWidth > 0) ? Border.all(color: Colors.white, width: widget.borderWidth) : null,
        ),
        width: widget.boardSize,
        height: boardPx + (widget.infoHeight + widget.borderWidth) * 2,
        child: Stack(children: [
          Center(child: Column(children: [
            PlayerClock(bingo, topColor, height: widget.infoHeight),
            Stack(children: [
              cb.ChessBoard(
                lightSquare: BingoTheme.boardLight,
                darkSquare: BingoTheme.boardDark,
                controller: showPieces ? game.controller : _blank,
                boardOrientation: bottomColor,
                size: boardPx,
                boardColor: cb.BoardColor.green,
                blackPieceColor: Colors.white, //white outline
                onMove: (from, to, prom) {
                  game.controller.undoMove();
                  widget.model.areaCmd(GameMsg.newMove, data: {BingoFields.move: "$from$to${prom ?? ''}"});
                },
                onSquareSelect: (sqr, selected) {
                  if (selected) { setState(() { widget.model.selectedSquare = sqr; }); }
                },
              ),
              if (hints.isNotEmpty)
                Positioned.fill(
                  child: IgnorePointer(child: CustomPaint(painter: HintPainter(hints, bottomColor))),
                ),
            ]),
            PlayerClock(bingo, bottomColor, height: widget.infoHeight),
          ])),
        ]));
  }
}

class TextBox extends StatelessWidget {

  final String txt;
  final Color color;
  final double? width, height;
  final Color txtCol, borderCol;
  final double borderWidth, margin;

  const TextBox(this.txt, this.color, {super.key, this.width, this.height,
    this.txtCol = Colors.black, this.borderCol = Colors.white, this.borderWidth = 1, this.margin = 0.0});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.all(margin),
      decoration: BoxDecoration(
          color: color,
          border: (borderWidth > 0) ? Border.all(color: borderCol, width: borderWidth) : null
      ),
      width: width, height: height,
      child: Center(child: Text(txt,style: TextStyle(color: txtCol))),
    );
  }

}

