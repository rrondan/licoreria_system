# ADR-0028: Printing FFI behind a domain contract

Status: Accepted
Date: 2026-08-14

## Context

ESC/POS printing requires calling the Windows spooler through FFI. There are two possible places to
put it: a `core/services/` wrapper like the ones in the reference project, or a datasource behind a
domain contract.

Relevant data point from the audit: the 5 services in the reference project's `core/services/` had
**0% test coverage**. That is no coincidence — a concrete service with no contract is hard to
substitute in a test.

On top of that, development will probably not happen on Windows.

## Decision

The implementation lives in
`features/printing/data/datasources/windows_printer_data_source.dart`, behind a contract in
`domain/repositories/`. It uses `package:win32` with `dart:ffi`.

A `FakePrinter` writes the bytes to a file, injected by GetIt when the platform is not Windows or
when running under tests.

The native handle is **opened and closed per operation**, with `try/finally`.

## Alternatives considered

**A concrete `core/services/PrinterService`.** Shorter to write. Rejected on the coverage evidence:
that pattern produced services without a single test.

**Keeping the handle open for the whole session.** It saves the per-receipt open, which costs
milliseconds. Rejected because an open handle dies if the USB is unplugged or the printer is
switched off, and does not recover without restarting the app.

**Hand-written FFI bindings instead of `package:win32`.** Rejected: `win32` is maintained and covers
the spooler API more than adequately.

## Consequences

### Positive
- The entire sale flow can be developed and tested without Windows and without a printer.
- Switching from ESC/POS to TSPL, if the hardware demands it, means replacing one implementation.
- The per-operation lifecycle survives disconnections.

### Negative and accepted costs
- One more interface and one more fake to maintain.
- The fake does not catch real hardware failures; testing on the store's PC before handover is
  still required.
