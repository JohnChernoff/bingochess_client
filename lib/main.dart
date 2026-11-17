import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:logging/logging.dart';
import 'package:zug_utils/zug_utils.dart';
import 'package:zugclient/zug_app.dart';
import 'package:zugclient/zug_model.dart';
import 'bingo_model.dart';
import 'game_page.dart';
import 'lobby_page.dart';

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
  GameApp(super.client, super.appName,
      {super.key, super.logLevel = Level.INFO, super.noNavBar = true});

  @override
  Widget createMainPage(ZugModel model) => GamePage(model as BingoModel);

  @override
  Widget createLobbyPage(ZugModel model) => BingoLobby(model as BingoModel);

}
