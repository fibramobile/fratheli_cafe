// dart:html evita acrescentar dependências ao projeto atual (Flutter Web JS).
// ignore_for_file: deprecated_member_use, avoid_web_libraries_in_flutter

import 'dart:html' as html;

import 'package:flutter/material.dart';

const bool supportsPixPaymentFrame = true;

class PixPaymentFrame extends StatelessWidget {
  final Uri uri;

  const PixPaymentFrame({super.key, required this.uri});

  @override
  Widget build(BuildContext context) {
    return HtmlElementView.fromTagName(
      tagName: 'iframe',
      onElementCreated: (Object element) {
        final frame = element as html.IFrameElement;
        frame.title = 'Pagamento Pix Frathéli';
        frame.style
          ..width = '100%'
          ..height = '100%'
          ..border = '0';
        frame.setAttribute('allow', 'clipboard-write');
        frame.src = uri.toString();
      },
    );
  }
}
