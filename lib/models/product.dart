class WeightOption {
  final int grams;
  final double price;
  final String sku;
  final double? originalPrice;
  final String? imagePath;

  const WeightOption({
    required this.grams,
    required this.price,
    required this.sku,
    this.originalPrice,
    this.imagePath,
  });

  static const allowed = [250, 500, 1000];

  static String label(int grams) => grams == 1000 ? '1 kg' : '$grams g';

  static int? parseGrams(String? value) {
    final match = RegExp(r'(\d+(?:[.,]\d+)?)\s*(kg|g)$',
        caseSensitive: false).firstMatch((value ?? '').trim());
    if (match == null) return null;
    final number = double.tryParse(match.group(1)!.replaceAll(',', '.'));
    if (number == null || !number.isFinite || number <= 0) return null;
    return (number * (match.group(2)!.toLowerCase() == 'kg' ? 1000 : 1)).round();
  }

  static List<WeightOption> fromList(dynamic raw) {
    if (raw is! List) return const [];
    final options = <WeightOption>[];
    final usedGrams = <int>{};
    final usedSkus = <String>{};
    for (final item in raw.whereType<Map>()) {
      final grams = int.tryParse(item['grams'].toString());
      final price = double.tryParse(item['price'].toString());
      final sku = (item['sku'] ?? '').toString().trim();
      final original = double.tryParse(item['originalPrice'].toString());
      if (grams == null || !allowed.contains(grams) ||
          price == null || !price.isFinite || price <= 0 ||
          sku.isEmpty || usedGrams.contains(grams) || usedSkus.contains(sku)) {
        continue;
      }
      usedGrams.add(grams);
      usedSkus.add(sku);
      options.add(WeightOption(grams: grams, price: price, sku: sku,
        imagePath: item['imagePath']?.toString(),
        originalPrice: original != null && original.isFinite && original > price
            ? original : null));
    }
    return options;
  }

  Map<String, dynamic> toJson() => {
    'grams': grams, 'price': price, 'sku': sku,
    if (originalPrice != null) 'originalPrice': originalPrice,
    if (imagePath != null && imagePath!.isNotEmpty) 'imagePath': imagePath,
  };
}

class Product {
  final String sku;
  final String name;
  final String description;
  final String imagePath;
  final String imageVersion;

  final double price;
  final double? originalPrice;

  final String tag;
  final bool tagAlt;
  final String meta;
  final bool inStock;

  final String? pricingName;    // 🔥 novo campo mantido!
  final double weightKg;
  final double heightCm;
  final double widthCm;
  final double lengthCm;

  final String? size;
  final List<String> grindOptions;
  final String? defaultGrind;
  final String? stockKey;
  final List<WeightOption> weightOptions;
  final String? parentSku;

  int? get grams => WeightOption.parseGrams(size) ?? WeightOption.parseGrams(name);
  int get freightUnits {
    final net = grams ?? (weightKg * 1000).round();
    final units = (net / 250).ceil();
    return units < 1 ? 1 : units;
  }
  double get freightWeightKg => freightUnits * 0.30;

  List<Product> get purchasableWeights {
    final options = <Product>[this];
    if (!WeightOption.allowed.contains(grams)) return options;
    for (final option in weightOptions) {
      if (option.grams == grams || option.sku == sku) continue;
      final title = (pricingName ?? '').trim();
      final baseName = title.isNotEmpty ? title : name.replaceFirst(
        RegExp(r'\s*-?\s*\d+(?:[.,]\d+)?\s*(?:kg|g)\s*$', caseSensitive: false), '').trim();
      options.add(Product(
        sku: option.sku, parentSku: sku,
        name: '$baseName - ${WeightOption.label(option.grams)}',
        description: description,
        imagePath: (option.imagePath ?? '').isNotEmpty ? option.imagePath! : imagePath,
        imageVersion: imageVersion,
        price: option.price, originalPrice: option.originalPrice,
        tag: tag, tagAlt: tagAlt, meta: meta, inStock: inStock,
        pricingName: pricingName, weightKg: option.grams / 1000,
        heightCm: heightCm, widthCm: widthCm, lengthCm: lengthCm,
        size: WeightOption.label(option.grams),
        grindOptions: grindOptions, defaultGrind: defaultGrind, stockKey: stockKey,
      ));
    }
    options.sort((a, b) => (a.grams ?? 0).compareTo(b.grams ?? 0));
    return options;
  }

  double get minimumPrice => purchasableWeights.map((p) => p.price)
      .reduce((a, b) => a < b ? a : b);


  const Product({
    required this.sku,
    required this.name,
    required this.description,
    required this.imagePath,
    this.imageVersion = '',
    required this.price,
    this.originalPrice,
    required this.tag,
    required this.tagAlt,
    required this.meta,
    this.inStock = true,
    this.pricingName,     // 👈 novo
    this.weightKg = 0.25,
    this.heightCm = 8,
    this.widthCm = 14,
    this.lengthCm = 20,
    this.size,
    this.grindOptions = const [],
    this.defaultGrind,
    this.stockKey,
    this.weightOptions = const [],
    this.parentSku,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    final rawName = json['name'] ?? '';
    final pricingName = json['pricingName'] ?? '';

    final displayName = pricingName.isNotEmpty
        ? '$pricingName - $rawName'
        : rawName;

    final grindList = (json['grindOptions'] as List?)
        ?.whereType<String>()
        .toList() ??
        const [];

    return Product(
      sku: json['sku'] ?? '',
      name: displayName, // 🔥 título completo
      description: json['description'] ?? '',
      imagePath: json['imagePath'] ?? '',
      imageVersion: json['imageVersion']?.toString() ?? '',
      price: (json['price'] ?? json['fallbackPrice'] ?? 0).toDouble(),
      originalPrice: json['originalPrice'] != null
          ? (json['originalPrice'] as num).toDouble()
          : null,
      tag: json['tag'] ?? '',
      tagAlt: json['tagAlt'] ?? false,
      meta: json['meta'] ?? '',
      inStock: json['inStock'] ?? true,
      pricingName: pricingName, // 🔥 armazenado!
      weightKg: (json['weightKg'] as num?)?.toDouble() ??
          (WeightOption.parseGrams(json['size']?.toString() ?? rawName.toString()) ?? 250) / 1000,
      heightCm: (json['heightCm'] ?? 8).toDouble(),
      widthCm: (json['widthCm'] ?? 14).toDouble(),
      lengthCm: (json['lengthCm'] ?? 20).toDouble(),
      size: json['size'],
      grindOptions: grindList,
      defaultGrind: json['defaultGrind'],
      stockKey: json['stockKey'],
      weightOptions: WeightOption.fromList(json['weightOptions']),
    );
  }
}
