import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme/fratheli_colors.dart';
import 'widgets/pix_payment_frame.dart';
import 'widgets/premium_app_bar.dart';

/// Exibe a página de Pix já utilizada pela Frathéli sem recriar o pedido
/// nem gerar códigos de pagamento no cliente.
class PixPaymentPage extends StatelessWidget {
  final String orderCode;

  const PixPaymentPage({super.key, required this.orderCode});

  Uri get _paymentUri => Uri.https(
        'frathelicafe.com.br',
        '/pagamento_order.html',
        {'orderId': orderCode},
      );

  Future<void> _openPayment(BuildContext context) async {
    try {
      // A opção de contingência abre na mesma aba em Flutter Web.
      if (await launchUrl(_paymentUri, webOnlyWindowName: '_self')) return;
    } catch (_) {
      // O cliente ainda pode copiar o link.
    }
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Não foi possível abrir. Copie o link do Pix.')),
    );
  }

  Future<void> _copyLink(BuildContext context) async {
    try {
      await Clipboard.setData(ClipboardData(text: _paymentUri.toString()));
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Link do Pix copiado.')),
      );
    } catch (_) {
      if (!context.mounted) return;
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Link do Pix'),
          content: SelectableText(_paymentUri.toString()),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Fechar'),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final phone = MediaQuery.sizeOf(context).width < 600;

    return Scaffold(
      backgroundColor: FratheliColors.paper,
      appBar: const PremiumAppBar(),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1000),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                phone ? 12 : 24, 12, phone ? 12 : 24, 8,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Pagamento via Pix',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  Text(
                    'Pedido $orderCode · Acompanhe a confirmação em Meus pedidos.',
                    style: const TextStyle(color: FratheliColors.muted, fontSize: 13),
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: supportsPixPaymentFrame
                        ? DecoratedBox(
                            decoration: BoxDecoration(
                              color: FratheliColors.surface,
                              border: Border.all(color: FratheliColors.border),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(1),
                              child: PixPaymentFrame(uri: _paymentUri),
                            ),
                          )
                        : const Center(
                            child: Text(
                              'Seu pedido foi registrado. Abra o pagamento para '
                              'consultar o QR Code e o Pix copia e cola.',
                              textAlign: TextAlign.center,
                            ),
                          ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    children: [
                      TextButton(
                        onPressed: () => _openPayment(context),
                        child: Text(supportsPixPaymentFrame
                            ? 'Pix não carregou? Abrir nesta aba'
                            : 'Abrir pagamento Pix'),
                      ),
                      TextButton(
                        onPressed: () => _copyLink(context),
                        child: const Text('Copiar link'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
