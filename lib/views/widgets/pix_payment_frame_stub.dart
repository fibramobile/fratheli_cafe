import 'package:flutter/material.dart';

const bool supportsPixPaymentFrame = false;

class PixPaymentFrame extends StatelessWidget {
  final Uri uri;

  const PixPaymentFrame({super.key, required this.uri});

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
