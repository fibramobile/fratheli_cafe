import 'package:flutter/material.dart';

import '../../models/product.dart';
import '../../theme/fratheli_colors.dart';

class CatalogProductImage extends StatelessWidget {
  final Product product;
  final Widget fallback;
  final BoxFit fit;

  const CatalogProductImage({
    super.key,
    required this.product,
    required this.fallback,
    this.fit = BoxFit.cover,
  });

  @override
  Widget build(BuildContext context) {
    final path = product.imagePath.trim();
    if (path.isEmpty) return fallback;
    if (path.startsWith('assets/')) {
      return Image.asset(
        path,
        fit: fit,
        alignment: Alignment.center,
        filterQuality: FilterQuality.high,
        errorBuilder: (_, __, ___) => fallback,
      );
    }

    const base = 'https://smapps.16mb.com/fratheli/app/products/';
    final rawUrl = path.startsWith('http')
        ? path
        : Uri.parse(base)
            .resolve(path.startsWith('/') ? path.substring(1) : path)
            .toString();
    final uri = Uri.parse(rawUrl);
    final version = product.imageVersion.trim();
    final url = version.isEmpty
        ? rawUrl
        : uri
            .replace(queryParameters: {...uri.queryParameters, 'v': version})
            .toString();

    return Image.network(
      url,
      fit: fit,
      alignment: Alignment.center,
      filterQuality: FilterQuality.high,
      webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return const Center(
          child: CircularProgressIndicator(
            color: FratheliColors.cherry,
            strokeWidth: 2,
          ),
        );
      },
      errorBuilder: (_, __, ___) => fallback,
    );
  }
}
