
import 'package:bingochess_client/style_painter.dart';
import 'package:flutter/material.dart';
import 'package:zug_utils/zug_utils.dart';
import 'package:zugclient/zug_fields.dart';
import 'bingo_fields.dart';
import 'bingo_game.dart';
import 'bingo_model.dart';
import 'main.dart';

class BingoLobby extends StatefulWidget {
  final BingoModel model;
  final diffMap = const [
    ("Trivial", Colors.green, 1.0),
    ("Easy", Colors.lightGreen, 2.5),
    ("Complex", Colors.yellow, 3.3),
    ("Hard", Colors.orange, 5.0),
    ("Insane", Colors.red, 7.7),
  ];

  const BingoLobby(this.model, {super.key});

  @override
  State<BingoLobby> createState() => _BingoLobbyState();
}

class _BingoLobbyState extends State<BingoLobby> {
  BingoStyle style = BingoStyle.rings;
  int millis = 300;
  int inc = 2;
  int ante = 1;
  double diff = 3.33;
  bool oppTick = false;

  final Map<BingoStyle, String> descriptions = {
    BingoStyle.simple: 'Standard',
    BingoStyle.cross: 'Cross',
    BingoStyle.freeEdge: 'Free Edge',
    BingoStyle.rings: 'Rings',
    BingoStyle.all: 'All Pieces',
    BingoStyle.blank: 'Blank',
  };

  Map<String, dynamic> get config => {
    BingoFields.dim: 5,
    BingoFields.millis: millis,
    BingoFields.inc: inc,
    BingoFields.style: style.name,
    BingoFields.ante: ante,
    BingoFields.diff: diff,
    BingoFields.oppTick: oppTick
  };

  Widget styleSelector() {
    const styles = [
      BingoStyle.simple,
      BingoStyle.cross,
      BingoStyle.freeEdge,
      BingoStyle.rings,
      BingoStyle.all,
    ];

    return Wrap(
      spacing: 10,
      runSpacing: 10,
      alignment: WrapAlignment.center,
      children: styles.map((s) {
        return BingoStyleTile(
          style: s,
          selected: style == s,
          onTap: () => setState(() => style = s),
        );
      }).toList(),
    );
  }

  Widget settingsSelector() {
    return Wrap(
      spacing: 20,
      runSpacing: 12,
      alignment: WrapAlignment.center,
      children: [
        _setting('Time', millis, [180, 300, 600, 900],
                (v) => setState(() => millis = v)),
        _setting('Increment', inc, [0, 1, 2, 3, 5],
                (v) => setState(() => inc = v)),
        _wheelSetting("Difficulty", diff, widget.diffMap,
                (v) => setState(() => diff = v))
      ],
    );
  }

  Widget _setting(String label, int value, List<int> values,
      ValueChanged<int> onChanged) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
        DropdownButton<int>(
          value: value,
          items: values.map((v) => DropdownMenuItem(
            value: v,
            child: Text(label == 'Time'
                ? '${v ~/ 60} min'
                : '$v'),
          )).toList(),
          onChanged: (v) {
            if (v != null) onChanged(v);
          },
        ),
      ],
    );
  }

  Widget _wheelSetting(String label, double value, List<(String, MaterialColor, double)> valMap, ValueChanged<double> onChanged) {
    return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
          Container(
              color: Colors.black,
              height: 135,
              width: 110,
              child: ListWheelScrollView(
                physics: const FixedExtentScrollPhysics(),
                itemExtent: 45,
                diameterRatio: 1.5,
                useMagnifier: true,
                magnification: 1.25,
                overAndUnderCenterOpacity: 0.45,
                onSelectedItemChanged: (item) {
                  onChanged(valMap[item].$3);
                },
                children: valMap.map((entry) {
                  return Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Colors.blue.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      entry.$1,
                      style: TextStyle(
                        color: entry.$2,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  );
                }).toList(),
              ))
        ]
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('BINGO CARD STYLE',
              style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),

          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              legendItem(BingoStylePainter.requiredColor, 'Piece required'),
              const SizedBox(width: 16),
              legendItem(BingoStylePainter.king, 'King'),
              const SizedBox(width: 16),
              legendItem(BingoStylePainter.empty, 'Any piece'),
            ],
          ),
          const SizedBox(height: 12),

          styleSelector(),

          const SizedBox(height: 24),

          const Text('GAME SETTINGS',
              style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          settingsSelector(),

          const SizedBox(height: 24),

          if (widget.model.seeking)
            ElevatedButton(
              onPressed: () => widget.model.cancelSeek(),
              child: const Text("Seeking..."),
            )
          else
            ElevatedButton(
              onPressed: () => widget.model.seekArea(data: {fieldData: config}),
              child: ZugUtils.buttonImg(path: buttPath, 'seek'),
            ),

          ElevatedButton(
            onPressed: () => widget.model.newChallenge(data: config),
            child: ZugUtils.buttonImg(path: buttPath, 'challenge'),
          ),

          const SizedBox(height: 12),

          ElevatedButton(
            onPressed: () => widget.model.send(
                GameMsg.demoStart, data: config),
            child: ZugUtils.buttonImg(path: buttPath, 'demo'),
          ),

          ElevatedButton(
            onPressed: () => widget.model.gotoPage(BingoPage.generalOptions),
            child: ZugUtils.buttonImg(path: buttPath, 'settings'),
          ),

          ElevatedButton(
            onPressed: () => widget.model.gotoPage(BingoPage.help),
            child: ZugUtils.buttonImg(path: buttPath, 'help'),
          ),
        ],
      ),
    );
  }
}
