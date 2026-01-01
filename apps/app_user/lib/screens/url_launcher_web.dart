// Web implementation using dart:html
import 'dart:async';
import 'dart:html' as html;

Future<bool> launchUrl(Uri uri) async {
  try {
    html.window.open(uri.toString(), '_blank');
    return true;
  } catch (e) {
    return false;
  }
}

