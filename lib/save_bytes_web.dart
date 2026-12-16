import 'dart:async';
import 'dart:typed_data';
import 'package:universal_html/html.dart' as html;

Future<String> saveBytes(Uint8List bytes, String fileName, String mimeType) async {
  final url = html.Url.createObjectUrlFromBlob(html.Blob([bytes], mimeType));
  final link = html.AnchorElement(href: url)
    ..download = fileName
    ..style.display = 'none';
  html.document.body!.append(link);
  link.click();
  link.remove();
  Timer(const Duration(seconds: 30), () => html.Url.revokeObjectUrl(url));   // give the download time to start
  return 'Downloaded $fileName';
}
