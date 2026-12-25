/// Reads the code of this PC (`PcCode`) — BR-128. One implementation asks
/// Windows, another always answers the same (ADR-0028).
abstract interface class PcCodeReader {
  /// Throws an `AppError` when it cannot be read.
  Future<String> read();
}
