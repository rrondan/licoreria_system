import 'package:licoreria_system/features/store/domain/entities/nrus_category.dart';
import 'package:licoreria_system/features/store/domain/entities/store.dart';
import 'package:licoreria_system/features/store/domain/entities/store_settings.dart';

/// A made-up RUC whose check digit is right. Nobody's (public repository).
const String validRuc = '10000000006';

/// A store with sensible defaults, all of it fictional.
Store buildStore({
  String tradeName = 'Licorería Prueba',
  String ruc = validRuc,
  String address = 'Av. Ficticia 123',
  String? phone = '999999999',
  NrusCategory nrusCategory = NrusCategory.category1,
  int cutoffHour = 300,
  String? receiptFooter = 'Gracias por su compra',
}) => Store(
  tradeName: tradeName,
  ruc: ruc,
  address: address,
  phone: phone,
  nrusCategory: nrusCategory,
  cutoffHour: cutoffHour,
  receiptFooter: receiptFooter,
);

StoreSettings buildStoreSettings({
  Store? store,
  int cutoffHour = 300,
  bool canChangeCutoff = true,
}) => StoreSettings(
  store: store,
  cutoffHour: cutoffHour,
  canChangeCutoff: canChangeCutoff,
  category1Limit: 500000,
  category2Limit: 800000,
);
