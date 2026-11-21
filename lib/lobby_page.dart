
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
    ("Complex", Colors.yellow, 3.33),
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
        _difficultySetting(),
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

  Widget _difficultySetting() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth.isFinite
            ? constraints.maxWidth.clamp(0.0, 360.0)
            : 360.0;

        return SizedBox(
          width: width,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Bingo Card Difficulty',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Row(
                children: widget.diffMap.map((entry) {
                  final selected = diff == entry.$3;

                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: GestureDetector(
                        onTap: () => setState(() => diff = entry.$3),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          padding: const EdgeInsets.symmetric(
                              vertical: 10, horizontal: 2),
                          decoration: BoxDecoration(
                            color: selected
                                ? entry.$2.withValues(alpha: 0.2)
                                : Colors.transparent,
                            border: Border.all(
                              color: selected
                                  ? entry.$2
                                  : Colors.white24,
                              width: selected ? 2 : 1,
                            ),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Center(
                            child: Text(
                              entry.$1,
                              style: TextStyle(
                                color: entry.$2,
                                fontWeight: selected
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Bingo Card Style',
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

          //const Text('GAME SETTINGS', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          settingsSelector(),

          const SizedBox(height: 24),

          actionButtList()
        ],
      ),
    );
  }

  Widget actionButtList() {
    return Column(children: [
      const SizedBox(height: 20),
      SizedBox(
        height: 260,
        width: 260,
        child: ListWheelScrollView(
          itemExtent: 100,
          physics: const FixedExtentScrollPhysics(),
          diameterRatio: 2.5,
          perspective: 0.003,
          squeeze: 1.0,
          useMagnifier: true,
          magnification: 1.1,
          children: [
            ElevatedButton(
              onPressed: () => widget.model.send(
                  GameMsg.demoStart, data: config),
              child: ZugUtils.buttonImg(path: buttPath, 'demo'),
            ),

            ElevatedButton(
              onPressed: widget.model.seeking
                  ? () => widget.model.cancelSeek()
                  : () => widget.model.seekArea(data: {fieldData: config}),
              child: ZugUtils.buttonImg(
                path: buttPath,
                widget.model.seeking ? 'seeking' : 'seek',
                imgType: widget.model.seeking ? 'gif' : 'png',
              ),
            ),

            ElevatedButton(
              onPressed: () => widget.model.newChallenge(data: config),
              child: ZugUtils.buttonImg(path: buttPath, 'challenge'),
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
      ),
    ]);
  }
}
