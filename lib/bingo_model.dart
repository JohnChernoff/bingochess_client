import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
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
import 'tutorial_page.dart';
import 'update_check.dart';
import 'gif_export.dart';
import 'package:zugclient/zug_option.dart';

class RematchOffer {
  final ValueNotifier<bool?> canceller;
  final DateTime deadline;
  final String areaId;
  Timer? timer;
  RematchOffer(this.canceller, this.deadline, this.areaId);
  int get secondsLeft => max(0, deadline.difference(DateTime.now()).inSeconds);
}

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
  AssetSource themeTrack = AssetSource("audio/tracks/theme.mp3");


  static const int archivePageSize = 20;
  List<MsgData> archive = [];        // the user's saved games, newest first (no PGN text)
  bool archiveLoading = false, archiveDone = false;
  bool _archiveAppend = false;
  BingoReplay? replay;               // the game open in the replay viewer
  BingoUser? me;                     // this user's stats and rating, pushed by the server (userData)
  late final UpdateChecker updates;  // notices when a newer client has been deployed

  static const introSeenKey = 'introSeen_v1';   // bump to show a new intro video to everyone once
  late bool showIntro = true; //!(prefs?.getBool(introSeenKey) ?? false);
  RematchOffer? rematch;
  bool replayFlipped = false;
  /// The PGN names players "name@source" (server's pgnName); bots have no "@source".
  bool _iAmBlack(BingoReplay r) {
    final me = userName;
    print("Black: ${r.black}");
    print("${me?.name}@${me?.source.name}");
    return me != null && r.black == "${me.name}@${me.source.name}";
  }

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
      GameMsg.newMove : handleNewMove,
      GameMsg.errNotTurn : handleErrTurn,
      GameMsg.reward : handleReward,
      GameMsg.myGames : handleMyGames,
      GameMsg.userData : handleUserData,
      GameMsg.getGame : handleGetGame,
      GameMsg.gameOver : handleGameOver,
      GameMsg.printCards : (_) => false,   // answered through requestPrintCards' send(responseType:)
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
  void handlePart(MsgData data) {
    if (rematch?.areaId == data[fieldAreaID]) _clearRematch();
    super.handlePart(data);
  }

  @override
  void handleStart(MsgData data, {autoSwitch = true}) {
    super.handleStart(data,autoSwitch: true);
    playAudio(AssetSource("audio/tracks/game_start.mp3"));
  }

  void playTutorialSound(TutorialSound sound) => playAudio(switch (sound) {
    TutorialSound.move => moveClip,
    TutorialSound.tick => dingClip,
    TutorialSound.wrong => doinkClip,
    TutorialSound.bingo => coolClip,
    TutorialSound.victory => victoryClip,
  }, clip: true, pauseCurrentTrack: false);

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
    playAudio(themeTrack);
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

  bool postgame = false;

  void handleGameOver(data) {
    final pgn = data[BingoFields.pgn] as String?;
    if (pgn == null || currentArea != getOrCreateArea(data)) return;
    final winner = data[fieldOccupant] != null ? UniqueName.fromData(data[fieldOccupant]) : null;
    final playing = currentGame.playerNamed(userName) != null;   // or however BingoGame finds a seat
    if (playing) {
      if (winner == null) {
        //playAudio(coolClip, clip: true, pauseCurrentTrack: false);           // draw: pick a sound you like
      } else if (winner.eq(userName)) {
        //playAudio(coolClip, clip: true).then((_) => playAudio(victoryClip, clip: true));
      } else {
        //playAudio(defeatClip, clip: true, pauseCurrentTrack: false);
      }
    }
    replay = BingoReplay.parse(pgn);
    replayFlipped = _iAmBlack(replay!);
    postgame = true;
    Future.delayed(const Duration(milliseconds: 1250), () {
      if (postgame && currentPage == PageType.main) gotoPageThroughBlack(BingoPage.replay,fade: const Duration(milliseconds: 500));
    });
  }

  void handleGetGame(data) {
    final pgn = data[BingoFields.pgn] as String?;
    if (pgn == null) return;
    replay = BingoReplay.parse(pgn);
    replayFlipped = _iAmBlack(replay!);
    postgame = false;
    gotoPage(BingoPage.replay);
  }

  void leavePostgame() {
    if (rematch != null) answerRematch(false);
    postgame = false;
    gotoPage(PageType.lobby);
  }

  /// Called when the intro video ends or is skipped.
  void finishIntro() {
    showIntro = false;
    prefs?.setBool(introSeenKey, true);
    update();                          // rebuilds ZugHome, which now builds the real splash page
  }

  /// Shows the intro again; from the lobby, also gotoPage(PageType.splash).
  void replayIntro() {
    showIntro = true;
    update();
  }

  /// Asks the server for [count] games' worth of cards for the given lobby config, to print,
  /// each with [spares] fresh pairs (the server ignores spares under classic rules).
  /// Returns null if the server didn't answer or rejected the config.
  Future<List<PrintGame>?> requestPrintCards(Map<String, dynamic> config, int count, {int spares = 0}) async {
    final raw = await send(GameMsg.printCards,
        data: {...config, BingoFields.count: count, BingoFields.spares: spares},
        responseType: GameMsg.printCards, timeout: 20000);
    if (raw is! String || raw.isEmpty) return null;
    final data = jsonDecode(raw)[fieldData];
    final games = data?[BingoFields.games];
    if (games is! List || games.isEmpty) return null;
    final dim = (data[BingoFields.dim] ?? 5) as int;
    BingoCard parse(List<dynamic> cells, String title) =>
        BingoCard(null, [for (final c in cells) BingoSquare.fromData(c)], dim, title: title);
    return [
      for (final g in games)
        PrintGame(parse(g[BingoFields.white], 'White'), parse(g[BingoFields.black], 'Black'), [
          for (final (i, s) in ((g[BingoFields.spares] ?? const []) as List).indexed)
            (parse(s[BingoFields.white], 'White - spare ${i + 1}'), parse(s[BingoFields.black], 'Black - spare ${i + 1}')),
        ])
    ];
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
    super.handleResponseRequest(data);                       // registers the canceller
    final type = data[fieldResponseType] as String;
    if (type == BingoFields.confRematch) {
      final canceller = dialogTracker[type]!;
      final secs = (data[fieldTimeout] ?? 20) as int;
      final offer = RematchOffer(canceller, DateTime.now().add(Duration(seconds: secs)),data[fieldAreaID] ?? currentArea.id);
      offer.timer = Timer(Duration(seconds: secs), () => answerRematch(false)); // same as the old dialog timing out
      canceller.addListener(() {                             // the server closed it
        if (rematch == offer) _clearRematch();
      });
      rematch?.timer?.cancel();
      rematch = offer;                                       // processNextMsg calls notifyListeners() after this
    }
  }

  void answerRematch(bool ok) {
    final offer = rematch;
    if (offer == null) return;
    _clearRematch();
    areaCmd(ClientMsg.response, id: offer.areaId, data: {
      fieldResponseType: BingoFields.confRematch,
      fieldResponse: ok,
    });
  }

  void _clearRematch() {
    rematch?.timer?.cancel();
    rematch = null;
    notifyListeners();
  }

  @override
  void handleUpdateArea(MsgData data) {
    super.handleUpdateArea(data);
    if (postgame && data[BingoFields.playingGame] == true && getOrCreateArea(data) == currentArea) {
      postgame = false;
      gotoPage(PageType.main);
    }
  }

}

