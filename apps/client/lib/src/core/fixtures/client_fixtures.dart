import 'dart:convert';
import 'dart:math';

import 'package:durra_core/durra_core.dart';
import 'package:flutter/services.dart';

/// The customer API in memory, for running without a backend
/// (`API_BASE_URL=fixtures`, BUILD-PLAN §11).
///
/// Answers in the shapes of `docs/handoffs/2026-12-16-1856-customer-api.md`
/// from the website's demo catalogue. State lives for one run.
///
/// Demo account: `+201001234567` / `password`. Every verification code is `123456`.
class ClientFixtures extends FixtureService {
  ClientFixtures._(this._store, {required this.locale, super.latency, super.hooks}) {
    _seed();
    _routesApp();
    _routesCatalog();
    _routesCart();
    _routesAuth();
    _routesAccount();
    _routesOrders();
    _routesContent();
  }

  static const demoPhone = '+201001234567';
  static const demoPassword = 'password';
  static const demoCode = '123456';
  static const _perPage = 12;
  static const _maxQuantity = 10;

  static Future<ClientFixtures> load({required String Function() locale, ApiHooks? hooks, Duration? latency}) async {
    final raw = await rootBundle.loadString('assets/fixtures/store.json');
    return ClientFixtures._(
      jsonDecode(raw) as Map<String, dynamic>,
      locale: locale,
      hooks: hooks,
      latency: latency ?? const Duration(milliseconds: 380),
    );
  }

  /// `ar` or `en`: the language the answers are in.
  final String Function() locale;
  final Map<String, dynamic> _store;

  // ---------------------------------------------------------------- state

  final Map<int, _User> _users = {};
  final Map<String, int> _tokens = {};
  final Map<String, _Cart> _carts = {};
  final Map<String, Set<int>> _wishlists = {};
  final Map<int, List<Map<String, Object?>>> _addresses = {};
  final List<_Order> _orders = [];
  final Map<String, Map<String, Object?>> _reviews = {};
  final Map<String, String> _verifications = {};

  /// Sign-ins waiting for a code: token → (user, wrong codes).
  final Map<String, (int, int)> _challenges = {};
  int _nextId = 5000;
  int _nextReference = 7;

  List<Map<String, dynamic>> get _products => (_store['products'] as List).cast<Map<String, dynamic>>();
  List<Map<String, dynamic>> get _categories => (_store['categories'] as List).cast<Map<String, dynamic>>();
  List<Map<String, dynamic>> get _brands => (_store['brands'] as List).cast<Map<String, dynamic>>();
  List<Map<String, dynamic>> get _governorates => (_store['governorates'] as List).cast<Map<String, dynamic>>();
  Map<String, dynamic> get _settings => _store['store'] as Map<String, dynamic>;
  int get _threshold => _settings['freeShippingThreshold'] as int;

  void _seed() {
    final demo = _User(id: 1, name: 'أحمد محمود', email: 'ahmed@example.com', phone: demoPhone, password: demoPassword);
    _users[1] = demo;
    _addresses[1] = [
      {
        'id': 1,
        'label': 'المنزل',
        'recipient': demo.name,
        'phone': demoPhone,
        'governorateId': 1,
        'city': 'مدينة نصر',
        'street': '١٤ شارع مكرم عبيد',
        'building': 'عمارة ٣، شقة ١٢',
        'notes': null,
        'isDefault': true,
        'latitude': null,
        'longitude': null,
      },
    ];
    final now = DateTime.now();
    _orders.addAll([
      _Order.seeded(
        reference: 'AD202600006',
        userId: 1,
        placedAt: now.subtract(const Duration(hours: 5)),
        status: 'out_for_delivery',
        lines: [_line(_bySlug('galaxy-s24-ultra') ?? _products[1], quantity: 1)],
        governorateId: 1,
        paymentMethod: 'cod',
      ),
      _Order.seeded(
        reference: 'AD202600004',
        userId: 1,
        placedAt: now.subtract(const Duration(days: 9)),
        status: 'delivered',
        lines: [_line(_products.first, quantity: 1), _line(_products[5], quantity: 2)],
        governorateId: 1,
        paymentMethod: 'card',
      ),
      _Order.seeded(
        reference: 'AD202600002',
        userId: 1,
        placedAt: now.subtract(const Duration(days: 30)),
        status: 'cancelled',
        lines: [_line(_products[10], quantity: 1)],
        governorateId: 2,
        paymentMethod: 'cod',
      ),
    ]);
    for (final order in _orders) {
      final cart = _Cart()..lines.addAll(order.lines);
      order.totals = _totals(_subtotal(cart), null, _governorate(order.governorateId));
    }
  }

  // ---------------------------------------------------------------- helpers

  String _t(Object? value) {
    if (value is Map) return '${value[locale()] ?? value['en'] ?? ''}';
    return '${value ?? ''}';
  }

  Map<String, dynamic>? _bySlug(String slug) {
    for (final p in _products) {
      if (p['slug'] == slug) return p;
    }
    return null;
  }

  Map<String, dynamic> _requireProduct(String slug) => _bySlug(slug) ?? (throw FixtureResponse.notFound);

  Map<String, dynamic> _brandOf(Map<String, dynamic> p) => _brands.firstWhere((b) => b['id'] == p['brand']);
  Map<String, dynamic> _categoryOf(Map<String, dynamic> p) => _categories.firstWhere((c) => c['id'] == p['category']);
  List<Map<String, dynamic>> _variants(Map<String, dynamic> p) => (p['variants'] as List).cast<Map<String, dynamic>>();

  Map<String, dynamic>? _governorate(int? id) {
    for (final g in _governorates) {
      if (g['id'] == id) return g;
    }
    return null;
  }

  (Map<String, dynamic>, Map<String, dynamic>)? _variant(int id) {
    for (final p in _products) {
      for (final v in _variants(p)) {
        if (v['id'] == id) return (p, v);
      }
    }
    return null;
  }

  Map<String, dynamic> _cheapest(Map<String, dynamic> p) {
    final variants = _variants(p);
    final inStock = variants.where((v) => (v['stock'] as int) > 0).toList();
    final pool = inStock.isEmpty ? variants : inStock;
    return pool.reduce((a, b) => (a['price'] as int) <= (b['price'] as int) ? a : b);
  }

  int _minPrice(Map<String, dynamic> p) => _variants(p).map((v) => v['price'] as int).reduce(min);
  bool _inStock(Map<String, dynamic> p) => _variants(p).any((v) => (v['stock'] as int) > 0);
  Map<String, Object?> _image(Map<String, dynamic> p) => {'src': p['image'], 'srcset': ''};
  List<String> _badges(Map<String, dynamic> p) => (p['badges'] as List? ?? const []).cast<String>();

  Map<String, Object?> _card(Map<String, dynamic> p) {
    final cheapest = _cheapest(p);
    return {
      'id': p['id'],
      'slug': p['slug'],
      'name': _t(p['name']),
      'brand': _brandOf(p)['name'],
      'art': p['art'],
      'artTone': p['artTone'],
      'image': _image(p),
      'price': cheapest['price'],
      'compareAtPrice': cheapest['compareAtPrice'],
      'defaultVariantId': cheapest['id'],
      'hasManyVariants': _variants(p).length > 1,
      'inStock': _inStock(p),
      'isNew': _badges(p).contains('new'),
      'rating': p['rating'],
      'reviewCount': p['reviewCount'] ?? 0,
    };
  }

  Map<String, Object?> _product(Map<String, dynamic> p) => {
    'id': p['id'],
    'slug': p['slug'],
    'sku': p['sku'],
    'name': _t(p['name']),
    'tagline': _t(p['tagline']),
    'description': _t(p['description']),
    'brand': {'name': _brandOf(p)['name'], 'slug': _brandOf(p)['slug']},
    'category': {'name': _t(_categoryOf(p)['name']), 'slug': _categoryOf(p)['slug']},
    'art': p['art'],
    'artTone': p['artTone'],
    'warrantyMonths': p['warrantyMonths'],
    'badges': _badges(p),
    'images': [_image(p)],
    'variants': [
      for (final v in _variants(p))
        {
          'id': v['id'],
          'sku': v['sku'],
          'label': _t(v['label']),
          'price': v['price'],
          'compareAtPrice': v['compareAtPrice'],
          'stock': v['stock'],
        },
    ],
    'specs': [
      for (final s in (p['specs'] as List).cast<Map<String, dynamic>>()) {'key': _t(s['key']), 'value': _t(s['value'])},
    ],
    'inStock': _inStock(p),
    'rating': p['rating'],
    'reviewCount': p['reviewCount'] ?? 0,
  };

  Map<String, Object?> _category(Map<String, dynamic> c) => {
    'slug': c['slug'],
    'name': _t(c['name']),
    'blurb': _t(c['blurb']),
    'art': c['art'],
    'productCount': _products.where((p) => p['category'] == c['id']).length,
  };

  Map<String, Object?> _brand(Map<String, dynamic> b) => {
    'slug': b['slug'],
    'name': b['name'],
    'description': _t(b['description']),
    'country': b['country'],
    'founded': b['founded'],
    'productCount': _products.where((p) => p['brand'] == b['id']).length,
  };

  Map<String, Object?> _paged(List<Object?> all, int page, {Map<String, Object?> extra = const {}}) {
    final last = max(1, (all.length / _perPage).ceil());
    final current = page.clamp(1, last);
    final items = all.skip((current - 1) * _perPage).take(_perPage).toList();
    return {
      'data': items,
      'links': {
        'first': '?page=1',
        'last': '?page=$last',
        'prev': null,
        'next': current < last ? '?page=${current + 1}' : null,
      },
      'meta': {'current_page': current, 'last_page': last, 'per_page': _perPage, 'total': all.length},
      ...extra,
    };
  }

  /// The signed-in user, or null for a guest.
  _User? _userOf(FixtureCall call) {
    final token = call.token;
    if (token == null) return null;
    final id = _tokens[token] ?? (token.startsWith('fx-1-') ? 1 : null);
    final user = id == null ? null : _users[id];
    if (user == null) throw FixtureResponse.unauthenticated;
    return user;
  }

  _User _requireUser(FixtureCall call) {
    call.requireToken();
    return _userOf(call)!;
  }

  String _ownerKey(FixtureCall call) {
    final user = _userOf(call);
    return user == null ? 'guest' : 'user:${user.id}';
  }

  String _issueToken(_User user) {
    final token = 'fx-${user.id}-${_nextId++}';
    _tokens[token] = user.id;
    return token;
  }

  Map<String, Object?> _me(_User u) => {
    'id': u.id,
    'name': u.name,
    'email': u.email,
    'pendingEmail': u.pendingEmail,
    'phone': u.phone == null ? null : Phone.format(u.phone!),
    'phoneVerified': u.phone != null,
    'phoneParts': _phoneParts(u.phone),
    'hasPassword': u.password != null,
    'signInMethods': [if (u.password != null) 'password' else 'google'],
    'twoFactorEnabled': u.twoFactor,
    'recoveryCodesLeft': u.recoveryCodes.length,
    'locale': u.locale,
    'phoneE164': u.phone,
  };

  // ---------------------------------------------------------------- pricing

  Map<String, Object?> _totals(int subtotal, Map<String, dynamic>? promotion, Map<String, dynamic>? governorate) {
    final threshold = _threshold;
    if (subtotal <= 0) {
      return {
        'subtotal': 0,
        'discount': 0,
        'shipping': governorate == null ? null : 0,
        'total': 0,
        'freeShipping': false,
        'promotionApplied': false,
        'freeShippingThreshold': threshold,
        'freeShippingGap': threshold,
      };
    }
    final applied = promotion != null && subtotal >= (promotion['minSubtotal'] as int);
    final freeShipping = subtotal >= threshold || (applied && promotion['kind'] == 'shipping');
    final shipping = freeShipping ? 0 : governorate?['fee'] as int?;
    final discount = applied && promotion['kind'] == 'percent' ? subtotal * (promotion['value'] as int) ~/ 100 : 0;
    return {
      'subtotal': subtotal,
      'discount': discount,
      'shipping': shipping,
      'total': max(0, subtotal - discount + (shipping ?? 0)),
      'freeShipping': freeShipping,
      'promotionApplied': applied,
      'freeShippingThreshold': threshold,
      'freeShippingGap': max(0, threshold - subtotal),
    };
  }

  Map<String, dynamic>? _promotion(String? code) {
    if (code == null) return null;
    for (final p in (_store['promotions'] as List).cast<Map<String, dynamic>>()) {
      if ((p['code'] as String).toUpperCase() == code.toUpperCase()) return p;
    }
    return null;
  }

  _Cart _cartOf(FixtureCall call) => _carts.putIfAbsent(_ownerKey(call), _Cart.new);

  int _subtotal(_Cart cart) {
    var sum = 0;
    for (final line in cart.lines) {
      final found = _variant(line.variantId);
      if (found == null || (found.$2['stock'] as int) <= 0) continue;
      sum += (found.$2['price'] as int) * line.quantity;
    }
    return sum;
  }

  Map<String, Object?> _cartJson(_Cart cart, {Map<String, dynamic>? governorate}) {
    final promotion = _promotion(cart.promoCode);
    final lines = <Map<String, Object?>>[];
    for (final line in cart.lines) {
      final found = _variant(line.variantId);
      if (found == null) continue;
      final (p, v) = found;
      final stock = v['stock'] as int;
      lines.add({
        'id': line.id,
        'variantId': v['id'],
        'sku': v['sku'],
        'slug': p['slug'],
        'name': _t(p['name']),
        'variantLabel': _variants(p).length > 1 ? _t(v['label']) : null,
        'art': p['art'],
        'artTone': p['artTone'],
        'image': _image(p),
        'unitPrice': v['price'],
        'quantity': line.quantity,
        'maxQuantity': min(stock, _maxQuantity),
        'lineTotal': (v['price'] as int) * line.quantity,
        'available': stock > 0,
      });
    }
    final subtotal = _subtotal(cart);
    return {
      'lines': lines,
      'count': cart.lines.fold<int>(0, (sum, l) => sum + l.quantity),
      'totals': _totals(subtotal, promotion, governorate),
      'promotion': promotion == null
          ? null
          : {
              'code': promotion['code'],
              'description': _t(promotion['description']),
              'applied': subtotal >= (promotion['minSubtotal'] as int),
              'minSubtotal': promotion['minSubtotal'],
            },
    };
  }

  _CartLine _line(Map<String, dynamic> p, {required int quantity}) =>
      _CartLine(id: _nextId++, variantId: _cheapest(p)['id'] as int, quantity: quantity);

  // ---------------------------------------------------------------- routes: app

  void _routesApp() {
    on(
      RequestMethod.get,
      '/config',
      (_) => {
        'minVersion': {'android': '1.0.0', 'ios': '1.0.0'},
        'storeUrl': {'android': null, 'ios': null},
        'updateRequired': false,
        'store': {
          'name': _t(_settings['name']),
          'freeShippingThreshold': _threshold,
          'hotline': _settings['hotline'],
          'whatsapp': _settings['whatsapp'],
          'email': _settings['email'],
          'paymentMethods': _settings['paymentMethods'],
        },
        'signInMethods': ['password'],
      },
    );
    on(RequestMethod.post, '/guest-token', (_) => {'token': 'fx-guest-${_nextId++}'.padRight(40, '0')});
    on(RequestMethod.get, '/home', (_) {
      final featured = _products.where((p) => p['featured'] == true).toList();
      return {
        'spotlight': _card(featured.isNotEmpty ? featured.first : _products.first),
        'featured': [for (final p in featured.take(8)) _card(p)],
        'categories': [for (final c in _categories) _category(c)],
        'brands': [for (final b in _brands) _brand(b)],
      };
    });
  }

  // ---------------------------------------------------------------- routes: catalogue

  void _routesCatalog() {
    on(
      RequestMethod.get,
      '/categories',
      (_) => {
        'data': [for (final c in _categories) _category(c)],
      },
    );
    on(RequestMethod.get, '/brands', (_) {
      final brands = [..._brands]..sort((a, b) => '${a['name']}'.compareTo('${b['name']}'));
      return {
        'data': [for (final b in brands) _brand(b)],
      };
    });

    on(RequestMethod.get, '/products', (call) {
      final q = (call.text('q') ?? '').toLowerCase();
      final category = call.text('category');
      final rawBrands = call.query['brand[]'] ?? call.query['brand'];
      final brands = rawBrands is List ? rawBrands.map((e) => '$e').toList() : [if (rawBrands != null) '$rawBrands'];
      final minPrice = call.integer('min_price');
      final maxPrice = call.integer('max_price');
      final inStock = call.flag('in_stock');
      const sorts = ['featured', 'newest', 'price_asc', 'price_desc', 'relevance'];
      final requested = call.text('sort');
      final sort = sorts.contains(requested) ? requested! : (q.isNotEmpty ? 'relevance' : 'featured');

      bool matchesQuery(Map<String, dynamic> p) {
        if (q.isEmpty) return true;
        final hay = [
          (p['name'] as Map).values.join(' '),
          _brandOf(p)['name'],
          p['sku'],
          (p['tagline'] as Map).values.join(' '),
        ].join(' ').toLowerCase();
        return q.split(RegExp(r'\s+')).every(hay.contains);
      }

      final scoped = _products.where((p) {
        if (category != null && _categoryOf(p)['slug'] != category) return false;
        if (inStock && !_inStock(p)) return false;
        return matchesQuery(p);
      }).toList();

      final filtered = scoped.where((p) {
        final price = _minPrice(p);
        if (minPrice != null && price < minPrice) return false;
        if (maxPrice != null && price > maxPrice) return false;
        if (brands.isNotEmpty && !brands.contains(_brandOf(p)['slug'])) return false;
        return true;
      }).toList();

      switch (sort) {
        case 'newest':
          filtered.sort((a, b) => '${b['createdAt']}'.compareTo('${a['createdAt']}'));
        case 'price_asc':
          filtered.sort((a, b) => _minPrice(a).compareTo(_minPrice(b)));
        case 'price_desc':
          filtered.sort((a, b) => _minPrice(b).compareTo(_minPrice(a)));
        case 'featured':
          filtered.sort((a, b) => (b['featured'] == true ? 1 : 0).compareTo(a['featured'] == true ? 1 : 0));
      }

      final facetBrands = <String, Map<String, Object?>>{};
      for (final p in scoped) {
        final b = _brandOf(p);
        final entry = facetBrands.putIfAbsent(
          b['slug'] as String,
          () => {'slug': b['slug'], 'name': b['name'], 'count': 0},
        );
        entry['count'] = (entry['count']! as int) + 1;
      }
      final prices = scoped.map(_minPrice).toList();
      return _paged(
        [for (final p in filtered) _card(p)],
        call.integer('page') ?? 1,
        extra: {
          'filters': {
            'q': q,
            'category': category,
            'brands': brands,
            'min_price': minPrice,
            'max_price': maxPrice,
            'in_stock': inStock,
            'sort': sort,
          },
          'facets': {
            'brands': facetBrands.values.toList()..sort((a, b) => '${a['name']}'.compareTo('${b['name']}')),
            'minPrice': prices.isEmpty ? null : prices.reduce(min),
            'maxPrice': prices.isEmpty ? null : prices.reduce(max),
          },
        },
      );
    });

    on(RequestMethod.get, '/products/{slug}', (call) {
      final p = _requireProduct(call.params['slug']!);
      final user = _userOf(call);
      Object? form;
      if (user != null) {
        final mine = _reviews['${user.id}:${p['slug']}'];
        form = {'canWrite': _hasReceived(user, p['slug'] as String), 'mine': mine};
      }
      return {'data': _product(p), 'reviewForm': form};
    });

    on(RequestMethod.get, '/products/{slug}/reviews', (call) {
      final p = _requireProduct(call.params['slug']!);
      return _paged(_sampleReviews(p), call.integer('page') ?? 1);
    });
  }

  List<Map<String, Object?>> _sampleReviews(Map<String, dynamic> p) {
    final ar = locale() == 'ar';
    const authorsAr = ['محمد ع.', 'سارة م.', 'كريم ح.', null, 'منى س.', 'يوسف ط.'];
    const authorsEn = ['Mohamed A.', 'Sara M.', 'Karim H.', null, 'Mona S.', 'Youssef T.'];
    const titlesAr = ['جهاز ممتاز', 'التوصيل كان سريع', 'يستحق السعر', 'جيد جدًا', 'خدمة محترمة', 'أنصح به'];
    const titlesEn = [
      'Excellent device',
      'Fast delivery',
      'Worth the price',
      'Very good',
      'Great service',
      'Recommended',
    ];
    const bodiesAr = [
      'وصلني الجهاز في يومين ومتغلف كويس جدًا، والضمان مسجل باسمي.',
      'المندوب كان محترم وكلمني قبل ما يوصل. الجهاز أصلي ١٠٠٪.',
      'الأداء ممتاز والبطارية بتكفي اليوم كله. السعر أقل من أماكن تانية.',
      'كل حاجة تمام، بس كنت أتمنى يكون فيه لون تاني متاح.',
      'اشتريت من الفرع وكانوا متعاونين جدًا وشرحوا لي كل حاجة.',
      'تاني مرة أشتري من الدرة والتجربة ممتازة في المرتين.',
    ];
    const bodiesEn = [
      'Arrived in two days, packed well, and the warranty is registered in my name.',
      'The courier was polite and called before arriving. Genuine device.',
      'Great performance and the battery lasts all day. Better price than elsewhere.',
      'All good, though I wish another colour was available.',
      'Bought it at the branch and the team explained everything patiently.',
      'My second order from Al Durra, and both were excellent.',
    ];
    final count = min(6, (p['reviewCount'] as int? ?? 0));
    final seed = p['id'] as int;
    return [
      for (var i = 0; i < count; i++)
        {
          'id': seed * 100 + i,
          'author': (ar ? authorsAr : authorsEn)[(seed + i) % 6],
          'rating': i == 3 ? 4 : 5 - ((seed + i) % 3 == 0 ? 1 : 0),
          'title': (ar ? titlesAr : titlesEn)[(seed + i) % 6],
          'body': (ar ? bodiesAr : bodiesEn)[(seed * 7 + i) % 6],
          'verified': i.isEven,
          'createdAt': DateTime.now().subtract(Duration(days: 3 + i * 11 + seed % 5)).toIso8601String(),
        },
    ];
  }

  bool _hasReceived(_User user, String slug) => _orders.any(
    (o) =>
        o.userId == user.id && o.status == 'delivered' && o.lines.any((l) => _variant(l.variantId)?.$1['slug'] == slug),
  );

  // ---------------------------------------------------------------- routes: cart and wishlist

  void _routesCart() {
    on(RequestMethod.get, '/cart', (call) => _cartJson(_cartOf(call)));

    on(RequestMethod.post, '/cart/items', (call) {
      final id = call.integer('variant_id');
      final found = id == null ? null : _variant(id);
      if (found == null) {
        throw FixtureResponse.invalid({
          'variant_id': ['required'],
        });
      }
      final stock = found.$2['stock'] as int;
      if (stock <= 0) throw FixtureResponse.rule('cart.unavailable');
      final cart = _cartOf(call);
      final cap = min(stock, _maxQuantity);
      final existing = cart.lines.where((l) => l.variantId == id).firstOrNull;
      final previous = existing?.quantity ?? 0;
      final next = min<int>(cap, previous + max<int>(1, call.integer('quantity') ?? 1));
      if (next <= previous) throw FixtureResponse.rule('cart.maxReached', {'max': previous});
      if (existing != null) {
        existing.quantity = next;
      } else {
        cart.lines.add(_CartLine(id: _nextId++, variantId: id!, quantity: next));
      }
      return _cartJson(cart);
    });

    on(RequestMethod.patch, '/cart/items/{id}', (call) {
      final cart = _cartOf(call);
      final line = cart.lines.where((l) => '${l.id}' == call.params['id']).firstOrNull;
      if (line == null) throw FixtureResponse.notFound;
      final quantity = call.integer('quantity') ?? line.quantity;
      if (quantity <= 0) {
        cart.lines.remove(line);
      } else {
        final stock = _variant(line.variantId)!.$2['stock'] as int;
        final cap = min(stock, _maxQuantity);
        if (quantity > cap) throw FixtureResponse.rule('cart.maxReached', {'max': cap});
        line.quantity = quantity;
      }
      return _cartJson(cart);
    });

    on(RequestMethod.delete, '/cart/items/{id}', (call) {
      final cart = _cartOf(call)..lines.removeWhere((l) => '${l.id}' == call.params['id']);
      return _cartJson(cart);
    });

    on(RequestMethod.post, '/cart/promotion', (call) {
      final cart = _cartOf(call);
      final promotion = _promotion(call.text('code'));
      if (promotion == null) throw FixtureResponse.rule('cart.promoInvalid');
      if (_subtotal(cart) < (promotion['minSubtotal'] as int)) {
        throw FixtureResponse.rule('cart.promoMin', {'amount': promotion['minSubtotal']});
      }
      cart.promoCode = promotion['code'] as String;
      return _cartJson(cart);
    });

    on(RequestMethod.delete, '/cart/promotion', (call) {
      final cart = _cartOf(call)..promoCode = null;
      return _cartJson(cart);
    });

    on(RequestMethod.get, '/wishlist', (call) {
      final ids = _wishlists.putIfAbsent(_ownerKey(call), () => <int>{});
      return {
        'data': [for (final p in _products.where((p) => ids.contains(p['id']))) _card(p)],
        'productIds': ids.toList(),
      };
    });

    on(RequestMethod.post, '/wishlist/{slug}', (call) {
      final p = _requireProduct(call.params['slug']!);
      final ids = _wishlists.putIfAbsent(_ownerKey(call), () => <int>{});
      final id = p['id'] as int;
      final saved = !ids.contains(id);
      saved ? ids.add(id) : ids.remove(id);
      return {'saved': saved, 'productIds': ids.toList()};
    });
  }

  /// Signing in keeps what the guest put in the cart and wishlist.
  void _adoptGuest(_User user) {
    final guest = _carts.remove('guest');
    if (guest != null) {
      final cart = _carts.putIfAbsent('user:${user.id}', _Cart.new);
      for (final line in guest.lines) {
        final existing = cart.lines.where((l) => l.variantId == line.variantId).firstOrNull;
        if (existing == null) {
          cart.lines.add(line);
        } else {
          existing.quantity = min(_maxQuantity, existing.quantity + line.quantity);
        }
      }
      cart.promoCode ??= guest.promoCode;
    }
    final saved = _wishlists.remove('guest');
    if (saved != null) _wishlists.putIfAbsent('user:${user.id}', () => <int>{}).addAll(saved);
  }

  // ---------------------------------------------------------------- routes: auth

  void _routesAuth() {
    on(RequestMethod.post, '/auth/code', (call) {
      final phone = call.text('phone');
      if (phone == null || !phone.startsWith('+')) {
        throw FixtureResponse.invalid({
          'phone': ['phone'],
        });
      }
      if (call.text('purpose') == 'register' && _users.values.any((u) => u.phone == phone)) {
        throw FixtureResponse.rule('phone.taken');
      }
      return null;
    });

    on(RequestMethod.post, '/auth/code/verify', (call) => {'verification_token': _verify(call, call.text('phone'))});
    on(RequestMethod.post, '/me/code/verify', (call) {
      final user = _requireUser(call);
      return {'verification_token': _verify(call, call.text('phone') ?? user.phone)};
    });

    on(RequestMethod.post, '/auth/register', (call) {
      final phone = call.text('phone');
      final errors = <String, List<String>>{
        if ((call.text('name') ?? '').length < 2) 'name': ['name'],
        if ((call.text('password') ?? '').length < 8) 'password': ['passwordWeak'],
        if (call.text('password') != call.text('password_confirmation')) 'password_confirmation': ['passwordMismatch'],
      };
      if (errors.isNotEmpty) throw FixtureResponse.invalid(errors);
      _spend(call.text('verification_token'), phone);
      if (_users.values.any((u) => u.phone == phone)) throw FixtureResponse.rule('phone.taken');
      final email = call.text('email');
      if (email != null && _users.values.any((u) => u.email == email)) throw FixtureResponse.rule('email.taken');
      final user = _User(
        id: _nextId++,
        name: call.text('name')!,
        email: null,
        pendingEmail: email,
        phone: phone,
        password: call.text('password'),
      );
      _users[user.id] = user;
      _adoptGuest(user);
      return {'token': _issueToken(user), 'user': _me(user)};
    });

    on(RequestMethod.post, '/auth/login', (call) {
      final login = call.text('login');
      if (login == null) {
        throw FixtureResponse.invalid({
          'login': ['login'],
        });
      }
      final user = _users.values
          .where((u) => u.phone == login || (u.email != null && u.email!.toLowerCase() == login.toLowerCase()))
          .firstOrNull;
      if (user == null || user.password != call.text('password')) {
        throw FixtureResponse.invalid({
          'login': ['failed'],
        });
      }
      if (user.deleted) {
        throw FixtureResponse.invalid({
          'login': ['accountDeleted'],
        });
      }
      if (user.twoFactor) {
        final token = 'fx-challenge-${_nextId++}';
        _challenges[token] = (user.id, 0);
        return {
          'two_factor': {'challenge_token': token, 'expires_in': 600},
        };
      }
      _adoptGuest(user);
      return {'token': _issueToken(user), 'user': _me(user)};
    });

    on(RequestMethod.post, '/auth/two-factor', (call) {
      final token = call.text('challenge_token');
      final waiting = _challenges[token];
      if (waiting == null) throw FixtureResponse.rule('twoFactor.challengeExpired');
      final user = _users[waiting.$1]!;
      try {
        _checkFactor(call, user);
      } on FixtureResponse catch (e) {
        if (e.body['code'] != 'twoFactor.invalid') rethrow;
        _challenges[token!] = (waiting.$1, waiting.$2 + 1);
        if (waiting.$2 + 1 < 5) rethrow;
        _challenges.remove(token);
        throw FixtureResponse.rule('twoFactor.challengeExpired');
      }
      _challenges.remove(token);
      _adoptGuest(user);
      return {'token': _issueToken(user), 'user': _me(user)};
    });

    on(RequestMethod.post, '/auth/firebase', (_) => throw FixtureResponse.rule('social.unavailable'));
    on(RequestMethod.post, '/auth/logout', (call) {
      _tokens.remove(call.token);
      return null;
    });
    on(RequestMethod.post, '/auth/password/email', (_) => null);
    on(RequestMethod.post, '/auth/password/reset', (call) {
      final phone = call.text('phone');
      final errors = <String, List<String>>{
        if ((call.text('password') ?? '').length < 8) 'password': ['passwordWeak'],
        if (call.text('password') != call.text('password_confirmation')) 'password_confirmation': ['passwordMismatch'],
      };
      if (errors.isNotEmpty) throw FixtureResponse.invalid(errors);
      _spend(call.text('verification_token'), phone);
      final user = _users.values.where((u) => u.phone == phone).firstOrNull;
      if (user != null) {
        user.password = call.text('password');
        _tokens.removeWhere((_, id) => id == user.id);
      }
      return null;
    });
  }

  /// `current_password` before a sensitive change (Google and Apple aren't in the demo).
  void _confirmIdentity(FixtureCall call, _User user) {
    if (user.password == null) throw FixtureResponse.rule('account.reauthRequired');
    final given = call.text('current_password');
    if (given == user.password) return;
    throw FixtureResponse.invalid({
      'current_password': [given == null ? 'password' : 'currentPassword'],
    });
  }

  /// The app's code (always [demoCode]) or a recovery code, which is used up.
  void _checkFactor(FixtureCall call, _User user) {
    if (!user.twoFactor) throw FixtureResponse.rule('twoFactor.notEnabled');
    final code = call.text('code') ?? call.text('recovery_code');
    if (code == null) throw FixtureResponse.rule('twoFactor.required');
    if (code == demoCode || user.recoveryCodes.remove(code.toUpperCase())) return;
    throw FixtureResponse.rule('twoFactor.invalid');
  }

  List<String> _newRecoveryCodes() => [for (var i = 0; i < 8; i++) 'DEMO${'ABCDEFGH'[i]}-${22222 + _nextId++ % 70000}'];

  String _verify(FixtureCall call, String? phone) {
    final code = call.text('code');
    if (code == null || code.length != 6) {
      throw FixtureResponse.invalid({
        'code': ['code'],
      });
    }
    if (code != demoCode) throw FixtureResponse.rule('code.invalid');
    final token = 'fx-verify-${_nextId++}';
    _verifications[token] = phone ?? '';
    return token;
  }

  void _spend(String? token, String? phone) {
    final owner = token == null ? null : _verifications.remove(token);
    if (owner == null || (phone != null && owner.isNotEmpty && owner != phone)) {
      throw FixtureResponse.rule('code.expired');
    }
  }

  // ---------------------------------------------------------------- routes: account

  void _routesAccount() {
    on(RequestMethod.get, '/me', (call) => {'data': _me(_requireUser(call))});
    on(RequestMethod.patch, '/me', (call) {
      final user = _requireUser(call);
      final name = call.text('name');
      if (name != null && name.length < 2) {
        throw FixtureResponse.invalid({
          'name': ['name'],
        });
      }
      user
        ..name = name ?? user.name
        ..locale = call.text('locale') ?? user.locale;
      return {'data': _me(user)};
    });
    on(RequestMethod.post, '/me/code', (call) {
      final user = _requireUser(call);
      final phone = call.text('phone');
      if (call.text('purpose') == 'set_phone') {
        if (phone == user.phone) throw FixtureResponse.rule('phone.same');
        if (_users.values.any((u) => u.phone == phone)) throw FixtureResponse.rule('phone.taken');
      }
      return null;
    });
    on(RequestMethod.put, '/me/phone', (call) {
      final user = _requireUser(call);
      if (user.phone != null) _confirmIdentity(call, user); // first: a wrong password keeps the token
      _spend(call.text('verification_token'), call.text('phone'));
      if (user.phone != null) user.recentChange = true;
      user.phone = call.text('phone');
      return {'data': _me(user)};
    });
    on(RequestMethod.put, '/me/email', (call) {
      final user = _requireUser(call);
      final email = call.text('email');
      if (email == null || !email.contains('@')) {
        throw FixtureResponse.invalid({
          'email': ['email'],
        });
      }
      _confirmIdentity(call, user);
      if (_users.values.any((u) => u.id != user.id && u.email == email)) throw FixtureResponse.rule('email.taken');
      user.pendingEmail = email;
      return {'data': _me(user)};
    });
    on(RequestMethod.delete, '/me/email/pending', (call) {
      _requireUser(call).pendingEmail = null;
      return null;
    });
    on(RequestMethod.post, '/me/two-factor', (call) {
      final user = _requireUser(call);
      _confirmIdentity(call, user);
      if (user.twoFactor) throw FixtureResponse.rule('twoFactor.alreadyEnabled');
      if (user.email == null && user.phone == null) throw FixtureResponse.rule('twoFactor.contactRequired');
      const secret = 'JBSWY3DPEHPK3PXP';
      final holder = Uri.encodeComponent(user.email ?? user.phone!);
      return {
        'secret': secret,
        'otpauth_uri':
            'otpauth://totp/Al%20Durra:$holder?secret=$secret&issuer=Al%20Durra&algorithm=SHA1&digits=6&period=30',
      };
    });
    on(RequestMethod.post, '/me/two-factor/confirm', (call) {
      final user = _requireUser(call);
      if (user.twoFactor) throw FixtureResponse.rule('twoFactor.alreadyEnabled');
      if (call.text('code') != demoCode) throw FixtureResponse.rule('twoFactor.invalid');
      user
        ..twoFactor = true
        ..recoveryCodes = _newRecoveryCodes();
      return {
        'recovery_codes': [...user.recoveryCodes],
      };
    });
    on(RequestMethod.post, '/me/two-factor/recovery-codes', (call) {
      final user = _requireUser(call);
      _confirmIdentity(call, user);
      _checkFactor(call, user);
      user.recoveryCodes = _newRecoveryCodes();
      return {
        'recovery_codes': [...user.recoveryCodes],
      };
    });
    on(RequestMethod.delete, '/me/two-factor', (call) {
      final user = _requireUser(call);
      _confirmIdentity(call, user);
      _checkFactor(call, user);
      user
        ..twoFactor = false
        ..recoveryCodes = [];
      return null;
    });
    on(RequestMethod.post, '/me/email/verification', (call) {
      _requireUser(call);
      return null;
    });
    on(RequestMethod.put, '/me/password', (call) {
      final user = _requireUser(call);
      if (user.password != call.text('current_password')) {
        throw FixtureResponse.invalid({
          'current_password': ['currentPassword'],
        });
      }
      if ((call.text('password') ?? '').length < 8) {
        throw FixtureResponse.invalid({
          'password': ['passwordWeak'],
        });
      }
      if (call.text('password') != call.text('password_confirmation')) {
        throw FixtureResponse.invalid({
          'password_confirmation': ['passwordMismatch'],
        });
      }
      user.password = call.text('password');
      return null;
    });
    on(RequestMethod.put, '/me/password/first', (call) {
      final user = _requireUser(call);
      if (user.password != null) throw FixtureResponse.rule('password.alreadySet');
      _spend(call.text('verification_token'), user.phone);
      user.password = call.text('password');
      return null;
    });
    on(RequestMethod.post, '/me/social', (_) => throw FixtureResponse.rule('social.unavailable'));
    on(RequestMethod.post, '/me/devices', (call) {
      _requireUser(call);
      return null;
    });
    on(RequestMethod.delete, '/me/devices/{token}', (_) => null);
    on(RequestMethod.delete, '/me', (call) {
      final user = _requireUser(call);
      if (_orders.any((o) => o.userId == user.id && o.isOpen)) throw FixtureResponse.rule('account.orderOpen');
      if (call.text('password') != null && call.text('password') != user.password) {
        throw FixtureResponse.invalid({
          'password': ['currentPassword'],
        });
      }
      if (user.twoFactor) _checkFactor(call, user);
      if (call.text('password') == null) _spend(call.text('verification_token'), user.phone);
      if (user.recentChange) throw FixtureResponse.rule('account.recentChange');
      user.deleted = true; // kept, as the store does: support can restore it
      _tokens.removeWhere((_, id) => id == user.id);
      return null;
    });

    on(RequestMethod.get, '/addresses', (call) => {'data': _addressList(_requireUser(call)), 'limit': _addressLimit});
    on(RequestMethod.post, '/addresses', (call) {
      final user = _requireUser(call);
      final list = _addresses.putIfAbsent(user.id, () => []);
      if (list.length >= _addressLimit) throw FixtureResponse.rule('account.addressLimit', {'count': _addressLimit});
      final address = _addressFrom(call, id: _nextId++);
      if (list.isEmpty || address['isDefault'] == true) {
        for (final a in list) {
          a['isDefault'] = false;
        }
        address['isDefault'] = true;
      }
      list.add(address);
      return {'data': _addressList(user), 'limit': _addressLimit};
    });
    on(RequestMethod.put, '/addresses/{id}', (call) {
      final user = _requireUser(call);
      final list = _addresses[user.id] ?? [];
      final index = list.indexWhere((a) => '${a['id']}' == call.params['id']);
      if (index < 0) throw FixtureResponse.notFound;
      final next = _addressFrom(call, id: list[index]['id'] as int);
      if (next['isDefault'] == true) {
        for (final a in list) {
          a['isDefault'] = false;
        }
      } else {
        next['isDefault'] = list[index]['isDefault'];
      }
      list[index] = next;
      return {'data': _addressList(user), 'limit': _addressLimit};
    });
    on(RequestMethod.post, '/addresses/{id}/default', (call) {
      final user = _requireUser(call);
      for (final a in _addresses[user.id] ?? <Map<String, Object?>>[]) {
        a['isDefault'] = '${a['id']}' == call.params['id'];
      }
      return {'data': _addressList(user), 'limit': _addressLimit};
    });
    on(RequestMethod.delete, '/addresses/{id}', (call) {
      final user = _requireUser(call);
      final list = _addresses[user.id] ?? [];
      list.removeWhere((a) => '${a['id']}' == call.params['id']);
      if (list.isNotEmpty && !list.any((a) => a['isDefault'] == true)) list.first['isDefault'] = true;
      return {'data': _addressList(user), 'limit': _addressLimit};
    });
  }

  Map<String, List<String>> _shippingErrors(FixtureCall call, {String nameField = 'recipient'}) => {
    if ((call.text(nameField) ?? '').length < 2) nameField: ['name'],
    if (!(call.text('phone') ?? '').startsWith('+')) 'phone': ['phone'],
    if (_governorate(call.integer('governorate_id')) == null) 'governorate_id': ['governorate'],
    if ((call.text('city') ?? '').length < 2) 'city': ['city'],
    if ((call.text('street') ?? '').length < 3) 'street': ['street'],
  };

  Map<String, Object?> _addressFrom(FixtureCall call, {required int id}) {
    final errors = _shippingErrors(call);
    if (errors.isNotEmpty) throw FixtureResponse.invalid(errors);
    return {
      'id': id,
      'label': call.text('label'),
      'recipient': call.text('recipient'),
      'phone': call.text('phone'),
      'governorateId': call.integer('governorate_id'),
      'city': call.text('city'),
      'street': call.text('street'),
      'building': call.text('building'),
      'notes': call.text('notes'),
      'isDefault': call.flag('is_default'),
      'latitude': call.body['latitude'],
      'longitude': call.body['longitude'],
    };
  }

  static const _addressLimit = 10;

  static Map<String, String> _phoneParts(String? e164) {
    if (e164 == null) return {'country': 'EG', 'number': ''};
    final parts = Phone.split(e164);
    return {'country': parts.country, 'number': parts.number};
  }

  List<Map<String, Object?>> _addressList(_User user) => [
    for (final a in _addresses[user.id] ?? <Map<String, Object?>>[])
      {
        ...a,
        'phone': Phone.format(a['phone']! as String),
        'phoneParts': _phoneParts(a['phone'] as String?),
        'governorate': _t(_governorate(a['governorateId'] as int?)?['name']),
      },
  ];

  // ---------------------------------------------------------------- routes: checkout and orders

  void _routesOrders() {
    on(RequestMethod.get, '/checkout', (call) {
      final user = _requireUser(call);
      if (user.phone == null) throw FixtureResponse.rule('phone.unverified');
      return {
        'cart': _cartJson(_cartOf(call), governorate: _governorate(call.integer('governorate_id'))),
        'governorates': [
          for (final g in _governorates)
            {'id': g['id'], 'name': _t(g['name']), 'fee': g['fee'], 'minDays': g['minDays'], 'maxDays': g['maxDays']},
        ],
        'paymentMethods': _settings['paymentMethods'],
        'addresses': _addressList(user),
        'canSaveAddress': (_addresses[user.id]?.length ?? 0) < _addressLimit,
      };
    });

    on(RequestMethod.post, '/checkout', (call) {
      final user = _requireUser(call);
      if (user.phone == null) throw FixtureResponse.rule('phone.unverified');
      final cart = _cartOf(call);
      if (cart.lines.isEmpty) throw FixtureResponse.rule('cart.empty');
      final errors = {
        ..._shippingErrors(call),
        if (!['cod', 'card'].contains(call.text('payment_method'))) 'payment_method': ['payment'],
      };
      if (errors.isNotEmpty) throw FixtureResponse.invalid(errors);
      for (final line in cart.lines) {
        final found = _variant(line.variantId);
        if (found == null || (found.$2['stock'] as int) < line.quantity) {
          throw FixtureResponse.rule('checkout.stockChanged', {'name': found == null ? '' : _t(found.$1['name'])});
        }
      }
      final governorate = _governorate(call.integer('governorate_id'))!;
      final totals = _totals(_subtotal(cart), _promotion(cart.promoCode), governorate);
      final order = _Order(
        reference: 'AD2026${(_nextReference++).toString().padLeft(5, '0')}',
        userId: user.id,
        placedAt: DateTime.now(),
        lines: [for (final l in cart.lines) _CartLine(id: _nextId++, variantId: l.variantId, quantity: l.quantity)],
        governorateId: governorate['id'] as int,
        paymentMethod: call.text('payment_method')!,
        recipient: call.text('recipient')!,
        phone: call.text('phone')!,
        email: user.email,
        city: call.text('city')!,
        street: call.text('street')!,
        building: call.text('building'),
        notes: call.text('notes'),
        promoCode: totals['promotionApplied'] == true ? cart.promoCode : null,
      )..totals = totals;
      for (final line in order.lines) {
        final v = _variant(line.variantId)!.$2;
        v['stock'] = (v['stock'] as int) - line.quantity;
      }
      _orders.insert(0, order);
      if (call.flag('save_address') && (_addresses[user.id]?.length ?? 0) < _addressLimit) {
        final list = _addresses.putIfAbsent(user.id, () => []);
        list.add({..._addressFrom(call, id: _nextId++), 'isDefault': list.isEmpty});
      }
      _carts.remove(_ownerKey(call));
      return {'data': _orderJson(order)};
    });

    on(RequestMethod.get, '/orders', (call) {
      final user = _requireUser(call);
      final mine = _orders.where((o) => o.userId == user.id).toList();
      return _paged([
        for (final o in mine)
          {
            'reference': o.reference,
            'status': o.status,
            'isProblem': _isProblem(o.status),
            'placedAt': o.placedAt.toIso8601String(),
            'itemCount': o.lines.fold<int>(0, (s, l) => s + l.quantity),
            'total': o.totals['total'],
            'shipmentCode': o.shipmentCode,
          },
      ], call.integer('page') ?? 1);
    });

    on(RequestMethod.get, '/orders/{reference}', (call) => {'data': _orderJson(_requireOrder(call))});

    on(RequestMethod.post, '/orders/{reference}/cancel', (call) {
      final order = _requireOrder(call);
      if (!['placed', 'confirmed'].contains(order.status)) throw FixtureResponse.rule('order.transitionNotAllowed');
      order.cancel();
      return {'data': _orderJson(order)};
    });

    on(RequestMethod.post, '/orders/{reference}/reorder', (call) {
      final order = _requireOrder(call);
      final cart = _cartOf(call);
      var added = 0;
      final skipped = <String>[];
      for (final line in order.lines) {
        final found = _variant(line.variantId);
        if (found == null || (found.$2['stock'] as int) <= 0) {
          skipped.add(found == null ? '' : _t(found.$1['name']));
          continue;
        }
        final cap = min(found.$2['stock'] as int, _maxQuantity);
        final existing = cart.lines.where((l) => l.variantId == line.variantId).firstOrNull;
        if (existing != null) {
          existing.quantity = min(cap, existing.quantity + line.quantity);
        } else {
          cart.lines.add(_CartLine(id: _nextId++, variantId: line.variantId, quantity: min(cap, line.quantity)));
        }
        added++;
      }
      return {'added': added, 'skipped': skipped, 'cart': _cartJson(cart)};
    });

    on(RequestMethod.put, '/products/{slug}/review', (call) {
      final user = _requireUser(call);
      final p = _requireProduct(call.params['slug']!);
      if (!_hasReceived(user, p['slug'] as String)) throw FixtureResponse.rule('review.notReceived');
      final key = '${user.id}:${p['slug']}';
      if (_reviews[key]?['status'] == 'approved') throw FixtureResponse.rule('review.locked');
      final rating = call.integer('rating') ?? 0;
      final title = call.text('title') ?? '';
      final body = call.text('body') ?? '';
      final errors = <String, List<String>>{
        if (rating < 1 || rating > 5) 'rating': ['rating'],
        if (title.length < 2 || title.length > 120) 'title': ['title'],
        if (body.length < 10) 'body': ['body'],
      };
      if (errors.isNotEmpty) throw FixtureResponse.invalid(errors);
      final review = {'status': 'pending', 'rating': rating, 'title': title, 'body': body};
      _reviews[key] = review;
      return {'data': review};
    });
  }

  _Order _requireOrder(FixtureCall call) {
    final user = _requireUser(call);
    return _orders.where((o) => o.reference == call.params['reference'] && o.userId == user.id).firstOrNull ??
        (throw FixtureResponse.notFound);
  }

  static bool _isProblem(String status) => const ['failed_attempt', 'returned', 'cancelled'].contains(status);

  static int? _trackingStep(String status) => switch (status) {
    'placed' || 'confirmed' => 0,
    'packed' => 1,
    'picked_up' || 'in_transit' => 2,
    'out_for_delivery' || 'failed_attempt' => 3,
    'delivered' || 'returned' => 4,
    _ => null,
  };

  Map<String, Object?> _orderJson(_Order o) {
    final governorate = _governorate(o.governorateId);
    final status = o.status;
    final ar = locale() == 'ar';
    return {
      'reference': o.reference,
      'status': status,
      'trackingStep': _trackingStep(status),
      'isProblem': _isProblem(status),
      'canCancel': status == 'placed' || status == 'confirmed',
      'placedAt': o.placedAt.toIso8601String(),
      'recipient': o.recipient,
      'phone': Phone.format(o.phone),
      'email': o.email,
      'address': {
        'governorate': _t(governorate?['name']),
        'city': o.city,
        'street': o.street,
        'building': o.building,
        'notes': o.notes,
      },
      'items': [
        for (final line in o.lines)
          if (_variant(line.variantId) case (final p, final v))
            {
              'id': line.id,
              'slug': p['slug'],
              'name': _t(p['name']),
              'variantLabel': _variants(p).length > 1 ? _t(v['label']) : null,
              'art': p['art'],
              'image': _image(p),
              'unitPrice': v['price'],
              'quantity': line.quantity,
              'lineTotal': (v['price'] as int) * line.quantity,
              'reviewable': status == 'delivered',
            },
      ],
      'subtotal': o.totals['subtotal'],
      'discount': o.totals['discount'],
      'shipping': o.totals['shipping'] ?? 0,
      'total': o.totals['total'],
      'promoCode': o.promoCode,
      'paymentMethod': o.paymentMethod,
      'paymentStatus': o.paymentMethod == 'card' || status == 'delivered' ? 'paid' : 'pending',
      'shipment': o.shipmentCode == null
          ? null
          : {
              'code': o.shipmentCode,
              'courier': 'bosta',
              'eta': o.placedAt
                  .add(Duration(days: governorate?['maxDays'] as int? ?? 3))
                  .toIso8601String()
                  .substring(0, 10),
              'events': [
                for (final (status, at) in o.timeline.reversed)
                  {
                    'status': status,
                    'at': at.toIso8601String(),
                    'note': null,
                    'location': switch (status) {
                      'packed' => ar ? 'مخزن الدرة، مدينة نصر' : 'Al Durra warehouse, Nasr City',
                      'in_transit' || 'picked_up' => ar ? 'مركز فرز بوسطة' : 'Bosta sorting hub',
                      'out_for_delivery' => _t(governorate?['name']),
                      _ => null,
                    },
                  },
              ],
            },
    };
  }

  // ---------------------------------------------------------------- routes: content

  void _routesContent() {
    on(
      RequestMethod.get,
      '/faqs',
      (_) => {
        'data': [
          for (final f in (_store['faqs'] as List).cast<Map<String, dynamic>>())
            {'id': f['id'], 'question': _t(f['question']), 'answer': _t(f['answer'])},
        ],
      },
    );
    Map<String, Object?> policy(Map<String, dynamic> p, {bool sections = false}) => {
      'slug': p['slug'],
      'title': _t(p['title']),
      'intro': _t(p['intro']),
      'updatedAt': '2026-11-01',
      if (sections)
        'sections': [
          for (final s in (p['sections'] as List).cast<Map<String, dynamic>>())
            {'heading': _t(s['heading']), 'body': _t(s['body'])},
        ],
    };
    final policies = (_store['policies'] as List).cast<Map<String, dynamic>>();
    on(
      RequestMethod.get,
      '/policies',
      (_) => {
        'data': [for (final p in policies) policy(p)],
      },
    );
    on(RequestMethod.get, '/policies/{slug}', (call) {
      final p = policies.where((p) => p['slug'] == call.params['slug']).firstOrNull ?? (throw FixtureResponse.notFound);
      return {'data': policy(p, sections: true)};
    });
    on(
      RequestMethod.get,
      '/branches',
      (_) => {
        'data': [
          for (final b in (_store['branches'] as List).cast<Map<String, dynamic>>())
            {
              'id': b['id'],
              'name': _t(b['name']),
              'city': _t(b['city']),
              'address': _t(b['address']),
              'hours': _t(b['hours']),
              'phone': b['phone'],
              'phoneDisplay': b['phoneDisplay'],
            },
        ],
      },
    );
    on(
      RequestMethod.get,
      '/about',
      (_) => {
        'data': {
          'branches': (_store['branches'] as List).length,
          'brands': _brands.length,
          'products': _products.length,
        },
      },
    );
    on(RequestMethod.post, '/contact', (call) {
      final errors = <String, List<String>>{
        if ((call.text('name') ?? '').length < 2) 'name': ['name'],
        if (!(call.text('email') ?? '').contains('@')) 'email': ['email'],
        if (call.text('subject') == null) 'subject': ['subject'],
        if ((call.text('message') ?? '').length < 10) 'message': ['message'],
      };
      if (errors.isNotEmpty) throw FixtureResponse.invalid(errors);
      return null;
    });
  }
}

class _User {
  _User({required this.id, required this.name, this.email, this.pendingEmail, this.phone, this.password});

  final int id;
  String name;
  String? email;
  String? pendingEmail;
  String? phone;
  String? password;
  String locale = 'ar';
  bool deleted = false;
  bool twoFactor = false;
  List<String> recoveryCodes = [];

  /// The email or phone was replaced: the account can't be deleted yet.
  bool recentChange = false;
}

class _CartLine {
  _CartLine({required this.id, required this.variantId, required this.quantity});

  final int id;
  final int variantId;
  int quantity;
}

class _Cart {
  final List<_CartLine> lines = [];
  String? promoCode;
}

/// An order. Seeded orders keep their status; new ones move along the
/// timeline as minutes pass, so tracking can be seen working.
class _Order {
  _Order({
    required this.reference,
    required this.userId,
    required this.placedAt,
    required this.lines,
    required this.governorateId,
    required this.paymentMethod,
    required this.recipient,
    required this.phone,
    required this.city,
    required this.street,
    this.email,
    this.building,
    this.notes,
    this.promoCode,
    this.fixedStatus,
  });

  factory _Order.seeded({
    required String reference,
    required int userId,
    required DateTime placedAt,
    required String status,
    required List<_CartLine> lines,
    required int governorateId,
    required String paymentMethod,
  }) => _Order(
    reference: reference,
    userId: userId,
    placedAt: placedAt,
    lines: lines,
    governorateId: governorateId,
    paymentMethod: paymentMethod,
    recipient: 'أحمد محمود',
    phone: ClientFixtures.demoPhone,
    email: 'ahmed@example.com',
    city: 'مدينة نصر',
    street: '١٤ شارع مكرم عبيد',
    building: 'عمارة ٣، شقة ١٢',
    fixedStatus: status,
  );

  static const _flow = ['placed', 'confirmed', 'packed', 'picked_up', 'in_transit', 'out_for_delivery', 'delivered'];
  static const _step = Duration(seconds: 90);

  final String reference;
  final int userId;
  final DateTime placedAt;
  final List<_CartLine> lines;
  final int governorateId;
  final String paymentMethod;
  final String recipient;
  final String phone;
  final String? email;
  final String city;
  final String street;
  final String? building;
  final String? notes;
  final String? promoCode;
  String? fixedStatus;
  DateTime? _cancelledAt;
  Map<String, Object?> totals = const {};

  String get status {
    if (_cancelledAt != null) return 'cancelled';
    if (fixedStatus != null) return fixedStatus!;
    final steps = DateTime.now().difference(placedAt).inSeconds ~/ _step.inSeconds;
    return _flow[steps.clamp(0, _flow.length - 1)];
  }

  bool get isOpen => !const ['delivered', 'returned', 'cancelled'].contains(status);

  String? get shipmentCode {
    final index = _flow.indexOf(status);
    if (status == 'cancelled' && fixedStatus == null) return null;
    if (index >= 0 && index < 2) return null;
    return 'BST-${reference.substring(reference.length - 5)}';
  }

  /// `(status, at)` oldest first.
  List<(String, DateTime)> get timeline {
    final current = status;
    if (current == 'cancelled') {
      return [('placed', placedAt), ('cancelled', _cancelledAt ?? placedAt.add(const Duration(hours: 2)))];
    }
    final end = _flow.indexOf(current);
    final spacing = fixedStatus != null ? const Duration(hours: 1) : _step;
    return [for (var i = 0; i <= end; i++) (_flow[i], placedAt.add(spacing * i))];
  }

  void cancel() => _cancelledAt = DateTime.now();
}
