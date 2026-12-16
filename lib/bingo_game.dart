import 'dart:convert';
import 'package:flutter_chess_board/flutter_chess_board.dart';
import 'package:zug_utils/zug_utils.dart';
import 'package:zugclient/zug_area.dart';
import 'package:zugclient/zug_fields.dart';
import 'package:zugclient/zug_model.dart';
import 'package:zugclient/zug_user.dart';
import 'bingo_fields.dart';
import 'bingo_model.dart';
import 'chess_game.dart';

class BingoCard {
  final int dim;
  final UniqueName? playerName;  // null for replayed cards, which carry a title instead
  final String? title;
  final List<BingoSquare> squares;
  BingoCard(this.playerName,this.squares,this.dim,{this.title});

  Iterable<BingoSquare> getChecked() {
    return squares.where((sqr) => sqr.checked > 0);
  }
}

/// One printed game: the opening pair, plus fresh pairs to swap in after a bingo (modern rules).
class PrintGame {
  final BingoCard white, black;
  final List<(BingoCard, BingoCard)> spares;
  const PrintGame(this.white, this.black, this.spares);
}

enum BingoStyle {
  simple,
  cross,
  freeEdge,
  rings,
  all,
  blank;
}

/// One ply of move history; bonus is e.g. "N@g1" when the move earned a piece.
class MoveEntry {
  final bool white;
  final String san;
  final String? bonus;
  const MoveEntry(this.white, this.san, this.bonus);
}

class BingoSquare {
  final int checked;
  final String pieceType;
  final String chessSqr;
  final String label;
  final String? reward;          // piece letter earned by completing a line through this square (reward mode)

  static String glyph(String piece) => switch (piece) {
    "P" => "I",
    "N" => "K",
    "B" => "J",
    "R" => "L",
    "Q" => "M",
    "K" => "N",
    String() => piece,
  };

  BingoSquare(this.chessSqr, this.pieceType, this.checked, {this.reward})
      : label = glyph(pieceType) + chessSqr.toLowerCase();

  /// One cell of a card as the server sends it (BingoPlayer.cardToJSON, CardPrinter).
  factory BingoSquare.fromData(dynamic square) => BingoSquare(
    square[BingoFields.square] == "NONE" ? "?" : square[BingoFields.square],
    square[BingoFields.pieceType] == "NONE" ? "" : square[BingoFields.pieceType],
    square[BingoFields.checked] ?? 0,
    reward: square[BingoFields.reward] as String?,
  );

  bool get isChecked => checked > 0;
}

enum GamePhase{pregame,running,finished,unknown}

class BingoUser extends ZugUser {
  int bingos, games;
  int? rating;                   // null for guests and bots
  bool provisional;
  BingoUser(super.uName, super.loggedIn, this.bingos, this.games, {this.rating, this.provisional = false});

  /// "1612", "1500?" while provisional, or "" if unrated.
  String get ratingLabel => rating == null ? "" : "$rating${provisional ? '?' : ''}";
  factory BingoUser.fromData(MsgData data) {
    final (uName,loggedIn) = ZugUser.parseUserData(data);
    return BingoUser(
      uName,
      loggedIn,
      (data['bingos'] ?? 0) as int,
      (data['games'] ?? 0) as int,
      rating: (data[BingoFields.rating] as num?)?.toInt(),
      provisional: (data[BingoFields.provisional] ?? false) as bool,
    );
  }

  @override
  String toString() {
    return "${super.toString()}, bingos: $bingos, games: $games";
  }
}

class BingoPlayer extends Occupant<BingoUser> {
  PlayerColor? side;
  int time;
  int bingos;                    // lines scored this game
  bool winner;
  BingoPlayer(super.user,super.away,super.banned,super.creator,String? sideStr,this.time,this.bingos,this.winner)
      : side = ZugUtils.enumFromString(PlayerColor.values,sideStr?.toLowerCase());

  factory BingoPlayer.fromData(MsgData data) {
    final (away,banned,creator) = Occupant.parseOccupantData(data);
    return BingoPlayer(BingoUser.fromData(data[fieldUser]),
        away, banned, creator,
        (data[BingoFields.side]) as String?,
        ((data[BingoFields.millis] ?? 0) as num).toInt(),    // int on the Dart VM (desktop), double on web
        ((data[BingoFields.bingos] ?? 0) as num).toInt(),
        (data[BingoFields.winner] ?? false) as bool
    );
  }

  @override
  String toString() {
    return "[${super.toString()}, color: $side, seconds: $time, winner: $winner]";
  }

}

class BingoGame extends Area {
  @override
  GamePhase phase = GamePhase.pregame;
  String? fen;
  bool bingMate = false;         // true = classic (first bingo wins); false = bingos earn bonus pieces
  int? seconds,incr;
  List<BingoCard> cards = [];
  List<MoveEntry> moves = [];
  bool playing = false;
  List<BingoPlayer> players = [];
  ChessGame? chessGame;
  ChessBoardController chessBoardController = ChessBoardController();

  static const int clockUnitMillis = 1;  // server sends player.time in ms; use 1000 if it's real seconds
  DateTime clockStamp = DateTime.now();
  PlayerColor? get clockSide =>_sideToMove();  // side to move as of the last clock sync

  @override
  void setPhase(dynamic p) => phase = switch(p as String) {
    "pregame" => GamePhase.pregame,
    "running" => GamePhase.running,
    "finished" => GamePhase.finished,
    String() => GamePhase.unknown
  };

  BingoGame(super.data);

  @override
  bool updateArea(Map<String,dynamic> data) {
    update(data);
    return super.updateArea(data);
  }

  //TODO: create squareChanged() to reduce spam
  void update(MsgData data,{ BingoModel? model } ) {
    //print("game data:\n ${jsonEncode(data)}\n\n\n");
    final occupants = data[fieldOccupants];
    if (occupants is List<dynamic>) {
      players = Occupant.getOccupants(occupants, BingoPlayer.fromData);
      clockStamp = DateTime.now();
    }
    final fenData = data[BingoFields.fen];
    if (fenData is String) {
      fen = fenData;
      final white = getPlayerBySide(PlayerColor.white);
      final black = getPlayerBySide(PlayerColor.black);
      chessGame = ChessGame(
        initialFen: fen ?? startFEN,
        bName: black?.user.uName,
        bClock: black?.time,
        wName: white?.user.uName,
        wClock: white?.time,
      );
    }

    final moveData = data[BingoFields.moves];
    if (moveData is List<dynamic>) {
      moves = [
        for (final m in moveData)
          MoveEntry(m[BingoFields.side] == "w", m[BingoFields.san] as String, m[BingoFields.bonus] as String?)
      ];
    }

    final playingData = data[BingoFields.playingGame];
    if (playingData is bool) playing = playingData;

    final gameConfigs = data[BingoFields.config];
    if (gameConfigs is MsgData) {
      bingMate = (gameConfigs[BingoFields.bingMate] ?? false) as bool;
      seconds = gameConfigs[BingoFields.millis] as int;
      incr = gameConfigs[BingoFields.inc] as int;
    }

    final cardList = data[BingoFields.cards];
    if (cardList is List<dynamic>) {
      cards.clear();
      for (dynamic cardData in cardList) {
        List<BingoSquare> sqrList = [];
        List<dynamic> squareList = cardData[BingoFields.squares];
        for (dynamic square in squareList) {
          sqrList.add(BingoSquare.fromData(square));
        }
        cards.add(BingoCard(UniqueName.fromData(cardData[fieldUniqueName]), sqrList,gameConfigs[BingoFields.boardSize] as int));
      }
    }

  }

  List<BingoCard> getBoardsByUser(UniqueName? name) {
    return cards.where((board) => board.playerName?.eq(name) ?? false).toList();
  }

  List<BingoCard> getOtherBoards(UniqueName? name) {
    return cards.where((board) => !(board.playerName?.eq(name) ?? false)).toList();
  }

  BingoPlayer? getPlayerByName(UniqueName name) => players.where((p) => p.user.uName == name).firstOrNull;
  BingoPlayer? getPlayerBySide(PlayerColor side) => players.where((p) => p.side == side).firstOrNull;

  PlayerColor? _sideToMove() {
    final parts = fen?.split(' ');
    if (parts == null || parts.length < 2) return null;
    return parts[1] == 'w' ? PlayerColor.white : PlayerColor.black;
  }

  bool isTicking(BingoPlayer p) => playing && p.side != null && p.side == clockSide;

  int remainingMillis(BingoPlayer p) {
    var ms = p.time; // * clockUnitMillis;
    if (isTicking(p)) ms -= DateTime.now().difference(clockStamp).inMilliseconds;
    return ms < 0 ? 0 : ms;
  }

  BingoPlayer? playerNamed(UniqueName? n) => players.where((p) => p.user.uName.eq(n)).firstOrNull;

  (UniqueName?, UniqueName?) seats(UniqueName? me) {
    final bottomSide = chessGame?.getOrientation(me) ?? PlayerColor.white;
    final topSide = bottomSide == PlayerColor.white ? PlayerColor.black : PlayerColor.white;
    return (getPlayerBySide(topSide)?.user.uName, getPlayerBySide(bottomSide)?.user.uName);
  }

  @override
  String toString() {
    return "FEN: $fen, players: $players";
  }

  @override
  List<Enum> getPhases() => GamePhase.values;

}
