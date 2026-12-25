import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../models/product.dart';
import '../../theme/fratheli_colors.dart';
import '../../utils/formatters.dart';
import 'catalog_product_image.dart';

class PromotionCarousel extends StatefulWidget {
  final List<Product> products;
  final bool mobileStorefront;
  final ValueChanged<Product?> onSelect;

  const PromotionCarousel({
    super.key,
    required this.products,
    this.mobileStorefront = false,
    required this.onSelect,
  });

  @override
  State<PromotionCarousel> createState() => _PromotionCarouselState();
}

class _PromotionCarouselState extends State<PromotionCarousel> {
  static const _slideCount = 3;
  final _controller = PageController();
  Timer? _timer;
  int _index = 0;
  bool _paused = false;
  bool _pointerDown = false;
  bool _moving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _scheduleRotation();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _scheduleRotation() {
    _timer?.cancel();
    if (_paused || _pointerDown || MediaQuery.disableAnimationsOf(context)) {
      return;
    }
    _timer = Timer(const Duration(seconds: 7), () => _goTo(_index + 1));
  }

  Future<void> _goTo(int index) async {
    if (!_controller.hasClients || _moving) {
      _scheduleRotation();
      return;
    }
    _timer?.cancel();
    final target = index % _slideCount;
    if (index != target || MediaQuery.disableAnimationsOf(context)) {
      _controller.jumpToPage(target);
    } else {
      _moving = true;
      try {
        await _controller.animateToPage(
          target,
          duration: const Duration(milliseconds: 420),
          curve: Curves.easeOutCubic,
        );
      } finally {
        _moving = false;
      }
    }
    if (mounted) _scheduleRotation();
  }

  @override
  Widget build(BuildContext context) {
    final available = widget.products.where((product) => product.inStock);
    final products = [
      ...available.where(_hasOffer),
      ...available.where((product) => !_hasOffer(product)),
    ].take(_slideCount).toList();

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 650;
        return Column(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: SizedBox(
                height: widget.mobileStorefront ? 248 : (compact ? 390 : 340),
                child: Listener(
                  onPointerDown: (_) {
                    _pointerDown = true;
                    _scheduleRotation();
                  },
                  onPointerUp: (_) {
                    _pointerDown = false;
                    _scheduleRotation();
                  },
                  onPointerCancel: (_) {
                    _pointerDown = false;
                    _scheduleRotation();
                  },
                  child: PageView.builder(
                    controller: _controller,
                    itemCount: _slideCount,
                    onPageChanged: (index) => setState(() => _index = index),
                    itemBuilder: (context, index) {
                      final product =
                          index < products.length ? products[index] : null;
                      return _PromotionSlide(
                        product: product,
                        index: index,
                        compact: compact,
                        mobileStorefront: widget.mobileStorefront,
                        onSelect: () => widget.onSelect(product),
                      );
                    },
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _control(Icons.chevron_left, 'Destaque anterior',
                    () => _goTo(_index - 1)),
                for (var index = 0; index < _slideCount; index++)
                  Semantics(
                    selected: index == _index,
                    child: IconButton(
                      tooltip: 'Ver destaque ${index + 1}',
                      onPressed: () => _goTo(index),
                      icon: AnimatedContainer(
                        duration: MediaQuery.disableAnimationsOf(context)
                            ? Duration.zero
                            : const Duration(milliseconds: 200),
                        width: index == _index ? 23 : 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: index == _index
                              ? FratheliColors.gold2
                              : FratheliColors.muted,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  ),
                _control(Icons.chevron_right, 'Próximo destaque',
                    () => _goTo(_index + 1)),
                if (!MediaQuery.disableAnimationsOf(context))
                  _control(
                    _paused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                    _paused ? 'Retomar rotação' : 'Pausar rotação',
                    () {
                      setState(() => _paused = !_paused);
                      _scheduleRotation();
                    },
                  ),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _control(IconData icon, String tooltip, VoidCallback onPressed) {
    return IconButton(
      tooltip: tooltip,
      color: FratheliColors.cream,
      onPressed: onPressed,
      icon: Icon(icon),
    );
  }
}

bool _hasOffer(Product product) =>
    product.originalPrice != null && product.originalPrice! > product.price;

class _PromotionSlide extends StatelessWidget {
  final Product? product;
  final int index;
  final bool compact;
  final bool mobileStorefront;
  final VoidCallback onSelect;

  const _PromotionSlide({
    required this.product,
    required this.index,
    required this.compact,
    required this.mobileStorefront,
    required this.onSelect,
  });

  static const _titles = [
    'Microlotes da safra',
    'Café com mel de abelhas nativas',
    'Cafés das Montanhas Capixabas',
  ];

  @override
  Widget build(BuildContext context) {
    final coffee = product;
    final hasOffer = coffee != null && _hasOffer(coffee);
    final photo = Image.asset(
      index == 1
          ? 'assets/premium/processo-mel.jpg'
          : 'assets/premium/hero-fratheli.jpg',
      fit: BoxFit.cover,
      alignment: index == 2 ? Alignment.centerRight : Alignment.center,
      excludeFromSemantics: true,
      errorBuilder: (_, __, ___) => const Center(
        child: Icon(Icons.coffee_outlined,
            color: FratheliColors.gold2, size: 56),
      ),
    );

    final visual = ColoredBox(
      color: FratheliColors.espresso2,
      child: SizedBox.expand(
        child: coffee == null
            ? photo
            : CatalogProductImage(
                product: coffee,
                fallback: photo,
                fit: BoxFit.contain,
              ),
      ),
    );

    final copy = ColoredBox(
      color: FratheliColors.espresso2,
      child: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: mobileStorefront ? 12 : (compact ? 18 : 36),
              vertical: compact ? 12 : 20,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: constraints.maxHeight - (compact ? 24 : 40),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (hasOffer)
                    const Text(
                      'EM OFERTA',
                      style: TextStyle(
                        color: FratheliColors.gold2,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.5,
                      ),
                    ),
                  Text(
                    coffee?.name ?? _titles[index],
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.libreCaslonDisplay(
                      color: FratheliColors.paper,
                      fontSize: mobileStorefront ? 26 : (compact ? 32 : 50),
                      height: 1.03,
                    ),
                  ),
                  if (hasOffer && coffee != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Wrap(
                        spacing: 10,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            brl(coffee.originalPrice!),
                            semanticsLabel: 'De ${brl(coffee.originalPrice!)}',
                            style: const TextStyle(
                              color: FratheliColors.cream,
                              decoration: TextDecoration.lineThrough,
                            ),
                          ),
                          Text(
                            brl(coffee.price),
                            semanticsLabel: 'Por ${brl(coffee.price)}',
                            style: const TextStyle(
                              color: FratheliColors.gold2,
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if ((coffee.size ?? '').trim().isNotEmpty)
                            Text(
                              coffee.size!,
                              style: const TextStyle(
                                  color: FratheliColors.cream),
                            ),
                        ],
                      ),
                    )
                  else if ((coffee?.meta ?? '').trim().isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        coffee!.meta,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: FratheliColors.cream),
                      ),
                    ),
                  const SizedBox(height: 10),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: FratheliColors.gold2,
                      foregroundColor: FratheliColors.espresso,
                    ),
                    onPressed: onSelect,
                    child: Text(coffee == null ? 'Ver cafés' : 'Ver café'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );

    if (compact && !mobileStorefront) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(flex: 4, child: visual),
          Expanded(flex: 5, child: copy),
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(flex: mobileStorefront ? 6 : 5, child: copy),
        Expanded(flex: mobileStorefront ? 5 : 6, child: visual),
      ],
    );
  }
}
