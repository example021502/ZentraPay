import 'package:uuid/uuid.dart';

DateTime? parseDateTime(String? rawValue) {
  final trimmed = rawValue?.trim() ?? '';
  if (trimmed.isEmpty) return null;
  // tryParse returns null on malformed strings instead of throwing FormatException
  return DateTime.tryParse(trimmed)?.toLocal();
}

// 2. Format the already-parsed DateTime? when rendering text
String formatDateTime(DateTime? dateTime, {String emptyFallback = '--'}) {
  if (dateTime == null) return emptyFallback;

  final local = dateTime.toLocal();
  final dateOnly =
      "${local.year}-${local.month.toString().padLeft(2, '0')}-${local.day.toString().padLeft(2, '0')}";
  final timeOnly =
      "${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}";

  return "$dateOnly • $timeOnly";
}

// Shared Uuid instance to generate RFC 4122 v4 unique identifiers
const Uuid _uuid = Uuid();

/// Generates a unique idempotency key per new transaction attempt.
///
/// Optional [prefix] (e.g., 'tx', 'remit', 'fund') helps trace logs in backend
/// and gateway audits while keeping global uniqueness via UUID v4.
String getIdempotencyKey({String prefix = 'tx'}) {
  // Generate a random 128-bit UUID v4 to prevent collisions across clients/retries
  final uniqueId = _uuid.v4();
  final cleanPrefix = prefix.trim();
  return cleanPrefix.isEmpty ? uniqueId : '${cleanPrefix}_$uniqueId';
}
