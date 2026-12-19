import 'dart:math';

import 'package:durra_core/durra_core.dart';

/// The driver API in memory (driver handoff, BUILD-PLAN §11): the same
/// shapes, codes and step rules, so the app runs and is tested without a backend.
///
/// Demo driver: `01112345678` / `password`.
class DriverFixtures extends FixtureService {
  DriverFixtures({required this.locale, super.latency = const Duration(milliseconds: 380), super.hooks}) {
    _seed();
    _routes();
  }

  static const demoPhone = '+201112345678';
  static const demoPassword = 'password';
  static const _perPage = 20;

  /// `ar` or `en`: the language the answers are in.
  final String Function() locale;

  // ------------------------------------------------------------ test hooks

  /// The next step on this path lands, but its answer is lost (a timeout).
  final Set<String> dropNextAnswer = {};

  /// Staff give the order to another driver.
  void reassign(String reference) => _orders[reference]?.driverId = 99;

  /// Staff require a delivery photo for this order.
  void requirePhoto(String reference) => _orders[reference]?.photoRequired = true;

  /// Staff deactivate the demo driver.
  bool deactivated = false;

  /// Staff give the driver a new order (it arrives with an `assigned` push).
  void assignNew(String reference) => _orders[reference] = _Order(
    reference,
    'packed',
    DateTime.now(),
    'ليلى حسين',
    'Laila Hussein',
    '+201009998877',
    const _Address(
      'القاهرة',
      'Cairo',
      'مدينة نصر',
      'Nasr City',
      '٤٠ شارع مكرم عبيد',
      '40 Makram Ebeid St',
      null,
      null,
      null,
      null,
      30.0566,
      31.3457,
    ),
    const [_Item('ساعة الدرة كلاسيك', 'Al Durra Classic watch', 'ذهبي', 'Gold', 'ADW-CL-GD', 1)],
    7900,
    'cod',
  );

  /// Staff cancel an order (it arrives with a `cancelled` push).
  void cancel(String reference) => _orders[reference]?.status = 'cancelled';

  /// Device tokens registered for push, and the one sent with the last sign-out.
  final Set<String> devices = {};
  String? signedOutDevice;

  /// How many times each path was called.
  final Map<String, int> calls = {};

  // ----------------------------------------------------------------- state

  final Map<String, int> _tokens = {};
  final Map<String, _Order> _orders = {};
  final List<Map<String, Object?>> _history = [];
  final List<_Cash> _unsettled = [];
  final List<Map<String, Object?>> _settlements = [];
  int _wrongTries = 0;
  int _nextToken = 1;

  bool get _ar => locale() == 'ar';
  String _t(String ar, String en) => _ar ? ar : en;

  void _seed() {
    final now = DateTime.now();
    DateTime ago(Duration d) => now.subtract(d);

    final seeds = [
      _Order(
        'AD-2026-00041',
        'confirmed',
        ago(const Duration(hours: 3)),
        'نادية علي',
        'Nadia Ali',
        '+201001234567',
        const _Address(
          'القاهرة',
          'Cairo',
          'مدينة نصر',
          'Nasr City',
          '١٢ شارع عباس العقاد',
          '12 Abbas El Akkad St',
          'عمارة ٤',
          'Building 4',
          null,
          null,
          30.0561,
          31.3301,
        ),
        [const _Item('ساعة الدرة كلاسيك', 'Al Durra Classic watch', 'فضي', 'Silver', 'ADW-CL-SV', 1)],
        4250,
        'cod',
      ),
      _Order(
        'AD-2026-00042',
        'packed',
        ago(const Duration(hours: 2, minutes: 40)),
        'كريم حسن',
        'Karim Hassan',
        '+201223456789',
        const _Address(
          'القاهرة',
          'Cairo',
          'مصر الجديدة',
          'Heliopolis',
          '٨ شارع الميرغني',
          '8 El Merghany St',
          null,
          null,
          'اتصل قبل الوصول بعشر دقائق',
          'Call ten minutes before arriving',
          30.0911,
          31.3225,
        ),
        [
          const _Item('هاتف جالاكسي S25', 'Galaxy S25', '٢٥٦ جيجا، أسود', '256 GB, Black', 'SM-S931B-256', 1),
          const _Item('جراب جلد', 'Leather case', null, null, 'ACC-LC-S25', 2),
        ],
        10050,
        'cod',
      ),
      _Order(
        'AD-2026-00043',
        'packed',
        ago(const Duration(hours: 2)),
        'منى إبراهيم',
        'Mona Ibrahim',
        '+201098765432',
        const _Address(
          'الجيزة',
          'Giza',
          'الدقي',
          'Dokki',
          '٢٢ شارع التحرير',
          '22 Tahrir St',
          'الدور ٣',
          'Floor 3',
          null,
          null,
          null,
          null,
        ),
        [const _Item('سماعات لاسلكية برو', 'Wireless earbuds Pro', 'أبيض', 'White', 'AUD-PRO-WH', 1)],
        3499,
        'card',
      ),
      _Order(
        'AD-2026-00044',
        'picked_up',
        ago(const Duration(hours: 1, minutes: 30)),
        'أحمد سمير',
        'Ahmed Samir',
        '+201155544433',
        const _Address(
          'القاهرة',
          'Cairo',
          'المعادي',
          'Maadi',
          '٥ شارع ٩',
          '5 Road 9',
          'فيلا ١٥',
          'Villa 15',
          null,
          null,
          29.9602,
          31.2569,
        ),
        [const _Item('شاحن سريع ٤٥ وات', '45 W fast charger', null, null, 'CHG-45W', 1)],
        2899,
        'cod',
      ),
      _Order(
        'AD-2026-00045',
        'out_for_delivery',
        ago(const Duration(hours: 1)),
        'سارة محمود',
        'Sara Mahmoud',
        '+201277788899',
        const _Address(
          'القاهرة',
          'Cairo',
          'الزمالك',
          'Zamalek',
          '١٤ شارع محمد مظهر',
          '14 Mohamed Mazhar St',
          'شقة ٧',
          'Flat 7',
          'البواب يستلم في حالة الغياب',
          'The doorman can receive it',
          30.0626,
          31.2197,
        ),
        [const _Item('لابتوب ألترا ١٤', 'Ultra 14 laptop', '١٦ جيجا رام', '16 GB RAM', 'LAP-U14-16', 1)],
        18500,
        'cod',
      ),
      _Order(
        'AD-2026-00046',
        'out_for_delivery',
        ago(const Duration(minutes: 50)),
        'يوسف عادل',
        'Youssef Adel',
        '+201066677788',
        const _Address(
          'الجيزة',
          'Giza',
          'الشيخ زايد',
          'Sheikh Zayed',
          'الحي ١٠، مجاورة ٣',
          'District 10, Block 3',
          'فيلا ٢٢',
          'Villa 22',
          null,
          null,
          30.0444,
          30.9866,
        ),
        [const _Item('ساعة ذكية سبورت', 'Sport smartwatch', 'أسود', 'Black', 'SW-SP-BK', 1)],
        5200,
        'card',
      ),
      _Order(
        'AD-2026-00047',
        'failed_attempt',
        ago(const Duration(days: 1)),
        'هالة فؤاد',
        'Hala Fouad',
        '+201144455566',
        const _Address(
          'القليوبية',
          'Qalyubia',
          'شبرا الخيمة',
          'Shubra El Kheima',
          '٣ شارع المحطة',
          '3 El Mahatta St',
          null,
          null,
          null,
          null,
          null,
          null,
        ),
        [const _Item('مكنسة روبوت', 'Robot vacuum', null, null, 'HOM-RV-01', 1)],
        6300,
        'cod',
      ),
    ];
    for (final o in seeds) {
      _orders[o.reference] = o;
    }
    // Card orders that are paid already: nothing to collect.
    _orders['AD-2026-00043']!.paid = true;
    _orders['AD-2026-00046']!.paid = true;

    final rand = Random(7);
    for (var i = 0; i < 26; i++) {
      final cod = i % 3 != 0;
      final failed = i % 7 == 3;
      final total = 1500 + rand.nextInt(180) * 100;
      _history.add({
        'reference': 'AD-2026-000${(30 - i).toString().padLeft(2, '0')}',
        'result': failed ? 'failed_attempt' : 'delivered',
        'at': ago(Duration(hours: 5 + i * 9)).toIso8601String(),
        'total': total,
        'paymentMethod': cod ? 'cod' : 'card',
        'cashCollected': cod && !failed ? total : null,
      });
    }
    _unsettled
      ..add(_Cash('AD-2026-00030', ago(const Duration(hours: 5)), _history[0]['cashCollected'] as int? ?? 4500))
      ..add(_Cash('AD-2026-00029', ago(const Duration(hours: 14)), _history[1]['cashCollected'] as int? ?? 3200));
    _settlements.addAll([
      for (var i = 0; i < 4; i++)
        {
          'id': 4 - i,
          'receivedAt': ago(Duration(days: 1 + i * 3, hours: 2)).toIso8601String(),
          'amount': 20100 + i * 3150,
          'amountReceived': i == 1 ? 20100 + i * 3150 - 100 : 20100 + i * 3150,
          'difference': i == 1 ? -100 : 0,
          'note': i == 1 ? _t('ناقص ١٠٠ جنيه', 'Short by 100') : null,
        },
    ]);
  }

  // ---------------------------------------------------------------- shapes

  Map<String, Object?> _shape(_Order o) => {
    'reference': o.reference,
    'status': o.status,
    'placedAt': o.placedAt.toIso8601String(),
    'recipient': _t(o.recipientAr, o.recipientEn),
    'phone': o.phone,
    'phoneFormatted': Phone.format(o.phone),
    'address': {
      'governorate': _t(o.address.governorateAr, o.address.governorateEn),
      'city': _t(o.address.cityAr, o.address.cityEn),
      'street': _t(o.address.streetAr, o.address.streetEn),
      'building': o.address.buildingAr == null ? null : _t(o.address.buildingAr!, o.address.buildingEn!),
      'notes': o.address.notesAr == null ? null : _t(o.address.notesAr!, o.address.notesEn!),
      'latitude': o.address.latitude,
      'longitude': o.address.longitude,
    },
    'items': [
      for (final i in o.items)
        {
          'name': _t(i.nameAr, i.nameEn),
          'variantLabel': i.variantAr == null ? null : _t(i.variantAr!, i.variantEn!),
          'sku': i.sku,
          'quantity': i.quantity,
        },
    ],
    'total': o.total,
    'paymentMethod': o.paymentMethod,
    'amountToCollect': o.paymentMethod == 'cod' && !o.paid ? o.total : 0,
    'hasDeliveryPhoto': o.hasPhoto,
  };

  Map<String, Object?> _paged(List<Object?> all, int page) {
    final last = max(1, (all.length / _perPage).ceil());
    final current = page.clamp(1, last);
    return {
      'data': all.skip((current - 1) * _perPage).take(_perPage).toList(),
      'links': {'next': current < last ? '?page=${current + 1}' : null},
      'meta': {'current_page': current, 'last_page': last, 'per_page': _perPage, 'total': all.length},
    };
  }

  // ---------------------------------------------------------------- routes

  static const _active = {'confirmed', 'packed', 'picked_up', 'out_for_delivery', 'failed_attempt'};

  int _driver(FixtureCall call) {
    final id = _tokens[call.requireToken()];
    if (id == null) throw FixtureResponse.unauthenticated;
    return id;
  }

  /// One of this driver's active orders, or 404.
  _Order _mine(FixtureCall call) {
    final driver = _driver(call);
    final order = _orders[call.params['reference']];
    if (order == null || order.driverId != driver || !_active.contains(order.status)) throw FixtureResponse.notFound;
    return order;
  }

  /// A step: the order must still be this driver's (else `driver.notAssigned`).
  _Order _forStep(FixtureCall call) {
    final driver = _driver(call);
    final order = _orders[call.params['reference']];
    if (order == null) throw FixtureResponse.notFound;
    if (order.driverId != driver) throw FixtureResponse.rule('driver.notAssigned');
    return order;
  }

  /// Moves [order] to [to] from one of [from]; a repeat of the same move answers 200.
  void _move(_Order order, Set<String> from, String to) {
    if (order.status == to && order.lastMoveBy == order.driverId) return;
    if (!from.contains(order.status)) throw FixtureResponse.rule('order.transitionNotAllowed');
    order
      ..status = to
      ..lastMoveBy = order.driverId;
  }

  /// The answer, unless a test asked for it to be lost on the way back.
  Object? _answer(String path, Object? body) {
    if (dropNextAnswer.remove(path)) throw const OutcomeUnknownException('errors.outcomeUnknown');
    return body;
  }

  void _count(FixtureCall call) {
    final path = call.request.path;
    calls[path] = (calls[path] ?? 0) + 1;
  }

  void _routes() {
    on(
      RequestMethod.get,
      '/driver/config',
      (_) => {
        'minVersion': {'android': '1.0.0', 'ios': '1.0.0'},
        'storeUrl': {'android': null, 'ios': null},
        'updateRequired': false,
        'store': {
          'name': _t('الدرة', 'Al Durra'),
          'hotline': '+20225551234',
          'whatsapp': '+201000000000',
          'email': 'drivers@aldurra.eg',
          'paymentMethods': ['cod', 'card'],
        },
        'signInMethods': ['password'],
      },
    );

    on(RequestMethod.post, '/driver/auth/login', (call) {
      final phone = Phone.toE164(call.text('phone') ?? '');
      final password = call.text('password');
      if (call.text('phone') == null) {
        throw FixtureResponse.invalid({
          'phone': ['required'],
        });
      }
      if (password == null) {
        throw FixtureResponse.invalid({
          'password': ['required'],
        });
      }
      if (_wrongTries >= 5) {
        throw FixtureResponse.invalid({
          'phone': ['throttled'],
        });
      }
      if (phone != demoPhone || password != demoPassword) {
        _wrongTries++;
        throw FixtureResponse.invalid({
          'phone': ['failed'],
        });
      }
      if (deactivated) {
        throw FixtureResponse.invalid({
          'phone': ['deactivated'],
        });
      }
      _wrongTries = 0;
      final token = '${_nextToken++}|fx-driver-token'.padRight(40, 'x');
      _tokens[token] = 7;
      return {'token': token, 'driver': _me()};
    });

    on(RequestMethod.post, '/driver/auth/logout', (call) {
      _tokens.remove(call.requireToken());
      signedOutDevice = call.text('device_token');
      if (signedOutDevice != null) devices.remove(signedOutDevice);
      return null;
    });

    on(RequestMethod.get, '/driver/me', (call) {
      _driver(call);
      return {'data': _me()};
    });

    on(RequestMethod.post, '/driver/me/devices', (call) {
      _driver(call);
      final token = call.text('token');
      if (token == null || !{'android', 'ios'}.contains(call.text('platform'))) {
        throw FixtureResponse.invalid({
          'token': ['required'],
        });
      }
      devices.add(token);
      return null;
    });

    on(RequestMethod.get, '/driver/orders', (call) {
      final driver = _driver(call);
      final mine = _orders.values.where((o) => o.driverId == driver && _active.contains(o.status)).toList()
        ..sort((a, b) => a.placedAt.compareTo(b.placedAt));
      return {
        'data': [for (final o in mine) _shape(o)],
      };
    });

    on(RequestMethod.get, '/driver/orders/{reference}', (call) => {'data': _shape(_mine(call))});

    on(RequestMethod.post, '/driver/orders/{reference}/picked-up', (call) {
      _count(call);
      final order = _forStep(call);
      _move(order, {'packed'}, 'picked_up');
      return _answer(call.request.path, {'data': _shape(order)});
    });

    on(RequestMethod.post, '/driver/orders/{reference}/out-for-delivery', (call) {
      _count(call);
      final order = _forStep(call);
      _move(order, {'picked_up', 'failed_attempt'}, 'out_for_delivery');
      return _answer(call.request.path, {'data': _shape(order)});
    });

    on(RequestMethod.post, '/driver/orders/{reference}/photo', (call) {
      _count(call);
      final order = _forStep(call);
      if (order.status != 'out_for_delivery') throw FixtureResponse.rule('delivery.photoNotAllowed');
      if (call.body['photo'] == null) {
        throw FixtureResponse.invalid({
          'photo': ['photo'],
        });
      }
      order.hasPhoto = true;
      return _answer(call.request.path, {'data': _shape(order)});
    });

    on(RequestMethod.post, '/driver/orders/{reference}/delivered', (call) {
      _count(call);
      final order = _forStep(call);
      final repeat = order.status == 'delivered' && order.lastMoveBy == order.driverId;
      if (!repeat && order.photoRequired && !order.hasPhoto) throw FixtureResponse.rule('delivery.photoRequired');
      _move(order, {'out_for_delivery'}, 'delivered');
      final cash = order.paymentMethod == 'cod' && !order.paid ? order.total : null;
      if (!repeat) {
        if (cash != null) _unsettled.insert(0, _Cash(order.reference, DateTime.now(), cash));
        _history.insert(0, {
          'reference': order.reference,
          'result': 'delivered',
          'at': DateTime.now().toIso8601String(),
          'total': order.total,
          'paymentMethod': order.paymentMethod,
          'cashCollected': cash,
        });
      }
      return _answer(call.request.path, {
        'data': {'reference': order.reference, 'status': 'delivered', 'cashCollected': cash},
      });
    });

    on(RequestMethod.post, '/driver/orders/{reference}/failed', (call) {
      _count(call);
      final order = _forStep(call);
      final reason = call.text('reason');
      const reasons = {'no_answer', 'wrong_address', 'refused', 'reschedule', 'other'};
      if (reason == null || !reasons.contains(reason)) {
        throw FixtureResponse.invalid({
          'reason': ['required'],
        });
      }
      if ((call.text('note')?.length ?? 0) > 500) {
        throw FixtureResponse.invalid({
          'note': ['max'],
        });
      }
      final repeat = order.status == 'failed_attempt' && order.lastMoveBy == order.driverId;
      _move(order, {'out_for_delivery'}, 'failed_attempt');
      if (!repeat) {
        // Staff decide what's next: the order leaves this driver's list.
        order.driverId = 0;
        _history.insert(0, {
          'reference': order.reference,
          'result': 'failed_attempt',
          'at': DateTime.now().toIso8601String(),
          'total': order.total,
          'paymentMethod': order.paymentMethod,
          'cashCollected': null,
        });
      }
      return _answer(call.request.path, {
        'data': {'reference': order.reference, 'status': 'failed_attempt'},
      });
    });

    on(RequestMethod.get, '/driver/history', (call) {
      _driver(call);
      return _paged(_history, call.integer('page') ?? 1);
    });

    on(RequestMethod.get, '/driver/cash', (call) {
      _driver(call);
      return {
        'data': {
          'held': _unsettled.fold<int>(0, (sum, c) => sum + c.amount),
          'orders': [
            for (final c in _unsettled)
              {'reference': c.reference, 'deliveredAt': c.at.toIso8601String(), 'amount': c.amount},
          ],
        },
      };
    });

    on(RequestMethod.get, '/driver/settlements', (call) {
      _driver(call);
      return _paged(_settlements, call.integer('page') ?? 1);
    });
  }

  Map<String, Object?> _me() => {
    'id': 7,
    'name': _t('كريم عبد الله', 'Karim Abdallah'),
    'phone': demoPhone,
    'phoneFormatted': Phone.format(demoPhone),
  };
}

class _Address {
  const _Address(
    this.governorateAr,
    this.governorateEn,
    this.cityAr,
    this.cityEn,
    this.streetAr,
    this.streetEn,
    this.buildingAr,
    this.buildingEn,
    this.notesAr,
    this.notesEn,
    this.latitude,
    this.longitude,
  );

  final String governorateAr;
  final String governorateEn;
  final String cityAr;
  final String cityEn;
  final String streetAr;
  final String streetEn;
  final String? buildingAr;
  final String? buildingEn;
  final String? notesAr;
  final String? notesEn;
  final double? latitude;
  final double? longitude;
}

class _Item {
  const _Item(this.nameAr, this.nameEn, this.variantAr, this.variantEn, this.sku, this.quantity);

  final String nameAr;
  final String nameEn;
  final String? variantAr;
  final String? variantEn;
  final String sku;
  final int quantity;
}

class _Order {
  _Order(
    this.reference,
    this.status,
    this.placedAt,
    this.recipientAr,
    this.recipientEn,
    this.phone,
    this.address,
    this.items,
    this.total,
    this.paymentMethod,
  );

  final String reference;
  String status;
  final DateTime placedAt;
  final String recipientAr;
  final String recipientEn;
  final String phone;
  final _Address address;
  final List<_Item> items;
  final int total;
  final String paymentMethod;
  bool paid = false;
  bool hasPhoto = false;
  bool photoRequired = false;
  int driverId = 7;
  int? lastMoveBy;
}

class _Cash {
  _Cash(this.reference, this.at, this.amount);

  final String reference;
  final DateTime at;
  final int amount;
}
