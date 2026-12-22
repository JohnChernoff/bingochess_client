import 'dart:developer';
import 'package:bingochess_client/help_page.dart';
import 'package:flutter/material.dart';
import 'package:logging/logging.dart';
import 'package:zug_utils/zug_utils.dart';
import 'package:zugclient/options_page.dart';
import 'package:zugclient/zug_app.dart';
import 'package:zugclient/zug_model.dart';
import 'bingo_model.dart';
import 'game_page.dart';
import 'games_page.dart';
import 'intro_page.dart';
import 'replay_page.dart';
import 'lobby_page.dart';
import 'tutorial_page.dart';

//TODO: challenges

enum BingoPage { generalOptions,help,games,replay,tutorial }

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  String appName = "Bingo Chess";
  ZugUtils.getIniDefaults("defaults.ini").then((defaults) {
    ZugUtils.getPrefs().then((prefs) {
      String domain = defaults["domain"] ?? "bingochess.com";
      int port = int.parse(defaults["port"] ?? "5678");
      String endPoint = defaults["endpoint"] ?? "bingosrv";
      bool localServer = bool.parse(defaults["localServer"] ?? "true");
      log("Starting $appName Client, domain: $domain, port: $port, endpoint: $endPoint, localServer: $localServer");
      BingoModel client = BingoModel(domain,port,endPoint,prefs,localServer : localServer, javalinServer: true);
      runApp(GameApp(client,appName));
    });
  });
}

class GameApp extends ZugApp {
  GameApp(super.model, super.appName, {super.key, super.logLevel = Level.INFO, super.noNavBar = true,
    super.splashLandImgPath = "assets/images/bingo_logo_land.png", super.splashPortImgPath = "assets/images/bingo_logo_port.png"});

  @override
  Widget createMainPage(ZugModel model) => GamePage(model as BingoModel);

  @override
  Widget createLobbyPage(ZugModel model) => BingoLobby(model as BingoModel);

  @override
  Widget createSplashPage(ZugModel model, {List<LoginType> allowedLoginTypes = LoginType.values}) {
    final m = model as BingoModel;
    if (m.showIntro) return IntroPage(m);
    return super.createSplashPage(m, allowedLoginTypes: [LoginType.none,LoginType.lichess]);
  }

  @override
  Duration pageTransition(Enum page) => switch (page) {
    BingoPage.replay => const Duration(milliseconds: 500), //PageType.main    => const Duration(milliseconds: 400),
    _                => super.pageTransition(page),
  };

  @override
  Duration pageExit(Enum page) => switch (page) {
    BingoPage.replay => const Duration(milliseconds: 300),
    _                => super.pageTransition(page),
  };

  @override
  List<ZugPage> stockPages() {
    final pages = super.stockPages();
    pages.add(
      ZugPage(const Icon(Icons.settings),
            (model) => OptionsPage(model, fromPage: PageType.lobby, scope: OptionScope.general),type: BingoPage.generalOptions));
    pages.add(ZugPage(const Icon(Icons.help), (model) => HelpPage(model),type: BingoPage.help));
    pages.add(ZugPage(const Icon(Icons.history), (model) => GamesPage(model as BingoModel),type: BingoPage.games));
    pages.add(ZugPage(const Icon(Icons.replay), (model) => ReplayPage(model as BingoModel),type: BingoPage.replay));
    pages.add(ZugPage(const Icon(Icons.school), (model) => TutorialPage(
        onExit: () => model.gotoPage(PageType.lobby),
        onSound: (model as BingoModel).playTutorialSound),type: BingoPage.tutorial));
    return pages;
  }

}
