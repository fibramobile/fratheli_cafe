import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import '../../services/auth_service.dart';

class ResumeCardPayment extends StatefulWidget {
  final String orderCode;
  const ResumeCardPayment({super.key, required this.orderCode});

  static bool available(String code, String payment, String shipping) =>
      const bool.fromEnvironment('FRATHELI_CARD_COMMERCIAL') &&
      RegExp(r'^ord_card_[a-f0-9]{20}$').hasMatch(code) &&
      payment.trim().toUpperCase() == 'AGUARDANDO_PAGAMENTO' &&
      shipping.trim().toUpperCase() == 'AGUARDANDO_PAGAMENTO';

  @override
  State<ResumeCardPayment> createState() => _ResumeCardPaymentState();
}

class _ResumeCardPaymentState extends State<ResumeCardPayment> {
  bool _busy = false;
  static const int _previewUser = int.fromEnvironment('FRATHELI_CARD_PREVIEW_USER', defaultValue: 0);
  bool _visible = _previewUser == 0;

  @override
  void initState() {
    super.initState();
    if (_previewUser != 0) _loadAccount();
  }

  Future<void> _loadAccount() async {
    try {
      final user = await AuthService.getUser();
      final token = await AuthService.getToken();
      if (mounted) setState(() => _visible = token != null && token.isNotEmpty && user?['id']?.toString() == _previewUser.toString());
    } catch (_) {
      if (mounted) setState(() => _visible = false);
    }
  }

  Future<void> _resume() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final token = await AuthService.getToken();
      if (token == null || token.isEmpty) {
        throw Exception('Entre na sua conta novamente.');
      }
      final response = await http.post(
        Uri.https('frathelicafe.com.br', '/mercadopago_checkout_resume_comercial.php'),
        headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json', 'Accept': 'application/json'},
        body: jsonEncode({'order_code': widget.orderCode}),
      ).timeout(const Duration(seconds: 55));
      final dynamic data = jsonDecode(utf8.decode(response.bodyBytes));
      if (response.statusCode != 200 || data is! Map || data['ok'] != true) {
        final message = data is Map ? data['message'] : null;
        throw Exception(message is String ? message : 'Não foi possível retomar o pagamento.');
      }
      final target = data['checkout_url'];
      final uri = target is String ? Uri.tryParse(target) : null;
      if (uri == null || uri.scheme != 'https' || uri.host != 'frathelicafe.com.br' ||
          uri.hasPort || uri.userInfo.isNotEmpty || uri.path != '/mercadopago_checkout_comercial.php' ||
          uri.queryParameters['order'] != widget.orderCode ||
          !RegExp(r'^[a-f0-9]{64}$').hasMatch(uri.queryParameters['ticket'] ?? '')) {
        throw Exception('Endereço de pagamento inválido.');
      }
      if (!mounted) return;
      final opened = await launchUrl(uri, webOnlyWindowName: '_self');
      if (!opened) throw Exception('Não foi possível abrir a página de pagamento.');
    } catch (error) {
      if (!mounted) return;
      final message = error is FormatException
          ? 'Não foi possível retomar o pagamento. Tente novamente.'
          : error.toString().replaceFirst('Exception: ', '');
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => !_visible ? const SizedBox.shrink() : ElevatedButton.icon(
    onPressed: _busy ? null : _resume,
    icon: _busy
        ? const SizedBox(width: 15, height: 15, child: CircularProgressIndicator(strokeWidth: 2))
        : const Icon(Icons.credit_card, size: 18),
    label: Text(_busy ? 'Abrindo...' : 'Pagar com cartão'),
  );
}
