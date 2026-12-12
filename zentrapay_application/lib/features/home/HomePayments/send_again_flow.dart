import 'package:flutter/material.dart';

import 'package:zentrapay_application/core/models/transaction.dart';
import 'package:zentrapay_application/core/theme/app_theme.dart';
import 'package:zentrapay_application/core/utils/loading_overlay.dart';
import 'package:zentrapay_application/features/home/HomePayments/widgets/make_payment.dart';
import 'package:zentrapay_application/features/home/repository/cache_home_data.dart';

/// Latch for the shared "send again" pipeline. Set synchronously before the
/// first `await` of a run and cleared in its `finally`, so a double-tap (or
/// a second screen firing while one is already resolving) can never start a
/// second flow and an exception can never latch it shut.
bool _sendAgainInFlight = false;

/// Whether a send-again flow started by any screen is currently running.
bool get sendAgainInFlight => _sendAgainInFlight;

/// Whether [transaction] is a transfer the user *sent*.
///
/// The ledger row only ever stores the RECEIVER's identifiers, so on an
/// incoming payment (amount signed "+") the recorded counterparty is the
/// user themself — "send again" on such a row would prefill a transfer to
/// yourself. Outgoing rows (amount signed "-") hold the real counterparty,
/// which is the only case where re-sending makes sense.
bool canSendAgain(AppTransaction transaction) =>
    transaction.isDebit && !transaction.isUnsuccessful;

/// Every "pay this past counterparty again" entry point runs through here —
/// Pay's Recent Payments strip, the History page's details sheet and the
/// Home screen's Latest Activities sheet — so all three behave identically:
///
/// 1. The app's global [LoadingOverlay] (mounted above the Navigator in
///    main.dart, so it sits on top of the whole stack) is raised the moment
///    the user taps, and the backend re-search runs underneath it.
/// 2. When the search returns, the overlay drops and the regular payment
///    flow takes over: Enter Amount -> PIN -> POST /api/payments/initialize.
///
/// The re-search is best-effort: if the stored row can't satisfy the search
/// contract, the request fails, or the contact isn't an app user, a
/// recipient is rebuilt from the identifiers on the [AppTransaction] itself
/// so tapping ALWAYS reaches the amount screen instead of dead-ending.
///
/// [controller]/[onStateChanged] let the Pay screen keep its own in-flight
/// flag in sync with this flow; other screens can omit them.
Future<void> sendAgainFromTransaction({
  required BuildContext context,
  required AppTransaction transaction,
  PaymentController? controller,
  void Function(bool inFlight)? onStateChanged,
}) async {
  if (_sendAgainInFlight) return;
  _sendAgainInFlight = true;

  try {
    onStateChanged?.call(true);

    // 1. Resolve the counterparty while the global overlay is up, so the
    //    user always sees that the app is working on their tap.
    final Map<String, dynamic>? contact = await LoadingOverlay.run(
      () => _resolveContact(transaction),
      message: "Loading contact…",
    );

    if (!context.mounted) return;

    if (contact == null) {
      final messenger = ScaffoldMessenger.of(context);
      messenger.removeCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: Text("Contact empty! Contact resolution failed."),
          duration: const Duration(seconds: 3),
          behavior: SnackBarBehavior.floating,
          padding: EdgeInsets.all(AppTheme.spacingMd),
        ),
      );
    }

    final _ResolvedRecipient recipient = _buildRecipient(transaction, contact);

    // 2. Hand over to the normal flow — Enter Amount -> PIN -> submit.
    await (controller ?? PaymentController()).processPayment(
      context: context,
      recipientNameForUI: recipient.name,
      paymentType: recipient.paymentType,
      recipientMap: recipient.payload,
      onStateChanged: onStateChanged ?? (_) {},
    );
  } finally {
    _sendAgainInFlight = false;
    // Covers every exit path — including the user cancelling the amount or
    // PIN sheet, where processPayment returns without ever reporting back —
    // so the caller's flag can never stay stuck on.
    onStateChanged?.call(false);
  }
}

/// `GET /api/search/search-contact/{query}` contract (SearchContactsService):
/// the path segment is parsed as `"<receiver UUID>+<type>"` via
/// `UUID.fromString()`/`type.valueOf()` and the backend throws on
/// anything it can't parse — so only spend a round-trip when the stored row
/// can actually satisfy it. Returns null whenever the contact can't be
/// resolved; the caller then falls back to the stored identifiers.

Future<Map<String, dynamic>?> _resolveContact(
  AppTransaction transaction,
) async {
  final String txnId = transaction.id;
  final String idempotency = transaction.idempotency;

  try {
    final Map<String, dynamic> response = await SearchRepository.targetSearch(
      '$txnId+$idempotency',
    );
    return response.isEmpty ? null : response;
  } catch (e) {
    debugPrint("Recent-contact re-search failed, using stored details: $e");
    return null;
  }
}

/// The recipient payload plus display name handed to [PaymentController].
class _ResolvedRecipient {
  const _ResolvedRecipient({
    required this.payload,
    required this.paymentType,
    required this.name,
  });

  final String name;
  final Map<String, dynamic> payload;
  final String paymentType;
}

_ResolvedRecipient _buildRecipient(
  AppTransaction transaction,
  Map<String, dynamic>? contact,
) {
  final String storedName = transaction.receiverName.trim();
  final String fallbackName = storedName.isEmpty ? "Recipient" : storedName;

  // UserSearchDTO serializes the discriminator as `type`; older payloads
  // surfaced it as `userType` — accept either so INTERNAL routing never
  // silently drops to the fallback path.
  final dynamic resolvedType = contact?['type'] ?? contact?['userType'];
  if (contact != null && resolvedType?.toString() == 'APP_USER') {
    String name = "${contact['firstName'] ?? ''} ${contact['lastName'] ?? ''}"
        .trim();
    if (name.isEmpty) name = fallbackName;
    return _ResolvedRecipient(
      name: name,
      paymentType: "P2P_TRANSFER",
      payload: {
        "userId": contact['id'],
        "zentag": "${contact['zentag'] ?? ''}",
      },
    );
  }

  // Fallback: rebuild the recipient from the identifiers stored on the
  // transaction itself. POST /api/payments/initialize only executes INTERNAL
  // transfers and resolves the receiver by zentag first, falling back to
  // phone number — so stamp the stored counterparty contact in there.
  return _ResolvedRecipient(
    name: fallbackName,
    paymentType: "WITHDRAWAL",
    payload: {
      "accountIdentifier": contact?['accountIdentifier'],
      "accountName": contact?['accountName'] ?? fallbackName,
      "InstitutionName": contact?['institutionName'],
      "InstitutionCode": contact?['institutionCode'],
      "countryCode": contact?['countryCode'],
    },
  );
}
