# Canonical lexicon ES → EN

Translation authority for the project. If a domain term is not here, **stop and ask**. Do not
translate it on your own.

**General rule:** everything in English, except the Peruvian proper nouns in §8.
**Do not translate halfway:** a term from this lexicon applies to entities, tables, columns, enum
values, BLoC events, test names and prose.

This file is the mechanical ES → EN mapping. `02-glossary.md` is its human counterpart: same terms,
with definitions and the shopkeeper's phrasing. They stay in sync.

Requirements arrive in Spanish, because that is the language the shopkeeper speaks. This table is
how they land in the code without losing anything.

---

## 1. Catalog

| Spanish | English | Identifier |
|---|---|---|
| Producto | Product | `Product` |
| Presentación | **Packaging** | `Packaging` |
| Factor | Factor | `factor` |
| Unidad base | Base unit | `baseQuantity` |
| Categoría | Category | `Category` |
| Negocio / Tienda | Store | `Store` |
| Configuración inicial | First-run setup | `setup` |
| Código de barras | Barcode | `barcode` |
| Alta rápida | Quick add | `quickAdd` |

> `Presentacion` → `Packaging` and not `Presentation`, which collides with the `presentation/`
> layer.

## 2. Returnables

| Spanish | English | Identifier |
|---|---|---|
| Envase | **Returnable** | `Returnable` |
| Jaba | Crate | `Crate` |
| Depósito (de envase) | Deposit | `deposit` |
| Canje | Exchange | `exchange` |
| Canje parcial | Partial exchange | `partialExchange` |
| Devolución de envase | Returnable refund | `returnableRefund` |

> `Envase` → `Returnable` and not `Container`, which collides with the Flutter widget and with the
> DI container.

## 3. Chilling

| Spanish | English | Identifier |
|---|---|---|
| Helada | Chilled | `isChilled` |
| Al tiempo | Ambient | absence of `isChilled` |
| Recargo por frío | Chilled surcharge | `chilledSurcharge` |
| Permite frío | Chillable | `isChillable` |

> `Chilled` / `Ambient` are the retail terms. `Cold` / `RoomTemperature` are not.

## 4. Sale

| Spanish | English | Identifier |
|---|---|---|
| Venta | Sale | `Sale` |
| Línea (de venta) | Sale line | `SaleLine` |
| Carrito | Cart | `Cart` |
| Cobro | Checkout | `Checkout` |
| Ticket interno | Receipt | `Receipt` |
| Número de ticket | Receipt number | `receiptNumber` |
| Anular | Void | `void` / `voidSale` |
| Descuento | Discount | `discount` |
| Vuelto | Change | `change` |

> `Receipt` is the internal slip **with no tax validity**. The `Boleta` is a different thing: see §8.

## 5. Customers and credit

| Spanish | English | Identifier |
|---|---|---|
| Cliente | Customer | `Customer` |
| La dueña / la usuaria | Shopkeeper | a `User` with `UserRole.admin` (ADR-0036) |
| Usuario | User | `User` |
| Administrador | Administrator | `UserRole.admin` |
| Asistente | Assistant | `UserRole.assistant` |
| PIN | PIN | `pin` / `users.pin_hash` |
| PIN actual | Current PIN | `currentPin` (BR-118) |
| Espera tras PIN incorrectos | PIN wait | `PinAttemptRules` / `users.failed_pin_attempts`, `users.pin_locked_until` (BR-117) |
| Quién atiende | Current user | `CurrentUser` |
| Cambiar usuario | Switch user | `CurrentUser.signOut` |
| Permiso | Permission | `Permission` |
| Pendiente de revisión, "Por revisar" on screen | Pending review | `pendingReview` / `products.pending_review`, `CatalogFilter.pendingReview` (BR-114) |
| Código de recuperación | Recovery code | `recoveryCode` / `users.recovery_hash` (BR-116) |
| Fiado | Tab | `Tab` |
| Cargo (de fiado) | Charge | `charge` |
| Abono | Payment | `payment` |
| Deuda anterior | Prior debt | `priorDebt` |
| Saldo | Balance | `balance` |
| Límite de crédito | Credit limit | `creditLimit` |

## 6. Cash

| Spanish | English | Identifier |
|---|---|---|
| Sesión de caja | Cash session | `CashSession` |
| Caja de un día anterior | Earlier-day session | `isFromEarlierDay` |
| Arqueo | Cash count | `CashCount` |
| Movimiento de caja | Cash movement | `CashMovement` |
| Apertura de caja | Open session | `openSession` |
| Cierre de caja | Close session | `closeSession` |
| Monto inicial | Opening float | `openingFloat` |
| Monto esperado | Expected amount | `expectedAmount` |
| Monto contado | Counted amount | `countedAmount` |
| Diferencia | Variance | `variance` |
| Retiro | Withdrawal | `withdrawal` |
| Ingreso (de efectivo) | Cash deposit | `cashDeposit` |
| Retirar más de lo que hay | Overdraw | `allowOverdraw` |
| Gaveta / cajón | Cash drawer | `openCashDrawer` |

> `Ingreso` → `cashDeposit` and not `deposit`, which is reserved for the returnable deposit.

## 7. Inventory and purchases

| Spanish | English | Identifier |
|---|---|---|
| Movimiento de stock | Stock movement | `StockMovement` |
| Stock actual | Current stock | `currentStock` |
| Stock mínimo | Reorder level | `reorderLevel` |
| Por reponer | Needs restocking | `needsRestock`, `CatalogFilter.restock` |
| Costo promedio | Average cost | `averageCost` |
| Merma | Shrinkage | `shrinkage` |
| Ajuste | Adjustment | `adjustment` |
| Autoconsumo | Own use | `ownUse` |
| Salida externa | External withdrawal | `externalWithdrawal` |
| Salida de stock | Stock exit | `StockExit` |
| Inventario inicial | Opening stock | `openingStock` |
| Conteo físico | Stocktake | `stocktake` |
| — (no shopkeeper-facing name) | Countable pack | `countablePack` |
| Unidades sueltas | Loose units | `looseUnits` |
| Compra | Purchase | `Purchase` |
| Costo por empaque | Cost per pack | `costPerPack` |
| Autorización | Authorization | `AdministratorAuthorization` |
| Proveedor | Supplier | `Supplier` |
| Motivo | Reason | `reason` |

## 8. Proper nouns — NOT TRANSLATED

| Term | Why |
|---|---|
| `RUC` | Peruvian taxpayer identification number |
| `NRUS` | Peruvian tax regime |
| `SUNAT` | Tax authority |
| `Boleta` | Tax document regulated by SUNAT, with its own legal requirements. Translating it to `Receipt` would confuse it with the internal slip, which *is* a `Receipt`. |
| `Yape`, `Plin` | Peruvian payment services |

## 9. Time and regime

| Spanish | English | Identifier |
|---|---|---|
| Día operativo | Business day | `BusinessDay` |
| Hora de corte | Cutoff hour | `cutoffHour` |
| Tope | Threshold | `threshold` |
| Cuota | Flat fee | `flatFee` |
| Categoría NRUS | NRUS category | `nrusCategory` |
| Semáforo | Status indicator | `statusIndicator` |

## 9b. Reports

| Spanish | English | Identifier |
|---|---|---|
| Reporte | Report | `PeriodReport` |
| Periodo | Period | `ReportPeriod`, `ReportPeriodKind` |
| Vendido | Sold | `sold` |
| Ganancia bruta | Gross profit | `grossProfit` |
| Margen | Margin | `marginPercent` |
| Vendido sin costo | Sold without cost | `soldWithoutCost` |
| Por frío | Chilled revenue | `chilledRevenue` |
| Depósitos cobrados | Deposits collected | `depositsCollected` |
| Por día | By day | `ReportDay` |
| Más vendidos | Best sellers | `BestSeller` |
| Sin movimiento | Non-moving product | `NonMovingProduct` |
| Por método de pago | By payment method | `PaymentTotal` |
| Por hora | By hour | `ReportHour` |
| Venta anulada | Voided sale | `VoidedSale` |
| Salidas sin venta | Exits without a sale | `StockExit` |
| Costo de mermas / de autoconsumo / de salidas externas | Shrinkage / own use / external withdrawal cost | `shrinkageCost`, `ownUseCost`, `externalWithdrawalCost` |
| Cobrado en efectivo | Cash received | `cashReceived` |
| Exportar | Export | `exportReport` |

## 10. Infrastructure

| Spanish | English | Identifier |
|---|---|---|
| Cola de impresión | Print queue | `PrintQueue` |
| Cierre de caja (el papel) | Closing summary | `ClosingSummary` |
| Retiro o ingreso en el cierre | Closing movement | `ClosingMovement` |
| Ticket sin imprimir / ticket en cola | Print job | `PrintJob` |
| — (not seen by her) | Queued print | `QueuedPrint` |
| Parámetros | Parameters | `Parameter` |
| Respaldo, copia | Backup | `backup` |
| Memoria USB | USB stick | `UsbDrive` |
| Licencia | License | `License` |
| Código de la computadora | PC code | `pcCode` |
| Días de gracia | Grace period | `gracePeriod` |
| Sembrado / seeds | Seed | `seed` |

> `Licencia` is the one of this PC (BR-128). The municipal *licencia de funcionamiento* is another thing,
> and is not modelled.

## 10b. Prose terms

Not code identifiers, but they recur across the product documents and are fixed here so they do not
drift.

| Spanish | English |
|---|---|
| Licorería | Liquor store |
| Mostrador | Counter |
| Talonario | Boleta book |
| Boleta única | Consolidated Boleta |
| Ventas sin boleta | Undocumented sales |
| Termoencogido | Shrink-wrapped |
| Jornada | Trading day |
| Regatear | To haggle |
| Sencillo | Small change |
| Comprobante | Tax document |

---

## 11. Tables

| Spanish | English |
|---|---|
| `negocio` | `store` |
| `parametros` | `parameters` |
| `categorias` | `categories` |
| `productos` | `products` |
| `presentaciones` | `packagings` |
| `presentacion_envases` | `packaging_returnables` |
| `proveedores` | `suppliers` |
| `compras` | `purchases` |
| `detalle_compra` | `purchase_lines` |
| `ventas` | `sales` |
| `detalle_venta` | `sale_lines` |
| `pagos_venta` | `sale_payments` |
| `sesiones_caja` | `cash_sessions` |
| `movimientos_caja` | `cash_movements` |
| `clientes` | `customers` |
| `movimientos_fiado` | `tab_movements` |
| `movimientos_stock` | `stock_movements` |
| `cola_impresion` | `print_queue` |
| `usuarios` | `users` |
| `sync_outbox` | `sync_outbox` |

## 12. Columns that are not a direct translation

The obvious ones follow the lexicon. These are worth pinning down.

| Spanish | English |
|---|---|
| `nombre_comercial` | `trade_name` |
| `hora_corte_dia` | `cutoff_hour` |
| `permite_descuento` | `discount_enabled` |
| `permite_frio` | `is_chillable` |
| `es_envase` | `is_returnable` |
| `es_default` | `is_default` |
| `codigo_barras` | `barcode` |
| `precio_venta` | `price` |
| `recargo_frio` | `chilled_surcharge` |
| `stock_actual` | `current_stock` |
| `stock_minimo` | `reorder_level` |
| `costo_promedio` | `average_cost` |
| `cantidad_base` | `base_quantity` |
| `cantidad_presentacion` | `packaging_quantity` |
| `factor_aplicado` | `applied_factor` |
| `costo_unitario_base` | `base_unit_cost` |
| `precio_unitario` | `unit_price` |
| `es_helado` | `is_chilled` |
| `recargo_frio_aplicado` | `applied_chilled_surcharge` |
| `es_linea_envase` | `is_returnable_line` |
| `nombre_producto` | `product_name` |
| `nombre_presentacion` | `packaging_name` |
| `numero_ticket` | `receipt_number` |
| `documento_emitido` | `issued_document` |
| `documento_serie` | `document_series` |
| `documento_numero` | `document_number` |
| `dni_cliente` | `customer_id_number` |
| `dni` | `id_number` |
| `anulada_motivo` | `void_reason` |
| `anulada_at` | `voided_at` |
| `monto_inicial` | `opening_float` |
| `monto_esperado` | `expected_amount` |
| `monto_contado` | `counted_amount` |
| `diferencia` | `variance` |
| `boleta_consolidada_serie` | `consolidated_boleta_series` |
| `boleta_consolidada_numero` | `consolidated_boleta_number` |
| `boleta_consolidada_monto` | `consolidated_boleta_amount` |
| `permite_fiado` | `tab_enabled` |
| `limite_credito` | `credit_limit` |
| `saldo_fiado` | `tab_balance` |
| `referencia_tipo` | `reference_type` |
| `referencia_id` | `reference_id` |
| `ultimo_error` | `last_error` |
| `intentos` | `attempts` |
| `motivo` | `reason` |
| `fecha` | `occurred_at` |
| `fecha_apertura` | `opened_at` |
| `fecha_cierre` | `closed_at` |
| `activo` | `is_active` |
| `orden` | `sort_order` |
| `pie_ticket` | `receipt_footer` |
| `envase_producto_id` | `returnable_product_id` |
| `entidad` / `entidad_id` | `entity` / `entity_id` |
| `operacion` | `operation` |
| `clave` / `valor` / `descripcion` | `key` / `value` / `description` |
| `direccion` / `telefono` | `address` / `phone` |
| `estado` / `tipo` / `metodo` | `status` / `type` / `method` |
| `monto` / `cantidad` / `notas` | `amount` / `quantity` / `notes` |

### `parameters` keys

| Spanish | English |
|---|---|
| `tope_mensual_cat1` | `monthly_threshold_cat1` |
| `tope_mensual_cat2` | `monthly_threshold_cat2` |
| `tope_anual_ingresos` | `annual_income_threshold` |
| `tope_anual_compras` | `annual_purchase_threshold` |
| `cuota_cat1` | `flat_fee_cat1` |
| `cuota_cat2` | `flat_fee_cat2` |
| `umbral_dni` | `id_number_threshold` |
| `umbral_comprobante` | `document_threshold` |

## 13. Enum values

**`sale_payments.method`**
`efectivo` → `cash` · `yape` → `yape` · `plin` → `plin` · `tarjeta` → `card` · `fiado` → `tab`

**`sales.status`**
`completada` → `completed` · `anulada` → `voided`

**`sales.issued_document`**
`ninguno` → `none` · `boleta_talonario` → `boleta`

> The `_book` suffix was dropped: it distinguished the paper Boleta from an electronic one that the
> NRUS does not issue and this system will never emit, so it carried no information. `boleta` is now
> the same string here and in `purchases.document_type` — one document, one value, in two tables
> that get queried together.

**`packagings.type`**
`compra` → `purchase` · `venta` → `sale` · `ambas` → `both`

**`users.role`** *(schema v3, ADR-0036)*
`administrador` → `admin` · `asistente` → `assistant`

**`cash_sessions.status`**
`abierta` → `open` · `cerrada` → `closed`

**`cash_movements.type`**
`venta` → `sale` · `anulacion` → `void` · `retiro` → `withdrawal` · `ingreso` → `cash_deposit` ·
`cobro_fiado` → `tab_payment` · `devolucion_envase` → `returnable_refund` ·
`salida_externa` → `external_withdrawal`

**`stock_movements.type`**
`inventario_inicial` → `opening_stock` · `compra` → `purchase` · `venta` → `sale` ·
`anulacion` → `void` · `merma` → `shrinkage` · `ajuste` → `adjustment` ·
`autoconsumo` → `own_use` · `salida_externa` → `external_withdrawal` ·
`devolucion_envase` → `returnable_refund`

**`stock_movements.reference_type`**
`venta` → `sale` · `compra` → `purchase` · `anulacion` → `void`

**`tab_movements.type`**
`cargo` → `charge` · `abono` → `payment`

**`purchases.document_type`**
`factura` → `invoice` · `boleta` → `boleta` · `guia` → `delivery_note` · `ninguno` → `none`

**`print_queue.type`**
`ticket_venta` → `sale_receipt` · `cierre_caja` → `session_close` · `reimpresion` → `reprint`

**`print_queue.status` and `sync_outbox.status`**
`pendiente` → `pending` · `impreso` → `printed` · `enviado` → `sent` · `fallido` → `failed`

**`sync_outbox.operation`**
`insert` · `update` · `delete` — unchanged

## 14. Documentation identifiers

| Old | New |
|---|---|
| `RN-XX` | `BR-XX` (Business Rule), exact same numbering |
| `INV-XX` | unchanged |
| `ADR-NNNN` | unchanged |

---

## False friends

These are documented in `02-glossary.md` so nobody reverts them.

| Do not use | Use | Why |
|---|---|---|
| `Presentation` | `Packaging` | Collides with the `presentation/` layer |
| `Container` | `Returnable` | Collides with the Flutter widget and with DI |
| `Receipt` for the Boleta | `Boleta` | Different documents: one internal, one regulated |
| `Deposit` for cash in | `cashDeposit` | `deposit` is the returnable deposit |
| `Credit` | `Tab` | `Tab` captures the informal neighborhood running balance |
| `Cold` | `Chilled` | `Chilled` is the retail term |
| `Waste` | `Shrinkage` | `Shrinkage` is the inventory term |
| `MinStock` | `reorderLevel` | Standard retail term |
| `Cancel` | `Void` | `Void` is annulling an already-issued document |
| `Date` for grouping | `businessDay` | The calendar date is not the grouping unit |

---

## Content that stays in Spanish

Not everything English is correct. Four categories stay:

1. **The receipt template** (`docs/hardware/escpos-printer.md`). The customer reads it at the
   counter.
2. **Seeded data** (`docs/domain/03-test-data.md`): category names, product names, customer names.
   It is on-screen content, not identifiers.
3. **Quotations from Peruvian regulation**, glossed in English alongside.
4. **The user manual** (`docs/manual/`), and the sheet of tasks to try it in `docs/qa/user-manual.md`. The
   administrator and the assistant read them.
