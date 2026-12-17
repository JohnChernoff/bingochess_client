import 'package:flutter/material.dart';
import 'package:zugclient/options_page.dart';
import 'package:zugclient/zug_app.dart';
import 'bingo_model.dart';

class TopDialog {
  BuildContext ctx;
  List<dynamic> data;
  TopDialog(this.ctx, this.data);

  Future<bool?> raise() {
    return showDialog<bool?>(
        context: ctx,
        builder: (BuildContext context) {
          return SimpleDialog(children: [DataTable(columns: const [
            DataColumn(label: Text("Name")),
            DataColumn(label: Text("Rating")),
            DataColumn(label: Text("Games")),
          ], rows: List.generate(data.length, (index) =>
              DataRow(cells: [
                DataCell(getCell(data[index]?["playerName"] ?? "?",Colors.white,Colors.black)),
                DataCell(getCell("${data[index]?["rating"] ?? "?"}${data[index]?["provisional"] == true ? "?" : ""}",Colors.white,Colors.black)),
                DataCell(getCell(data[index]?["games"]?.toString() ?? "?",Colors.white,Colors.black)),
              ])),
          )]);
        });
  }

  Widget getCell(String txt, Color bgCol, Color txtCol) {
    return Container(color: bgCol, child: Text(txt,style: TextStyle(color: txtCol)));
  }
}

class OptionDialog {
  BingoModel client;
  BuildContext ctx;
  OptionScope scope;
  OptionDialog(this.client, this.ctx, this.scope);

  Future<void> raise() async {
    return showDialog<void>(
        context: ctx,
        builder: (BuildContext context) {
          return LayoutBuilder(builder: (BuildContext buildCtx,BoxConstraints constraints) => Dialog(
              insetPadding: EdgeInsets.symmetric(vertical: constraints.maxHeight * .25, horizontal: constraints.maxWidth * .25),
              backgroundColor: Colors.cyan,
              child: Column(children: [
                Expanded(child: OptionsPage(client,scope: scope,isDialog: true,headerHeight: 48)),
                SimpleDialogOption(
                  onPressed: () => Navigator.pop(context),
                  child: const Text("Cancel",style: TextStyle(backgroundColor: Colors.white)),
                ),
              ])));
        });
  }
}

class HelpDialog {
  BingoModel client;
  String helpTxt;

  HelpDialog(this.client, this.helpTxt);

  Future<void> raise() async {
    if (zugAppNavigatorKey.currentContext == null) return;
    return showDialog<void>(
        context: zugAppNavigatorKey.currentContext!,
        builder: (BuildContext context) {
          return SimpleDialog(
              backgroundColor: Colors.cyan,
              children: [
                Text(helpTxt),
                HelpModeDialogOption(client),
                SimpleDialogOption(
                  onPressed: () => Navigator.pop(context),
                  child: const Text("Return",style: TextStyle(backgroundColor: Colors.white)),
                ),
          ]);
        });
  }
}

class HelpModeDialogOption extends StatefulWidget {
  final BingoModel client;
  const HelpModeDialogOption(this.client,{super.key});
  @override
  State<StatefulWidget> createState() => HelpModeDialogOptionState();
}

class HelpModeDialogOptionState extends State<HelpModeDialogOption> {
  @override
  Widget build(BuildContext context) {
    return SimpleDialogOption(
      onPressed: () {
        setState(() => widget.client.setHelpMode(!widget.client.helpMode));
      },
      child: Text("${widget.client.helpMode ? 'Deactivate' : 'Activate'} Help Mode",style: const TextStyle(backgroundColor: Colors.lime)),
    );
  }
}

class RematchPanel extends StatelessWidget {
  final BingoModel model;
  const RematchPanel(this.model, {super.key});

  @override
  Widget build(BuildContext context) {
    final offer = model.rematch;
    if (offer == null) return const SizedBox.shrink();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          StreamBuilder(                                   // ticks the countdown once a second
            stream: Stream.periodic(const Duration(seconds: 1)),
            builder: (_, __) => Text("Rematch? (${offer.secondsLeft}s)"),
          ),
          const SizedBox(width: 12),
          FilledButton(onPressed: () => model.answerRematch(true), child: const Text("Rematch")),
          const SizedBox(width: 8),
          OutlinedButton(onPressed: () => model.answerRematch(false), child: const Text("Decline")),
        ]),
      ),
    );
  }
}

