
import 'package:bingochess_client/style_painter.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:zugclient/zug_fields.dart';
import 'bingo_butt.dart';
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
  @override
  void initState() {
    super.initState();
    widget.model.requestUserData();     // the login push may have arrived before we were listening
  }

  Widget userSummary() {
    final me = widget.model.me;
    if (me == null) return const SizedBox(height: 20);
    final parts = [
      me.uName.name,
      if (me.ratingLabel.isNotEmpty) 'Rating ${me.ratingLabel}',
      '${me.games} games',
      if (me.bingos > 0) '★ ${me.bingos}',
    ];
    return Text(parts.join('  ·  '),
        style: const TextStyle(color: BingoTheme.textDim, fontSize: 14, letterSpacing: 0.5));
  }

  static const bool diffChipGlow = true;
  BingoStyle style = BingoStyle.rings;
  int millis = 300;
  int inc = 2;
  double diff = 3.33;
  bool oppTick = false;
  bool bonusPieces = true; // on: a bingo earns a bonus piece and a new card; off: first bingo wins (server's bingMate)
  bool botBingo = false;   // off: vs a bot, its card is hidden and it can't score bingos
  static final Uri _discordUrl = Uri.parse('https://discord.gg/pePjSnnsb');

  Future<void> _openDiscord() async {
    await launchUrl(_discordUrl, mode: LaunchMode.externalApplication);
  }

  Map<String, dynamic> get config =>
      {
        BingoFields.dim: 5,
        BingoFields.millis: millis,
        BingoFields.inc: inc,
        BingoFields.style: style.name,
        BingoFields.diff: diff,
        BingoFields.oppTick: oppTick,
        BingoFields.bingMate: !bonusPieces,
        BingoFields.botBingo: botBingo,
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

  Widget toggleSelector() {
    return Wrap(
      spacing: 16,
      runSpacing: 12,
      alignment: WrapAlignment.center,
      children: [
        _toggle('Bonus pieces',
            bonusPieces ? 'Bingo earns a piece and a new card' : 'First bingo wins',
            bonusPieces, (v) => setState(() => bonusPieces = v)),
        _toggle('Bot plays bingo',
            botBingo ? 'The bot has a card too' : 'The bot just plays chess',
            botBingo, (v) => setState(() => botBingo = v)),
      ],
    );
  }

  Widget _toggle(String label, String detail, bool value, ValueChanged<bool> onChanged) {
    return InkWell(
      borderRadius: BorderRadius.circular(BingoTheme.radius),
      onTap: () => onChanged(!value),
      child: Container(
        width: 260,
        padding: const EdgeInsets.fromLTRB(14, 8, 6, 8),
        decoration: BoxDecoration(
          color: BingoTheme.surface,
          border: Border.all(color: value ? BingoTheme.teal.withValues(alpha: 0.6) : BingoTheme.border),
          borderRadius: BorderRadius.circular(BingoTheme.radius),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(label, style: const TextStyle(fontWeight: FontWeight.bold, color: BingoTheme.text)),
                  const SizedBox(height: 2),
                  Text(detail, style: const TextStyle(fontSize: 12, color: BingoTheme.textDim)),
                ],
              ),
            ),
            Switch(
              value: value,
              onChanged: onChanged,
              activeThumbColor: BingoTheme.teal,
              activeTrackColor: BingoTheme.teal.withValues(alpha: 0.3),
              inactiveThumbColor: BingoTheme.textDim,
              inactiveTrackColor: BingoTheme.surfaceHover,
            ),
          ],
        ),
      ),
    );
  }

  Widget _setting(String label, int value, List<int> values,
      ValueChanged<int> onChanged) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Container(
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: BingoTheme.surface,
            border: Border.all(color: BingoTheme.border),
            borderRadius: BorderRadius.circular(BingoTheme.radius),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<int>(
              value: value,
              dropdownColor: BingoTheme.surface,
              borderRadius: BorderRadius.circular(BingoTheme.radius),
              iconEnabledColor: BingoTheme.textDim,
              style: const TextStyle(color: BingoTheme.text, fontSize: 14),
              items: values
                  .map((v) => DropdownMenuItem(
                value: v,
                child: Text(label == 'Time' ? '${v ~/ 60} min' : '$v'),
              ))
                  .toList(),
              onChanged: (v) {
                if (v != null) onChanged(v);
              },
            ),
          ),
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
                  final levelColor = entry.$2;

                  final decoration = diffChipGlow
                      ? BoxDecoration(
                    color: selected
                        ? levelColor.withValues(alpha: 0.2)
                        : Colors.transparent,
                    border: Border.all(
                      color: selected ? levelColor : Colors.white24,
                      width: selected ? 2 : 1,
                    ),
                    borderRadius: BorderRadius.circular(6),
                  )
                      : BoxDecoration(
                    color: selected
                        ? BingoTheme.teal.withValues(alpha: 0.12)
                        : BingoTheme.surface,
                    border: Border.all(
                      color: selected ? BingoTheme.teal : BingoTheme.border,
                      width: selected ? 1.5 : 1,
                    ),
                    borderRadius:
                    BorderRadius.circular(BingoTheme.radius),
                  );

                  final labelColor = diffChipGlow || selected
                      ? levelColor
                      : levelColor.withValues(alpha: 0.7);

                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: GestureDetector(
                        onTap: () => setState(() => diff = entry.$3),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          padding: const EdgeInsets.symmetric(
                              vertical: 10, horizontal: 2),
                          decoration: decoration,
                          child: Center(
                            child: Text(
                              entry.$1,
                              style: TextStyle(
                                color: labelColor,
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

          const SizedBox(height: 16),
          const BingoWordmark(),
          const SizedBox(height: 10),
          userSummary(),
          const SizedBox(height: 28),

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

          const SizedBox(height: 16),
          toggleSelector(),

          const SizedBox(height: 24),

          actionButtList()
        ],
      ),
    );
  }

  Widget actionButtList() {
    final m = widget.model;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 12,
          alignment: WrapAlignment.center,
          children: [
            BingoButton(
              m.seeking ? 'Seeking…' : 'Seek',
              kind: BingoButtonKind.primary,
              onTap: m.seeking
                  ? () => m.cancelSeek()
                  : () => m.seekArea(data: {fieldData: config}),
            ),
            BingoButton(
              'Challenge',
              kind: BingoButtonKind.primary,
              onTap: () => m.newChallenge(data: config),
            ),
            BingoButton(
              'Play Bot',                                   // placeholder name
              kind: BingoButtonKind.primary,
              onTap: () => m.send(GameMsg.demoStart, data: config),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          alignment: WrapAlignment.center,
          children: [
            BingoButton('My Games', width: 140, height: 44,
                onTap: () => m.openArchive()),
            BingoButton('Settings', width: 140, height: 44,
                onTap: () => m.gotoPage(BingoPage.generalOptions)),
            BingoButton('Help', width: 140, height: 44,
                onTap: () => m.gotoPage(BingoPage.help)),
            BingoButton('Discord', width: 140, height: 44,
                onTap: _openDiscord),
          ],
        ),
      ],
    );
  }
}

class BingoWordmark extends StatelessWidget {
  final double size;
  const BingoWordmark({super.key, this.size = 36});

  @override
  Widget build(BuildContext context) {
    final rule = Expanded(
      child: Container(height: 1, color: BingoTheme.border),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('BINGO CHESS',
            style: BingoTheme.slab(size: size).copyWith(letterSpacing: size * 0.12)),
        const SizedBox(height: 8),
        SizedBox(
          width: size * 7,
          child: Row(
            children: [
              rule,
              const SizedBox(width: 10),
              Transform.rotate(
                angle: 0.7854, // 45 degrees
                child: Container(width: 7, height: 7, color: BingoTheme.teal),
              ),
              const SizedBox(width: 10),
              rule,
            ],
          ),
        ),
      ],
    );
  }
}

