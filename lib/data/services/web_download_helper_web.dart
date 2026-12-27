import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

void triggerBrowserDownload(String url, String fileName) {
  final anchor = web.HTMLAnchorElement()
    ..href = url
    ..download = fileName
    ..rel = 'noopener'
    ..target = '_blank';
  web.document.body?.appendChild(anchor);
  anchor.click();
  anchor.remove();
}

void saveBytesInBrowser(List<int> bytes, String fileName) {
  final blob = web.Blob(
    <JSAny>[Uint8List.fromList(bytes).toJS].toJS,
    web.BlobPropertyBag(type: 'application/octet-stream'),
  );
  final url = web.URL.createObjectURL(blob);
  final anchor = web.HTMLAnchorElement()
    ..href = url
    ..download = fileName;
  web.document.body?.appendChild(anchor);
  anchor.click();
  anchor.remove();
  // A browser may start reading the object URL after click() returns, so
  // revoking it at once can cancel the save.
  Timer(const Duration(minutes: 1), () => web.URL.revokeObjectURL(url));
}
