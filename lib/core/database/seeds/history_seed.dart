import 'package:drift/drift.dart';
import 'package:licoreria_system/core/boleta/boleta.dart';
import 'package:licoreria_system/core/boleta/boleta_rules.dart';
import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/database/outbox_writer.dart';
import 'package:licoreria_system/core/database/seeds/demo_seed.dart';
import 'package:licoreria_system/core/database/store_cutoff.dart';
import 'package:licoreria_system/core/datasources/boleta_local_data_source.dart';
import 'package:licoreria_system/core/datasources/cash_session_local_data_source.dart';
import 'package:licoreria_system/core/datasources/inventory_local_data_source.dart';
import 'package:licoreria_system/core/datasources/tab_local_data_source.dart';
import 'package:licoreria_system/core/payments/payment_method.dart';
import 'package:licoreria_system/core/utils/business_day.dart';
import 'package:licoreria_system/core/utils/clock.dart';
import 'package:licoreria_system/features/cash/data/datasources/cash_local_data_source.dart';
import 'package:licoreria_system/features/catalog/data/datasources/catalog_local_data_source.dart';
import 'package:licoreria_system/features/catalog/domain/entities/stock_exit_type.dart';
import 'package:licoreria_system/features/purchases/data/datasources/purchases_local_data_source.dart';
import 'package:licoreria_system/features/purchases/domain/entities/handed_returnable.dart';
import 'package:licoreria_system/features/purchases/domain/entities/purchase_document_type.dart';
import 'package:licoreria_system/features/purchases/domain/entities/purchase_line.dart';
import 'package:licoreria_system/features/sales/data/datasources/sales_local_data_source.dart';
import 'package:licoreria_system/features/sales/domain/entities/cart.dart';
import 'package:licoreria_system/features/sales/domain/entities/sale_payment.dart';
import 'package:licoreria_system/features/sales/domain/entities/sellable_packaging.dart';

/// The trading history of `docs/domain/03-test-data.md`, loaded after the demo
/// data with `--dart-define=SEED=history`: 200 sales and their sessions,
/// purchases and stock exits over the 45 business days before today, and
/// today's session open with nothing sold.
///
/// **It writes through the app's own datasources**, in one transaction, so the
/// invariants hold by the same code that holds them at the counter. The sales
/// go to the datasource and not to the use case, so no receipt is queued.
/// Nothing is random: which case each sale is comes from its number.
abstract final class HistorySeed {
  /// The business days with sales, ending yesterday.
  static const int saleDays = 45;

  /// The moment to date the demo data at, so that the opening stock comes
  /// before the first sale.
  static DateTime openingDate(DateTime now) {
    final today = BusinessDay.of(
      now.millisecondsSinceEpoch,
      cutoffMinutes: BusinessDay.defaultCutoffMinutes,
    );
    return DateTime(today.year, today.month, today.day - saleDays - 1, 9);
  }

  /// Loads the history, and returns whether it did: only into the demo store,
  /// with no sale and no cash session yet, and with the demo catalog it sells
  /// still there.
  static Future<bool> apply(
    AppDatabase database, {
    Clock clock = const Clock(),
  }) async {
    final store = await database.select(database.storeTable).getSingleOrNull();
    if (store?.tradeName != DemoSeed.demoTradeName) return false;
    if (await database.salesTable.count().getSingle() > 0) return false;
    if (await database.cashSessionsTable.count().getSingle() > 0) return false;

    final history = _History(
      database,
      clock.now(),
      await database.readCutoffMinutes(),
    );
    if (!await history.read()) return false;
    await database.transaction(history.write);
    return true;
  }
}

/// The time the history is being written at, moved forward event by event.
class _SteppingClock implements Clock {
  _SteppingClock(this.current);

  DateTime current;

  @override
  DateTime now() => current;
}

const String _pilsen = 'Cerveza Pilsen 650ml retornable|Unidad';
const String _pilsenCrate = 'Cerveza Pilsen 650ml retornable|Jaba x12';
const String _can = 'Cerveza Pilsen 355ml lata|Unidad';
const String _sixPack = 'Cerveza Pilsen 355ml lata|Six-pack';
const String _cusquena = 'Cerveza Cusqueña 620ml retornable|Unidad';
const String _cusquenaCrate = 'Cerveza Cusqueña 620ml retornable|Jaba x12';
const String _water = 'Agua Cielo 625ml|Unidad';
const String _waterPack = 'Agua Cielo 625ml|Paquete x15';
const String _kola = 'Gaseosa Kola Real 3L|Unidad';
const String _inca = 'Gaseosa Inca Kola 500ml|Unidad';
const String _incaPack = 'Gaseosa Inca Kola 500ml|Paquete x12';
const String _rum = 'Ron Cartavio 750ml|Unidad';
const String _guarana = 'Gaseosa Guaraná 1.5L|Unidad';

/// What an ordinary sale picks from, in turn.
const List<String> _everyday = [
  _can,
  _pilsen,
  _water,
  _inca,
  _cusquena,
  _kola,
  _sixPack,
  _rum,
  _waterPack,
  _incaPack,
];

/// A purchase of the history: the day it arrives, and the units of each
/// product with their cost. Two of the Pilsen, at different costs.
const List<(int, List<(String, int, int)>)> _purchases = [
  (2, [(_pilsen, 240, 300), (_cusquena, 360, 380)]),
  (3, [(_can, 240, 250), (_water, 360, 90)]),
  (4, [(_kola, 96, 420), (_inca, 360, 170)]),
  (5, [(_rum, 96, 2000), (_guarana, 48, 320)]),
  (20, [(_pilsen, 240, 320)]),
  (32, [(_water, 240, 100), (_inca, 240, 180)]),
];

/// The stock exits: day, type, product, units, reason and the cash received.
const List<(int, StockExitType, String, int, String, int?)> _exits = [
  (8, StockExitType.ownUse, _can, 2, 'Consumo de la casa', null),
  (10, StockExitType.shrinkage, _water, 3, 'Envases rotos', null),
  (14, StockExitType.externalWithdrawal, _pilsen, 6, 'Pedido fuera', 2000),
  (17, StockExitType.ownUse, _inca, 1, 'Consumo de la casa', null),
  (22, StockExitType.shrinkage, _rum, 1, 'Se cayó del estante', null),
  (26, StockExitType.ownUse, _water, 2, 'Consumo de la casa', null),
  (35, StockExitType.externalWithdrawal, _kola, 2, 'Regalo al vecino', null),
  (38, StockExitType.ownUse, _can, 1, 'Consumo de la casa', null),
  (41, StockExitType.shrinkage, _kola, 1, 'Vencida', null),
];

/// The days whose drawer did not balance, and by how much.
const Map<int, int> _variances = {
  6: -500,
  12: 200,
  19: -500,
  33: -500,
  40: 200,
};

class _History {
  _History(this.database, this.now, this.cutoffMinutes)
    : clock = _SteppingClock(now) {
    final outbox = OutboxWriter(database, clock);
    final inventory = InventoryLocalDataSource(database, clock, outbox);
    final sessions = CashSessionLocalDataSource(database, clock, outbox);
    final boletas = BoletaLocalDataSource(database);
    this.sessions = sessions;
    cash = CashLocalDataSource(database, clock, outbox, sessions, boletas);
    catalog = CatalogLocalDataSource(
      database,
      clock,
      outbox,
      inventory,
      sessions,
    );
    purchases = PurchasesLocalDataSource(database, clock, outbox, inventory);
    sales = SalesLocalDataSource(
      database,
      clock,
      outbox,
      inventory,
      sessions,
      boletas,
      TabLocalDataSource(database, clock, outbox),
    );
  }

  final AppDatabase database;
  final DateTime now;
  final int cutoffMinutes;
  final _SteppingClock clock;

  late final CashSessionLocalDataSource sessions;
  late final CashLocalDataSource cash;
  late final CatalogLocalDataSource catalog;
  late final PurchasesLocalDataSource purchases;
  late final SalesLocalDataSource sales;

  /// The demo packagings, keyed as `product|packaging`.
  late final Map<String, SellablePackaging> packagings;
  late final String adminId;
  late final String assistantId;
  late final List<String> customerIds;
  late final String? supplierId;

  int _saleNumber = 0;
  int _boletaNumber = 0;

  /// Reads what the history is made of. `false` when the demo data it needs is
  /// not all there.
  Future<bool> read() async {
    final sellable = await sales.watchSellablePackagings().first;
    packagings = {
      for (final p in sellable) '${p.productName}|${p.packagingName}': p,
    };
    const needed = [..._everyday, _pilsenCrate, _cusquenaCrate, _guarana];
    if (!needed.every(packagings.containsKey)) return false;

    final users = await (database.select(
      database.usersTable,
    )..where((u) => u.isActive.equals(true) & u.deletedAt.isNull())).get();
    final admin = users.where((u) => u.role == 'admin').firstOrNull;
    if (admin == null) return false;
    adminId = admin.id;
    assistantId =
        users.where((u) => u.role == 'assistant').firstOrNull?.id ?? admin.id;

    final customers =
        await (database.select(database.customersTable)
              ..where((c) => c.tabEnabled.equals(true) & c.deletedAt.isNull())
              ..orderBy([(c) => OrderingTerm(expression: c.name)]))
            .get();
    if (customers.isEmpty) return false;
    customerIds = [for (final c in customers) c.id];

    final suppliers =
        await (database.select(database.suppliersTable)
              ..where((s) => s.deletedAt.isNull())
              ..orderBy([(s) => OrderingTerm(expression: s.name)]))
            .get();
    supplierId = suppliers.firstOrNull?.id;
    return true;
  }

  Future<void> write() async {
    final today = BusinessDay.of(
      now.millisecondsSinceEpoch,
      cutoffMinutes: cutoffMinutes,
    );
    for (var day = 0; day < HistorySeed.saleDays; day++) {
      await _writeDay(
        day,
        DateTime(
          today.year,
          today.month,
          today.day - HistorySeed.saleDays + day,
          0,
          cutoffMinutes,
        ),
      );
    }
    // Today's session, open with nothing sold, and never later than now.
    final opening = DateTime(
      today.year,
      today.month,
      today.day,
      4,
      cutoffMinutes,
    );
    clock.current = opening.isAfter(now) ? now : opening;
    await cash.openSession(openingFloat: _openingFloat, userId: adminId);
  }

  static const int _openingFloat = 10000;

  /// One business day that started at [start]: the session, what arrived, what
  /// left without a sale, the sales and the close.
  Future<void> _writeDay(int day, DateTime start) async {
    final userId = day.isEven ? adminId : assistantId;
    void at(int hours, [int minutes = 0]) =>
        clock.current = start.add(Duration(hours: hours, minutes: minutes));

    at(4);
    await cash.openSession(openingFloat: _openingFloat, userId: userId);

    for (final (arrives, lines) in _purchases) {
      if (arrives != day) continue;
      at(4, 30);
      await _buy(lines);
    }
    for (final (leaves, type, key, units, reason, amount) in _exits) {
      if (leaves != day) continue;
      at(4, 45);
      await catalog.recordStockExit(
        productId: packagings[key]!.productId,
        type: type,
        units: units,
        reason: reason,
        amount: amount,
        userId: adminId,
      );
    }

    final count = day % 9 < 4 ? 5 : 4;
    for (var i = 0; i < count; i++) {
      // Every other day the last sale is past midnight.
      if (day.isEven && i == count - 1) {
        at(19, day % 9 * 10);
      } else {
        at(5, i * 150 + day % 6 * 7);
      }
      await _sell(day, userId);
    }

    at(20, 45);
    final session = (await sessions.openSession())!;
    await cash.closeSession(
      countedAmount:
          await sessions.expectedCash(session) + (_variances[day] ?? 0),
      notes: null,
      userId: userId,
      consolidatedBoleta: null,
    );
  }

  Future<void> _buy(List<(String, int, int)> lines) async {
    final carried = <String, int>{};
    for (final (key, units, _) in lines) {
      for (final deposit in packagings[key]!.deposits) {
        carried[deposit.returnableProductId] =
            (carried[deposit.returnableProductId] ?? 0) +
            units * deposit.quantity;
      }
    }
    await purchases.recordPurchase(
      lines: [
        for (final (key, units, cost) in lines)
          PurchaseLine(
            productId: packagings[key]!.productId,
            packagingId: packagings[key]!.packagingId,
            factor: packagings[key]!.factor,
            packs: units,
            costPerPack: cost,
          ),
      ],
      documentType: PurchaseDocumentType.none,
      documentNumber: null,
      userId: adminId,
      authorizedByUserId: null,
      supplierId: supplierId,
      handedReturnables: [
        for (final MapEntry(:key, :value) in carried.entries)
          HandedReturnable(returnableProductId: key, carried: value, count: 0),
      ],
    );
  }

  /// The next sale, at the clock's time.
  Future<void> _sell(int day, String userId) async {
    final n = _saleNumber++;
    final overThreshold = n == 60 || n == 150;
    var cart = overThreshold ? _add(const Cart(), _rum, 26) : _basket(n, day);
    if (!overThreshold && n % 5 < 2) cart = _chill(cart);

    final total = cart.total;
    final onTab = n % 23 == 9;
    final payments = onTab
        ? [SalePayment(method: PaymentMethod.tab, amount: total)]
        : n % 11 == 5
        ? [
            SalePayment(method: PaymentMethod.cash, amount: total ~/ 2),
            SalePayment(method: PaymentMethod.yape, amount: total - total ~/ 2),
          ]
        : [
            SalePayment(
              method: switch (n % 7) {
                4 => PaymentMethod.yape,
                5 => PaymentMethod.plin,
                6 => PaymentMethod.card,
                _ => PaymentMethod.cash,
              },
              amount: total,
            ),
          ];
    final boleta = overThreshold || n % 14 == 2
        ? Boleta(
            series: 'B001',
            number: BoletaRules.formatNumber(++_boletaNumber),
            // Fictional, as every value here.
            customerIdNumber: overThreshold ? '00000000' : null,
          )
        : null;

    final sale = await sales.recordSale(
      cart: cart,
      payments: payments,
      userId: userId,
      boleta: boleta,
      customerId: onTab ? customerIds[n % customerIds.length] : null,
    );

    if (n % 31 != 20) return;
    clock.current = clock.current.add(const Duration(minutes: 5));
    await sales.voidSale(
      saleId: sale.id,
      reason: 'Se equivocó de producto',
      userId: adminId,
      mayVoidOthers: true,
      allowOverdraw: true,
    );
  }

  /// What sale [n] of day [day] carries: a crate with its deposits, a full or a
  /// partial exchange, or an ordinary mix.
  Cart _basket(int n, int day) {
    if (n % 17 == 3) {
      return _add(const Cart(), n.isEven ? _pilsenCrate : _cusquenaCrate, 1);
    }
    if (n % 17 == 7) {
      return _exchange(_add(const Cart(), _pilsen, 6), all: true);
    }
    if (n % 29 == 11) {
      return _exchange(_add(const Cart(), _pilsen, 12), all: false);
    }
    var cart = _add(const Cart(), _everyday[n % _everyday.length], 1 + n % 3);
    if (n % 4 == 0) {
      cart = _add(cart, _everyday[(n + 3) % _everyday.length], 1);
    }
    // Sold in the first days only, so that it shows as not moving.
    if (day < 10 && n % 3 == 0) cart = _add(cart, _guarana, 1);
    return cart;
  }

  Cart _add(Cart cart, String key, int quantity) =>
      cart.add(packagings[key]!, quantity).$1;

  /// Empties handed for the first line: every one it carries, or some.
  Cart _exchange(Cart cart, {required bool all}) {
    final line = cart.lines.first;
    return cart.setExchanged(0, {
      for (final deposit in line.packaging.deposits)
        deposit.returnableProductId: all
            ? line.carriedFor(deposit.returnableProductId)
            : line.carriedFor(deposit.returnableProductId) * 2 ~/ 3,
    });
  }

  /// [cart] with a chilled line: its first that offers it, or a bottle of water
  /// added.
  Cart _chill(Cart cart) {
    var index = cart.lines.indexWhere((line) => line.packaging.offersChilled);
    var chilled = cart;
    if (index < 0) {
      chilled = _add(cart, _water, 1);
      index = chilled.lines.length - 1;
    }
    return chilled.toggleChilled(index);
  }
}
