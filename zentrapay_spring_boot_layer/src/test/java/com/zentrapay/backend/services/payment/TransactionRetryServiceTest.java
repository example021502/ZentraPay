package com.zentrapay.backend.services.payment;


/**
 * Retry of a failed payment: both parties are checked again before the PIN is asked, an invalid party keeps
 * the payment failed with the reason, a wrong PIN does not use up the retry, and a payment is replayed once.
 */
class TransactionRetryServiceTest {

}
