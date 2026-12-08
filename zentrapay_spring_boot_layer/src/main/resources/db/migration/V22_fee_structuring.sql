-- Comment: Stores configurable fee rules per transaction type, currency, corridor, and channel
CREATE TABLE fee_rules
(
    id               UUID PRIMARY KEY,
    transaction_type VARCHAR(40)    NOT NULL,           -- P2P_INTERNAL, DEPOSIT, WITHDRAWAL, FX_SWAP, CROSS_BORDER
    channel          VARCHAR(40)    NOT NULL,           -- WALLET, PAYSTACK, FLUTTERWAVE, ONAFRIQ, AFRILINK
    source_currency  VARCHAR(3)     NOT NULL,
    target_currency  VARCHAR(3)     NOT NULL,
    min_amount       NUMERIC(19, 4) NOT NULL DEFAULT 0,
    max_amount       NUMERIC(19, 4),                    -- NULL means unlimited upper bound
    fee_model        VARCHAR(20)    NOT NULL,           -- FLAT, PERCENTAGE, HYBRID
    flat_fee         NUMERIC(19, 4) NOT NULL DEFAULT 0,
    percentage_fee   NUMERIC(10, 6) NOT NULL DEFAULT 0, -- e.g., 0.015000 = 1.5%
    min_fee          NUMERIC(19, 4),                    -- Floor after percentage calculation
    max_fee          NUMERIC(19, 4),                    -- Cap after percentage calculation
    fx_markup_bps    INT            NOT NULL DEFAULT 0, -- Basis points added to base FX rate (e.g., 50 = 0.50%)
    is_active        BOOLEAN        NOT NULL DEFAULT TRUE,
    created_at       TIMESTAMPTZ    NOT NULL DEFAULT NOW()
);

-- Comment: Creates transaction_fees table to track fees extracted from user transfers and transactions
CREATE TABLE IF NOT EXISTS transaction_fees (
    id                      UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    -- Core transaction & idempotency links
    txn_id          UUID NOT NULL REFERENCES transactions(id) ON DELETE RESTRICT,
    txn_reference   VARCHAR(100) NOT NULL,
    idempotency_key         VARCHAR(128) NOT NULL,

    -- Parties & transfer details
    sender_account_identifier       TEXT,
    sender_currency_code    VARCHAR(3),
    sender_country_code     VARCHAR(3),
    receiver_account_identifier     TEXT,
    receiver_currency_code    VARCHAR(3),
    receiver_country_code     VARCHAR(3),
    payout_type             VARCHAR(32),          -- BANK, MOBILE_MONEY, WALLET, BILL, etc.
    institution_name        VARCHAR(150),
    institution_code        VARCHAR(64),
    receiver_identifier     VARCHAR(150),         -- Account number, phone number, or wallet ID
    receiver_name           VARCHAR(150),
    country_code            VARCHAR(8),           -- ISO country code (e.g., NG, GH, KE, ZW)

-- Amounts & currency (major units or consistent scale matching your monetary columns)
    transfer_amount         NUMERIC(19, 4) NOT NULL,
    total_fee              NUMERIC(19, 4) NOT NULL DEFAULT 0.0000,
    gateway_fee      NUMERIC(19, 4) NOT NULL DEFAULT 0.0000,
    platform_fee     NUMERIC(19, 4) NOT NULL DEFAULT 0.0000,
    gross_debit_amount   NUMERIC(19, 4) NOT NULL DEFAULT 0.0000,
    fee_payer               VARCHAR(24) NOT NULL DEFAULT 'SENDER', -- SENDER, RECEIVER, SPLIT, PLATFORM
    fee_rule_id           UUID NOT NULL,          -- Pricing tier / rule identifier used to compute fee

-- Gateway & settlement lifecycle
    gateway                 VARCHAR(32),          -- PAYSTACK, FLUTTERWAVE, INTERNAL
    gateway_reference       VARCHAR(150),
    status                  VARCHAR(24) NOT NULL DEFAULT 'PENDING', -- PENDING, COLLECTED, REVERSED, WAIVED

-- Audit timestamps (managed by system/database clock)
    created_at              TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at              TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    -- Guards against duplicate fee extraction for the same transfer/idempotency key
    CONSTRAINT uq_transaction_fees_idempotency UNIQUE (idempotency_key),
    CONSTRAINT chk_transaction_fees_non_negative CHECK (
                                                           transfer_amount >= 0
                                                           AND total_fee >= 0
                                                           AND gateway_fee >= 0
                                                           AND platform_fee >= 0
                                                       )
    );

CREATE INDEX IF NOT EXISTS idx_transaction_fees_transaction_id ON transaction_fees (txn_id);
CREATE INDEX IF NOT EXISTS idx_transaction_fees_reference ON transaction_fees (txn_reference);
CREATE INDEX IF NOT EXISTS idx_transaction_fees_status_created ON transaction_fees (status, created_at DESC);