# Vision and scope

## What it is

A point-of-sale and inventory system for a neighborhood liquor store in Peru that today runs "by
eye": no sales record, no inventory, no idea what margin each product leaves.

It runs on a single Windows PC, with no internet, operated by one person behind the counter.

## Who it is for

**Primary user.** The shopkeeper, who owns the store. She is not technical. She will use the system
with customers waiting, sometimes with her hands full, sometimes late at night and tired. Every
extra click is paid for several times a day.

That has design consequences which are not negotiable:

- The sales screen must be operable **without a mouse**: scan, type quantity, charge, Enter.
- No unnecessary confirmations. No dialogs that interrupt the flow.
- Errors are explained in plain Spanish and say what to do, not what failed.
- The system must never prevent a sale. When in doubt, record it and warn afterwards. **One
  exception, accepted by the project owner on 2026-12-23:** with no license for the PC, or once its
  7 days of grace are over, it does not sell (BR-128, ADR-0043).

**Secondary user.** An assistant who occasionally covers the counter. **Decided 2026-12-09:** the
assistant gets a user of their own, with less power than the administrator: no editing of products
or prices, and no reports or margins. Both sign in with a PIN and share the cash session. See
BR-110 to BR-113 and ADR-0036. Built in Phase 2.

## Problems it solves

1. **She does not know what she has.** Merchandise arrives in packs of 6, 12, 15 and 24, and is
   sold both by unit and by pack, with no record of what is left.
2. **She does not know what she earns.** With no recorded cost there is no margin. Some products are
   probably being sold at nearly cost without her knowing.
3. **She does not know whether the drawer balances.** With no cash count, a small daily shortfall is
   invisible.
4. **She does not know whether she is exceeding the NRUS threshold.** Going over S/8,000 monthly
   without changing regime triggers retroactive exclusion, with penalties.
5. **She has no backup of anything.** It all lives in her memory.

## What it DOES do

- Catalog with multiple packagings and independent prices per packaging
- Chilled surcharge, configurable per packaging
- Returnables (bottles and crates) with deposit and exchange
- Selling with a barcode scanner and a thermal receipt
- Payment methods: cash, Yape, Plin, card, tab — and mixed payment
- Tab with a balance per customer
- Opening and closing the cash session with a cash count
- Merchandise intake by pack, with weighted average cost
- Shrinkage, adjustment, own use and external withdrawals, with a reason
- Daily, weekly and monthly reports, grouped by **business day**
- ~~NRUS threshold alert~~ Not in this version (decided 2026-12-21)
- Automatic database backup to a visible folder

## What it does NOT do, and will not

| Does not do | Why |
|---|---|
| Issue electronic tax documents | NRUS is not required to. See BR-40 to BR-44. |
| Issue invoices | NRUS cannot. |
| Delivery or pending orders | The store does not do it. |
| Wholesale with price lists | The store does not do it. |
| Multi-branch or simultaneous multi-register | One PC, one counter. |
| Selling loose or by weight | All inventory is in whole units. |
| Lots and expiry dates | Liquor does not expire within the store's horizon. |
| Accounting | It is a smart cash register, not an ERP. |
| Require internet to work | Offline-first, no exceptions. |

## Success criteria

The project has worked if, three months in:

1. She can say how much she sold yesterday without thinking about it.
2. The cash count balances, or the variance is explainable.
3. She knows which three products leave the most margin and which do not move.
4. She never lost a sale because of the system.
5. A backup exists that is less than 24 hours old.

If the system is correct but she goes back to the notebook, it failed.

## Constraints

- **Windows** on an entry-level HP PC. Assume modest resources.
- **No internet as a requirement.** There may be wifi; the system must not depend on it.
- **Hardware already purchased**: 3nStar SC050 scanner (1D, USB HID) and an 80 mm thermal printer.
  See `docs/hardware/`.
- **Zero budget** for services. Everything must run on free tiers or with no recurring cost.
- **Part-time development** by a single person, with limited access to the store's PC.

## Known risks

| Risk | Mitigation |
|---|---|
| The printer might speak TSPL instead of ESC/POS | Verify with the self-test page before writing the printing layer |
| Initial catalog loading could sink the project | It is its own roadmap phase, with a guided session |
| She abandons the system if it is slow or gets in the way | Sales screen operable by keyboard alone; never block checkout, except without a license (BR-128) |
| Data loss from disk failure | Automatic backup to a visible folder + copy to USB |
| Schema migration with real data | Mandatory migration test and automatic prior backup |

## Open questions

Pending business decisions live at the end of `docs/domain/02-business-rules.md`.
Pending technical decisions live in `docs/plan/status.md`.
