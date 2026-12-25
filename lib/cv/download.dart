// ignore_for_file: deprecated_member_use, avoid_web_libraries_in_flutter
import 'dart:async';
import 'dart:html' as html;
import 'dart:typed_data';

void downloadPdf(Uint8List bytes, String name) {
  final url = html.Url.createObjectUrlFromBlob(html.Blob([bytes], 'application/pdf'));
  final link = html.AnchorElement(href: url)..download = name;
  html.document.body!.append(link);
  link.click();
  link.remove();
  Timer(const Duration(minutes: 1), () => html.Url.revokeObjectUrl(url));
}
