import 'package:flutter/material.dart';
import 'package:zug_utils/zug_utils.dart';
import 'bingo_fields.dart';
import 'bingo_model.dart';

class BingoLobby extends StatelessWidget {

  final BingoModel model;

  const BingoLobby(this.model,{super.key});

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      ElevatedButton(onPressed: () => model.seekArea(data: {
          BingoFields.dim : 5,
          BingoFields.millis : 300,
          BingoFields.inc : 2,
          BingoFields.style : "simple",
          BingoFields.ante : 1
      }), child: ZugUtils.buttonImg(path: buttPath, "seek")),
      ElevatedButton(onPressed: () => model.send(GameMsg.demoStart, data: {
        BingoFields.dim : 5,
        BingoFields.millis : 300,
        BingoFields.inc : 2,
        BingoFields.style : "simple",
        BingoFields.ante : 1
      }), child: ZugUtils.buttonImg(path: buttPath, "demo"))
    ]);

  }

}