import 'package:licoreria_system/core/database/app_database.dart';
import 'package:licoreria_system/core/database/seeds/demo_seed.dart';
import 'package:licoreria_system/core/database/seeds/history_seed.dart';

import 'fake_clock.dart';

/// The demo data and then the history, as `SEED=history` loads them at [now].
Future<bool> seedHistory(AppDatabase database, DateTime now) async {
  await DemoSeed.apply(database, at: HistorySeed.openingDate(now));
  return HistorySeed.apply(database, clock: FakeClock(now));
}

/// One query per invariant of `04-invariants.md`, each returning the rows that
/// break it.
const Map<String, String> invariantViolations = {
  'INV-01':
      'SELECT p.name FROM products p WHERE p.is_active = 1 AND '
      '(SELECT COUNT(*) FROM packagings k WHERE k.product_id = p.id '
      'AND k.is_default = 1 AND k.is_active = 1 AND k.deleted_at IS NULL) <> 1',
  'INV-02':
      'SELECT p.name FROM products p WHERE NOT EXISTS (SELECT 1 FROM '
      'packagings k WHERE k.product_id = p.id AND k.factor = 1)',
  'INV-03':
      'SELECT product_id FROM packagings WHERE is_active = 1 AND '
      'deleted_at IS NULL GROUP BY product_id, factor HAVING COUNT(*) > 1',
  'INV-04':
      'SELECT barcode FROM packagings WHERE barcode IS NOT NULL AND '
      'deleted_at IS NULL GROUP BY barcode HAVING COUNT(*) > 1',
  'INV-05':
      'SELECT k.id FROM packagings k JOIN products p ON p.id = k.product_id '
      'WHERE k.chilled_surcharge IS NOT NULL AND p.is_chillable = 0',
  'INV-06':
      'SELECT id FROM products WHERE is_returnable = 1 AND is_chillable = 1',
  'INV-07':
      'SELECT p.name FROM products p WHERE p.is_returnable = 1 AND '
      '(SELECT COUNT(*) FROM packagings k WHERE k.product_id = p.id AND '
      "k.factor = 1 AND k.type <> 'purchase' AND k.price IS NOT NULL) <> 1",
  'INV-08':
      'SELECT l.id FROM packaging_returnables l JOIN products p '
      'ON p.id = l.returnable_product_id WHERE p.is_returnable = 0 '
      'UNION ALL SELECT packaging_id FROM packaging_returnables '
      'WHERE deleted_at IS NULL '
      'GROUP BY packaging_id, returnable_product_id HAVING COUNT(*) > 1',
  'INV-09':
      "SELECT id FROM packagings WHERE type <> 'purchase' AND price IS NULL",
  'INV-10':
      'SELECT s.id FROM sales s WHERE s.total <> COALESCE((SELECT SUM(amount) '
      'FROM sale_payments p WHERE p.sale_id = s.id), -1) '
      'OR s.total <> (SELECT SUM(subtotal) FROM sale_lines l '
      'WHERE l.sale_id = s.id)',
  'INV-11':
      'SELECT s.id FROM sales s LEFT JOIN cash_sessions c '
      'ON c.id = s.cash_session_id WHERE c.id IS NULL '
      'OR s.occurred_at < c.opened_at OR s.occurred_at > c.closed_at',
  'INV-12':
      'SELECT receipt_number FROM sales GROUP BY receipt_number '
      'HAVING COUNT(*) > 1',
  'INV-13':
      "SELECT id FROM sales WHERE status = 'voided' AND (void_reason IS NULL "
      'OR voided_at IS NULL OR voided_by_user_id IS NULL)',
  'INV-14':
      "SELECT id FROM sales WHERE issued_document = 'boleta' AND total > "
      "(SELECT value FROM parameters WHERE key = 'id_number_threshold') "
      'AND customer_id_number IS NULL',
  'INV-15':
      "SELECT status FROM cash_sessions WHERE status = 'open' "
      'GROUP BY status HAVING COUNT(*) > 1',
  'INV-16':
      'SELECT id FROM cash_movements WHERE type IN '
      "('withdrawal','cash_deposit','void','external_withdrawal') "
      'AND reason IS NULL',
  'INV-17':
      "SELECT id FROM cash_sessions WHERE status = 'closed' AND "
      '(counted_amount IS NULL OR variance IS NULL OR expected_amount IS NULL '
      'OR closed_at IS NULL OR closed_by_user_id IS NULL '
      'OR expected_amount <> opening_float + COALESCE((SELECT SUM(amount) '
      'FROM cash_movements m WHERE m.cash_session_id = cash_sessions.id), 0))',
  'INV-18':
      'SELECT p.name FROM products p WHERE p.current_stock <> COALESCE(('
      'SELECT SUM(m.base_quantity) FROM stock_movements m '
      'WHERE m.product_id = p.id AND m.deleted_at IS NULL), 0)',
  'INV-19':
      'SELECT id FROM stock_movements WHERE type IN '
      "('shrinkage','adjustment','own_use','external_withdrawal') "
      'AND reason IS NULL',
  'INV-20': 'SELECT id FROM products WHERE average_cost < 0',
  'INV-21':
      'SELECT id FROM stock_movements WHERE reference_type IS NOT NULL AND '
      "reference_type NOT IN ('sale','purchase','void')",
  'INV-22':
      'SELECT c.name FROM customers c WHERE c.tab_balance <> COALESCE(('
      "SELECT SUM(CASE WHEN t.type = 'charge' THEN t.amount ELSE -t.amount END) "
      'FROM tab_movements t WHERE t.customer_id = c.id '
      'AND t.deleted_at IS NULL AND t.voided_at IS NULL), 0)',
  'INV-23':
      'SELECT p.id FROM sale_payments p JOIN sales s ON s.id = p.sale_id '
      "WHERE p.method = 'tab' AND s.customer_id IS NULL",
  'INV-24':
      "SELECT 1 WHERE NOT EXISTS (SELECT 1 FROM users WHERE role = 'admin' "
      'AND is_active = 1 AND deleted_at IS NULL)',
  'INV-25':
      "SELECT id FROM users WHERE role = 'assistant' AND "
      '(recovery_hash IS NOT NULL OR recovery_salt IS NOT NULL)',
  'INV-26':
      'SELECT LOWER(TRIM(name)) FROM suppliers WHERE deleted_at IS NULL '
      'GROUP BY LOWER(TRIM(name)) HAVING COUNT(*) > 1 '
      'UNION ALL SELECT ruc FROM suppliers WHERE ruc IS NOT NULL '
      'AND deleted_at IS NULL GROUP BY ruc HAVING COUNT(*) > 1',
};
