import 'package:zug_utils/zug_dialogs.dart';
import 'package:zugclient/zug_app.dart';
import 'package:zugclient/zug_area.dart';
import 'package:zugclient/zug_fields.dart';
import 'package:zugclient/zug_model.dart';
import 'package:zugclient/zug_user.dart';
import 'bingo_fields.dart';
import 'bingo_game.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_chess_board/flutter_chess_board.dart';
import 'bingo_pgn.dart';
import 'dialogs.dart';
import 'main.dart';
import 'update_check.dart';
import 'gif_export.dart';
import 'package:zugclient/zug_option.dart';

class BingoModel extends ZugModel {

  BingoGame get currentGame => currentArea as BingoGame;
  SquareCoord? _selectedSquare;
  SquareCoord? get selectedSquare => _selectedSquare;
  set selectedSquare(SquareCoord? coord) {
    _selectedSquare = coord;
    notifyListeners();
  }
  AssetSource coolClip = AssetSource("audio/clips/cool.mp3");
  AssetSource defeatClip = AssetSource("audio/clips/defeat.mp3");
  AssetSource victoryClip = AssetSource("audio/clips/victory.mp3");
  AssetSource dingClip = AssetSource("audio/clips/ding.mp3");
  AssetSource doinkClip = AssetSource("audio/clips/doink.mp3");
  AssetSource moveClip = AssetSource("audio/clips/move.mp3");

  static const int archivePageSize = 20;
  List<MsgData> archive = [];        // the user's saved games, newest first (no PGN text)
  bool archiveLoading = false, archiveDone = false;
  bool _archiveAppend = false;
  BingoReplay? replay;               // the game open in the replay viewer
  BingoUser? me;                     // this user's stats and rating, pushed by the server (userData)
  late final UpdateChecker updates;  // notices when a newer client has been deployed

  BingoModel(super.domain, super.port, super.remoteEndpoint, super.prefs, {super.localServer, super.javalinServer}) {
    modelName = "BingoClient";
    updates = UpdateChecker.forSite(webBaseUrl ?? "https://$domain/")..start();
    loadOptions([
      (BingoOpt.gifMsPerMove, ZugOption(800, min: 200, max: 3000, inc: 100, label: "GIF speed (ms per move)")),
    ]);
    addFunctions({
      GameMsg.top : handleTop,
      GameMsg.goodCheck : handleGoodCheck,
      GameMsg.badCheck : handleBadCheck,
      GameMsg.victory : handleVictory,
      GameMsg.defeat : handleDefeat,
      GameMsg.newMove : handleNewMove,
      GameMsg.errNotTurn : handleErrTurn,
      GameMsg.reward : handleReward,
      GameMsg.myGames : handleMyGames,
      GameMsg.userData : handleUserData,
      GameMsg.getGame : handleGetGame,
    });
    checkRedirect("lichess.org");
  }

  @override
  Area createArea(data) {
    return BingoGame(data);
  }

  @override
  void handleJoin(MsgData data) {}

  @override
  void handleStart(MsgData data, {autoSwitch = true}) {
    super.handleStart(data,autoSwitch: true);
    playAudio(AssetSource("audio/tracks/game_start.mp3"));
  }

  void handleTop(data) {
    playAudio(AssetSource("audio/tracks/bingo_high_score.mp3"));
    TopDialog(zugAppNavigatorKey.currentContext!,data["users"] as List<dynamic>).raise().then((onValue) {
      startShuffle();
    });
  }

  void handleGoodCheck(data) { //print("Playing Good Check");
    if (currentArea == getOrCreateArea(data)) {
      playAudio(dingClip,clip: true, pauseCurrentTrack: false);
    }
  }

  void handleBadCheck(data) { //print("Playing Bad Check");
    if (currentArea == getOrCreateArea(data)) {
      playAudio(doinkClip, clip: true, pauseCurrentTrack: false);
    }
  }

  void handleVictory(data) {
    if (currentArea == getOrCreateArea(data)) {
      playAudio(coolClip,clip: true).then((onValue) { //print("Next...");
        playAudio(victoryClip, clip: true).then((onData) { //print("finished clips");
        });
      });
    }
  }

  void handleDefeat(data) {
    if (currentArea == getOrCreateArea(data)) {
      playAudio(defeatClip,clip: true,pauseCurrentTrack: false);
    }
  }

  void handleReward(data) {
    if (currentArea == getOrCreateArea(data)) {
      final pName = UniqueName.fromData(data[fieldOccupant]);
      addAreaMsg("BINGO! $pName gains a bonus ${data[BingoFields.reward]} on ${data[BingoFields.square]}", currentArea.id);
      playAudio(coolClip, clip: true, pauseCurrentTrack: false);
    }
  }

  void requestUserData() => send(GameMsg.userData);

  @override
  Future<bool> loggedIn(MsgData data) async {
    me = null;                         // a different account may have just logged in
    final ok = await super.loggedIn(data);
    requestUserData();                 // the server also pushes this at login; asking covers any ordering
    return ok;
  }

  void handleUserData(data) {
    me = BingoUser.fromData(data);
    notifyListeners();
  }

  /// Opens the My Games page and (re)loads the first page of the archive.
  void openArchive() {
    requestArchive();
    gotoPage(BingoPage.games);
  }

  void requestArchive({bool more = false}) {
    if (archiveLoading) return;
    archiveLoading = true;
    _archiveAppend = more;
    send(GameMsg.myGames, data: {
      BingoFields.limit: archivePageSize,
      BingoFields.offset: more ? archive.length : 0,
    });
    notifyListeners();
  }

  void handleMyGames(data) {
    final list = [for (final g in (data[BingoFields.games] as List<dynamic>? ?? const [])) g as MsgData];
    archive = _archiveAppend ? [...archive, ...list] : list;
    archiveDone = list.length < archivePageSize;
    archiveLoading = false;
    notifyListeners();
  }

  void openGame(int id) => send(GameMsg.getGame, data: {BingoFields.id: id});

  void handleGetGame(data) {
    final pgn = data[BingoFields.pgn] as String?;
    if (pgn == null) return;
    replay = BingoReplay.parse(pgn);
    gotoPage(BingoPage.replay);
  }

  void handleErrTurn(data) {
    ZugDialogs.popup("Not your turn!");
  }

  void handleNewMove(data) {
    if (currentArea == getOrCreateArea(data)) {
      final pName = UniqueName.fromData(data[fieldOccupant]);
      final msg = "New move: ${data[BingoFields.pan]} ($pName)";
      addAreaMsg(msg, currentArea.id);
      if (!pName.eq(userName)) playAudio(moveClip,clip: true, pauseCurrentTrack: false);
    }
  }

  @override
  void handleResponseRequest(MsgData data) {
    super.handleResponseRequest(data);                     // registers the canceller
    final type = data[fieldResponseType] as String;
    if (type == BingoFields.confRematch) {
      final canceller = dialogTracker[type];                 // grab it now, the handlers remove it later
      final timeout = (data[fieldTimeout] ?? 20) as int;
      ZugDialogs.confirm("Rematch?",
          canceller: canceller, confirmStr: "Rematch", cancelStr: "Leave", seconds: timeout)
          .then((ok) {
        if (canceller?.value == null) {                      // null means the user clicked; otherwise the server closed it
          areaCmd(ClientMsg.response,data: {
            fieldResponseType : BingoFields.confRematch,
            fieldResponse : ok
          });
        }
      });
    }
  }

}

