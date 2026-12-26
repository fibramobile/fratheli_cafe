import 'package:flutter_test/flutter_test.dart';
import 'package:fratheli_cafe_web/controllers/cart_controller.dart';
import 'package:fratheli_cafe_web/models/product.dart';

Product sample() => Product.fromJson({
  'sku': 'CAFE-250',
  'name': '250g',
  'pricingName': 'Café teste',
  'fallbackPrice': 28,
  'originalPrice': 35,
  'weightOptions': [
    {'grams': 500, 'price': 50, 'sku': 'CAFE-500'},
    {'grams': 1000, 'price': 95, 'sku': 'CAFE-1000'},
    {'grams': 1000, 'price': -1, 'sku': 'INVALID'},
  ],
});

void main() {
  test('moagem vazia explícita é preservada e ausente mantém compatibilidade', () {
    final honey = Product.fromJson({
      'sku': 'MEL', 'name': '50ml', 'fallbackPrice': 20,
      'grindOptions': [], 'defaultGrind': null,
    });
    expect(honey.grindOptions, isEmpty);
    expect(honey.purchasableWeights.single.grindOptions, isEmpty);
    expect(sample().grindOptions, ['Grão', 'Moído']);
    final cart = CartController();
    cart.addProduct(honey, '');
    cart.addProduct(honey, '');
    expect(cart.items.single.quantity, 2);
    expect(cart.subtotal, 40);
    expect(cart.buildWhatsMessage(), isNot(contains('()')));
    cart.dispose();
  });
  test('preços, pesos e SKUs independentes', () {
    final base = sample();
    final options = base.purchasableWeights;
    expect(options.map((p) => p.grams), [250, 500, 1000]);
    expect(options.map((p) => p.price), [28.0, 50.0, 95.0]);
    expect(options.last.name, 'Café teste - 1 kg');
    expect(options.last.parentSku, base.sku);
    expect(options.last.originalPrice, isNull);
  });

  test('sacola separa peso e moagem e soma corretamente', () {
    final options = sample().purchasableWeights;
    final cart = CartController();
    cart.addProduct(options.first, 'Moído');
    cart.addProduct(options.last, 'Moído');
    cart.addProduct(options.last, 'Grão');
    expect(cart.items.length, 3);
    expect(cart.subtotal, 218.0);
    cart.changeQty(options.last.sku, 'Moído', 1);
    expect(cart.subtotal, 313.0);
    expect(cart.totalItems, 4);
    cart.dispose();
  });

  test('produto legado de 1 kg mantém uma única opção', () {
    final legacy = Product.fromJson({
      'sku': 'LEGADO', 'name': '1kg', 'fallbackPrice': 95,
    });
    expect(legacy.purchasableWeights.length, 1);
    expect(legacy.grams, 1000);
  });

  test('mel e drip sem variações mantêm um único item', () {
    for (final size in ['50ml', '10g', '30g']) {
      final product = Product.fromJson({
        'sku': size, 'name': size, 'fallbackPrice': 15,
        'weightOptions': [{'grams': 1000, 'price': 90, 'sku': 'invalid'}],
      });
      expect(product.purchasableWeights.length, 1);
    }
  });
}
