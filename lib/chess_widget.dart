import 'package:flutter/material.dart';
import 'package:flutter_chess_board/flutter_chess_board.dart' as cb;
import 'bingo_fields.dart';
import 'bingo_model.dart';
import 'chess_game.dart';

class ChessBoardWidget extends StatefulWidget {
  final double boardSize, infoHeight, borderWidth;
  final BingoModel model;

  const ChessBoardWidget(this.model,this.boardSize, {super.key, this.infoHeight = 24, this.borderWidth = 0});

  @override
  State<StatefulWidget> createState() => _ChessBoardWidgetState();
}

class _ChessBoardWidgetState extends State<ChessBoardWidget> {

    @override
    Widget build(BuildContext context) {
      ChessGame? game = widget.model.currentGame.chessGame;
      if (game == null) return const Text("Ergh");
      cb.PlayerColor bottomColor = game.getOrientation(widget.model.userName);
      cb.PlayerColor topColor = bottomColor == cb.PlayerColor.white ? cb.PlayerColor.black : cb.PlayerColor.white;

      return Container(
          decoration: BoxDecoration(
            border: (widget.borderWidth > 0) ? Border.all(color: Colors.white,width: widget.borderWidth) : null,
          ),
          width:  widget.boardSize,
          height:  widget.boardSize,
          child: Center( child: Column(children: [
            TextBox("${game.getTurn() == topColor ? "***" : ""} ${ game.getPlayerString(topColor)}",
                borderWidth: 0, //widget.client.currentGame.lastTurn == Turn.black ? 1 : 0,
                height:  widget.infoHeight,
                Colors.black,
                txtCol: Colors.white), //widget.client.currentGame.lastTurn == Turn.black ? Colors.green : Colors.white),
            cb.ChessBoard(
              controller:  game.controller,
              boardOrientation: bottomColor,
              size:  widget.boardSize - ((widget.infoHeight  +  widget.borderWidth) * 2),
              boardColor: cb.BoardColor.darkBrown,
              blackPieceColor: Colors.white,
              onMove: (from,to,prom) {
                if (game.getTurn() != game.getUserColor(widget.model.userName)) {
                  game.controller.undoMove();
                }
                widget.model.areaCmd(GameMsg.newMove,data: {BingoFields.move : "$from$to${prom ?? ''}"});
              },
              onSquareSelect: (sqr,selected) {
                if (selected) { setState(() { widget.model.selectedSquare = sqr; }); }
              },
            ),
            TextBox("${game.getTurn() == bottomColor ? "***" : ""} ${game.getPlayerString(bottomColor)}",
                borderWidth: 0, //widget.client.currentGame.lastTurn == Turn.white ? 1 : 0,
                height: widget.infoHeight,
                Colors.black,
                txtCol: Colors.white), //widget.client.currentGame.lastTurn == Turn.white ? Colors.green : Colors.white),
          ])));
    }
}

class TextBox extends StatelessWidget {

  final String txt;
  final Color color;
  final double? width, height;
  final Color txtCol, borderCol;
  final double borderWidth, margin;

  const TextBox(this.txt, this.color, {super.key, this.width, this.height, this.txtCol = Colors.black, this.borderCol = Colors.white, this.borderWidth = 1, this.margin = 0.0});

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

