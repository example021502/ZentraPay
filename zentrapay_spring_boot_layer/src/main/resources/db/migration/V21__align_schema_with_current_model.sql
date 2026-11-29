-- Brings the schema in line with the current entities.
-- Tables and columns are renamed rather than recreated so existing rows are kept. Tables with no
-- replacement (wallets, gateway_providers, gateway_countries, user_savings ...) are left in place, unused.

-- ============================================================ gateways, countries, currencies

CREATE TABLE gateways (
    id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    code        varchar(255) NOT NULL UNIQUE,
    name        varchar(255) NOT NULL,
    description varchar(255),
    active      boolean      NOT NULL DEFAULT true,
    created_at  timestamp(6) NOT NULL DEFAULT now()
);

INSERT INTO gateways (id, code, name, description, active, created_at)
SELECT provider_id, upper(provider_name), upper(provider_name), description, is_active, coalesce(created_at, now())
FROM gateway_providers;

INSERT INTO gateways (code, name, description)
VALUES ('PAYSTACK', 'PAYSTACK', 'National payments (first choice)'),
       ('FLUTTERWAVE', 'FLUTTERWAVE', 'National payments (failover) and bills'),
       ('ONAFRIQ', 'ONAFRIQ', 'Cross-border payments')
ON CONFLICT (code) DO NOTHING;

CREATE TABLE countries (
    code       varchar(3) PRIMARY KEY,
    name       varchar(80)  NOT NULL,
    dial_code  varchar(6),
    gateway    varchar(20),
    active     boolean      NOT NULL DEFAULT true,
    created_at timestamp(6) NOT NULL DEFAULT now(),
    updated_at timestamp(6) NOT NULL DEFAULT now()
);

INSERT INTO countries (code, name, dial_code, gateway, active, created_at, updated_at)
SELECT upper(trim(country_code)),
       country_name,
       dial_code,
       CASE
           WHEN lower(gateways) LIKE '%paystack%' THEN 'PAYSTACK'
           WHEN lower(gateways) LIKE '%flutterwave%' THEN 'FLUTTERWAVE'
           WHEN lower(gateways) LIKE '%onafriq%' THEN 'ONAFRIQ'
           END,
       active,
       created_at,
       updated_at
FROM gateway_countries;

-- country_code lists every country using the currency (comma separated, e.g. XOF)
CREATE TABLE currencies (
    code         varchar(3) PRIMARY KEY,
    name         varchar(80)  NOT NULL,
    country_code varchar(80)  NOT NULL,
    active       boolean      NOT NULL DEFAULT true,
    created_at   timestamp(6) NOT NULL DEFAULT now(),
    updated_at   timestamp(6) NOT NULL DEFAULT now()
);

INSERT INTO currencies (code, name, country_code, active)
SELECT upper(trim(g.default_currency)),
       coalesce(min(n.name), upper(trim(g.default_currency))),
       string_agg(upper(trim(g.country_code)), ',' ORDER BY g.country_code),
       bool_or(g.active)
FROM gateway_countries g
         LEFT JOIN (VALUES ('AOA', 'Angolan Kwanza'), ('BIF', 'Burundian Franc'), ('BWP', 'Botswana Pula'),
                           ('CDF', 'Congolese Franc'), ('CVE', 'Cape Verdean Escudo'), ('DJF', 'Djiboutian Franc'),
                           ('DZD', 'Algerian Dinar'), ('EGP', 'Egyptian Pound'), ('ERN', 'Eritrean Nakfa'),
                           ('ETB', 'Ethiopian Birr'), ('GBP', 'British Pound'), ('GHS', 'Ghanaian Cedi'),
                           ('GMD', 'Gambian Dalasi'), ('GNF', 'Guinean Franc'), ('KES', 'Kenyan Shilling'),
                           ('KMF', 'Comorian Franc'), ('LRD', 'Liberian Dollar'), ('LSL', 'Lesotho Loti'),
                           ('LYD', 'Libyan Dinar'), ('MAD', 'Moroccan Dirham'), ('MGA', 'Malagasy Ariary'),
                           ('MRU', 'Mauritanian Ouguiya'), ('MUR', 'Mauritian Rupee'), ('MWK', 'Malawian Kwacha'),
                           ('MZN', 'Mozambican Metical'), ('NAD', 'Namibian Dollar'), ('NGN', 'Nigerian Naira'),
                           ('RWF', 'Rwandan Franc'), ('SCR', 'Seychellois Rupee'), ('SDG', 'Sudanese Pound'),
                           ('SLL', 'Sierra Leonean Leone'), ('SOS', 'Somali Shilling'),
                           ('SSP', 'South Sudanese Pound'), ('STN', 'Sao Tome and Principe Dobra'),
                           ('SZL', 'Swazi Lilangeni'), ('TND', 'Tunisian Dinar'), ('TZS', 'Tanzanian Shilling'),
                           ('UGX', 'Ugandan Shilling'), ('USD', 'US Dollar'),
                           ('XAF', 'Central African CFA Franc'), ('XOF', 'West African CFA Franc'),
                           ('ZAR', 'South African Rand'), ('ZMW', 'Zambian Kwacha'),
                           ('ZWL', 'Zimbabwean Dollar')) AS n(code, name)
                   ON n.code = upper(trim(g.default_currency))
GROUP BY upper(trim(g.default_currency));

-- ============================================================ users and accounts

ALTER TABLE users RENAME COLUMN user_id TO id;
ALTER TABLE users ALTER COLUMN country_code TYPE varchar(3);
ALTER TABLE users ADD COLUMN version bigint NOT NULL DEFAULT 0;

ALTER TABLE accounts RENAME TO virtual_accounts;
ALTER TABLE virtual_accounts RENAME COLUMN account_id TO id;
ALTER TABLE virtual_accounts RENAME COLUMN account_name TO label;
ALTER TABLE virtual_accounts
    ADD COLUMN user_id      uuid,
    ADD COLUMN account_type varchar(40)  NOT NULL DEFAULT 'USER',
    ADD COLUMN phone_number varchar(40)  NOT NULL DEFAULT '',
    ADD COLUMN email        varchar(120) NOT NULL DEFAULT '',
    ADD COLUMN version      bigint       NOT NULL DEFAULT 0;
UPDATE virtual_accounts a SET user_id = w.user_id FROM wallets w WHERE w.wallet_id = a.wallet_id;
UPDATE virtual_accounts a
SET phone_number = coalesce(u.phone_number, ''),
    email        = coalesce(u.email, '')
FROM users u
WHERE u.id = a.user_id;
ALTER TABLE virtual_accounts DROP CONSTRAINT fk_accounts_wallet;
ALTER TABLE virtual_accounts
    ALTER COLUMN user_id SET NOT NULL,
    ALTER COLUMN wallet_id DROP NOT NULL,
    ALTER COLUMN zentag TYPE varchar(128);
ALTER TABLE virtual_accounts
    ADD CONSTRAINT fk_virtual_accounts_user FOREIGN KEY (user_id) REFERENCES users (id),
    ADD CONSTRAINT uk_virtual_accounts_user_currency UNIQUE (user_id, currency_code);
CREATE INDEX idx_virtual_accounts_user_id ON virtual_accounts (user_id);

CREATE TABLE accounts_limits (
    id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    currency_code varchar(3)    NOT NULL,
    kyc_tier      smallint      NOT NULL,
    limit_amount  numeric(19, 4) NOT NULL,
    created_at    timestamp(6)  NOT NULL DEFAULT now(),
    updated_at    timestamp(6)  NOT NULL DEFAULT now(),
    CONSTRAINT uk_accounts_limits_tier_currency UNIQUE (kyc_tier, currency_code)
);

ALTER TABLE crypto_accounts RENAME COLUMN account_id TO id;
ALTER TABLE crypto_accounts RENAME COLUMN wallet_address TO address;
ALTER TABLE crypto_accounts ADD COLUMN user_id uuid;
UPDATE crypto_accounts c SET user_id = w.user_id FROM crypto_wallets w WHERE w.wallet_id = c.wallet_id;
ALTER TABLE crypto_accounts DROP CONSTRAINT fk_crypto_accounts_wallet;
ALTER TABLE crypto_accounts
    ALTER COLUMN user_id SET NOT NULL,
    ALTER COLUMN wallet_id DROP NOT NULL;

-- ============================================================ profile and KYC

ALTER TABLE user_profiles ADD COLUMN country_code varchar(3);
UPDATE user_profiles p
SET country_code = coalesce(p.nationality_country_code, u.country_code)
FROM users u
WHERE u.id = p.user_id;

CREATE TABLE user_identity_verifications (
    id                        uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id                   uuid         NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    country_code              varchar(2)   NOT NULL,
    identity_type_key         varchar(40)  NOT NULL,
    identity_number_encrypted text         NOT NULL,
    masked_identity_number    varchar(40),
    verification_status       varchar(20)  NOT NULL,
    provider_reference        varchar(120),
    rejection_reason          varchar(500),
    front_image_url           text,
    back_image_url            text,
    selfie_image_url          text,
    issue_date                date,
    expiry_date               date,
    verified_at               timestamp(6),
    created_at                timestamp(6) NOT NULL DEFAULT now(),
    updated_at                timestamp(6) NOT NULL DEFAULT now()
);
CREATE INDEX idx_user_id_verifications_user_status ON user_identity_verifications (user_id, verification_status);

CREATE TABLE user_kyc_documents (
    id                       uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id                  uuid         NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    verification_id          uuid,
    document_type            varchar(40),
    document_number          varchar(80),
    document_issuing_country varchar(3),
    document_expiration_date date,
    kyc_status               varchar(20)  NOT NULL,
    front_image_url          varchar(512),
    back_image_url           varchar(512),
    selfie_image_url         varchar(512),
    verification_status      varchar(30)  NOT NULL,
    rejection_reason         varchar(500),
    kyc_reviewed_at          timestamp(6),
    kyc_reviewed_by          uuid,
    kyc_review_note          varchar(500),
    version                  bigint       NOT NULL DEFAULT 0,
    submitted_at             timestamp(6) NOT NULL DEFAULT now(),
    updated_at               timestamp(6) NOT NULL DEFAULT now()
);
CREATE INDEX idx_user_kyc_documents_user_id ON user_kyc_documents (user_id);
CREATE INDEX idx_user_kyc_documents_user_status ON user_kyc_documents (user_id, verification_status);

INSERT INTO user_kyc_documents (user_id, document_type, document_number, document_issuing_country,
                                document_expiration_date, kyc_status, front_image_url, back_image_url,
                                selfie_image_url, verification_status, kyc_reviewed_at, kyc_reviewed_by,
                                kyc_review_note, submitted_at, updated_at)
SELECT p.user_id,
       CASE
           WHEN p.identity_document_type IS NULL THEN NULL
           WHEN p.identity_document_type = 'PASSPORT' THEN 'PASSPORT'
           WHEN p.identity_document_type = 'DRIVERS_LICENSE' THEN 'DRIVER_LICENCE'
           ELSE 'NATIONAL_ID'
           END,
       p.identity_document_number,
       left(p.identity_document_issuing_country_code, 3),
       p.identity_document_expiration_date,
       s.status,
       coalesce(p.id_document_front_image_url, p.id_document_front_path),
       coalesce(p.id_document_back_image_url, p.id_document_back_path),
       coalesce(p.selfie_image_url, p.selfie_path),
       s.status,
       p.kyc_reviewed_at,
       p.kyc_reviewed_by,
       p.kyc_review_note,
       coalesce(p.kyc_submitted_at, p.updated_at, now()),
       coalesce(p.updated_at, now())
FROM user_profiles p
         CROSS JOIN LATERAL (SELECT CASE
                                        WHEN lower(p.kyc_status) = 'verified' THEN 'VERIFIED'
                                        WHEN lower(p.kyc_status) = 'rejected' THEN 'REJECTED'
                                        WHEN lower(p.kyc_status) IN ('submitted', 'pending_review', 'in_review', 'under_review')
                                            THEN 'SUBMITTED'
                                        ELSE 'PENDING'
                                        END AS status) s
WHERE p.identity_document_number IS NOT NULL
   OR p.id_document_front_image_url IS NOT NULL
   OR p.id_document_front_path IS NOT NULL
   OR p.selfie_image_url IS NOT NULL
   OR p.selfie_path IS NOT NULL
   OR lower(p.kyc_status) <> 'pending';

CREATE TABLE supported_identity_types (
    id                 integer GENERATED BY DEFAULT AS IDENTITY PRIMARY KEY,
    country_code       varchar(3)   NOT NULL,
    currency_code      varchar(3)   NOT NULL,
    identity_type_key  varchar(40)  NOT NULL,
    identity_type_name varchar(100) NOT NULL,
    is_active          boolean      NOT NULL DEFAULT true,
    regex_pattern      varchar(255) NOT NULL,
    created_at         timestamp(6) NOT NULL DEFAULT now(),
    updated_at         timestamp(6) NOT NULL DEFAULT now(),
    CONSTRAINT uk_supported_id_types_country_currency_key UNIQUE (country_code, currency_code, identity_type_key)
);

ALTER TABLE merchant_profiles DROP CONSTRAINT merchant_profiles_business_category_code_fkey;
ALTER TABLE merchant_profiles RENAME COLUMN user_id TO id;
ALTER TABLE merchant_profiles RENAME COLUMN business_name TO name;
ALTER TABLE merchant_profiles RENAME COLUMN business_registration_number TO reg_number;
ALTER TABLE merchant_profiles RENAME COLUMN tax_identification_number TO tax_number;
ALTER TABLE merchant_profiles RENAME COLUMN business_category_code TO category_code;

CREATE TABLE business_branches (
    id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    business_id uuid,
    name        varchar(120) NOT NULL,
    address     varchar(255),
    city        varchar(255),
    state       varchar(255),
    created_at  timestamp(6) NOT NULL DEFAULT now(),
    updated_at  timestamp(6) NOT NULL DEFAULT now()
);

-- ============================================================ security, settings, documents

ALTER TABLE security_settings RENAME TO settings;
ALTER TABLE settings RENAME COLUMN settings_id TO id;

ALTER TABLE login_history RENAME COLUMN login_id TO id;

ALTER TABLE credential_reset_requests RENAME COLUMN request_id TO id;

ALTER TABLE fraud_alerts RENAME TO alerts;
ALTER TABLE alerts RENAME COLUMN alert_id TO id;
ALTER TABLE alerts RENAME COLUMN alert_type TO name;
ALTER TABLE alerts DROP CONSTRAINT fraud_alerts_severity_check;
UPDATE alerts SET severity = 'HIGH' WHERE severity = 'CRITICAL';
ALTER TABLE alerts ADD CONSTRAINT alerts_severity_check CHECK (severity IN ('LOW', 'MEDIUM', 'HIGH'));

ALTER TABLE voice_commands RENAME TO voice_ai_commands;
ALTER TABLE voice_ai_commands RENAME COLUMN command_id TO id;
ALTER TABLE voice_ai_commands DROP CONSTRAINT voice_commands_command_type_check;
ALTER TABLE voice_ai_commands
    ADD CONSTRAINT voice_ai_commands_type_check CHECK (command_type IN ('VOICE', 'CHAT', 'TEXT'));

ALTER TABLE legal_documents RENAME TO documents;
ALTER TABLE documents RENAME COLUMN document_id TO id;
ALTER TABLE documents RENAME COLUMN document_type TO doc_key;
ALTER TABLE documents DROP CONSTRAINT legal_documents_title_key;
ALTER TABLE documents
    ADD COLUMN service_code varchar(32)  NOT NULL DEFAULT 'PLATFORM',
    ADD COLUMN version      integer,
    ADD COLUMN updated_at   timestamp(6) NOT NULL DEFAULT now(),
    ALTER COLUMN document_version DROP NOT NULL;
UPDATE documents d
SET version = n.version
FROM (SELECT id, row_number() OVER (PARTITION BY doc_key ORDER BY effective_date, created_at) AS version
      FROM documents) n
WHERE n.id = d.id;
ALTER TABLE documents
    ALTER COLUMN version SET NOT NULL,
    ADD CONSTRAINT uk_documents_doc_key_version UNIQUE (doc_key, version);
CREATE INDEX idx_documents_service_active ON documents (service_code, is_active);

ALTER TABLE user_consents RENAME COLUMN consent_id TO id;
ALTER TABLE user_consents ADD COLUMN device_info varchar(255);

ALTER TABLE user_services RENAME COLUMN user_service_id TO id;

ALTER TABLE notifications RENAME COLUMN notification_id TO id;
ALTER TABLE notifications ALTER COLUMN message TYPE varchar(1000);

-- ============================================================ payment catalogue

ALTER TABLE banks RENAME COLUMN bank_id TO id;
ALTER TABLE banks RENAME COLUMN bank_name TO name;
ALTER TABLE banks ALTER COLUMN name DROP DEFAULT;
DROP INDEX IF EXISTS idx_banks_routing_number;
ALTER TABLE banks
    ALTER COLUMN max_daily_value TYPE numeric(19, 4)
        USING CASE WHEN trim(max_daily_value) ~ '^[0-9]+(\.[0-9]+)?$' THEN trim(max_daily_value)::numeric END,
    ALTER COLUMN max_weekly_value TYPE numeric(19, 4)
        USING CASE WHEN trim(max_weekly_value) ~ '^[0-9]+(\.[0-9]+)?$' THEN trim(max_weekly_value)::numeric END,
    ALTER COLUMN max_monthly_value TYPE numeric(19, 4)
        USING CASE WHEN trim(max_monthly_value) ~ '^[0-9]+(\.[0-9]+)?$' THEN trim(max_monthly_value)::numeric END,
    ALTER COLUMN min_txn_limit TYPE numeric(19, 4)
        USING CASE WHEN trim(min_txn_limit) ~ '^[0-9]+(\.[0-9]+)?$' THEN trim(min_txn_limit)::numeric END,
    ALTER COLUMN max_txn_limit TYPE numeric(19, 4)
        USING CASE WHEN trim(max_txn_limit) ~ '^[0-9]+(\.[0-9]+)?$' THEN trim(max_txn_limit)::numeric END;
ALTER TABLE banks ALTER COLUMN active DROP DEFAULT;
ALTER TABLE banks
    ALTER COLUMN active TYPE varchar(30) USING CASE WHEN active THEN 'ACTIVE' ELSE 'SUSPENDED' END;
ALTER TABLE banks ALTER COLUMN active SET DEFAULT 'ACTIVE';
UPDATE banks SET gateway = upper(gateway);
UPDATE banks SET gateway = 'PAYSTACK', active = 'SUSPENDED'
WHERE gateway NOT IN ('PAYSTACK', 'FLUTTERWAVE', 'ONAFRIQ');

ALTER TABLE user_bank RENAME COLUMN user_bank_id TO id;
ALTER TABLE user_bank ADD COLUMN balance_synced_at timestamp(6);
UPDATE user_bank SET connection_status = upper(connection_status);
UPDATE user_bank SET connection_status = 'INACTIVE'
WHERE connection_status NOT IN ('ACTIVE', 'INACTIVE', 'RE_AUTH_REQUIRED');

ALTER TABLE momo_providers RENAME COLUMN provider_id TO id;
ALTER TABLE momo_providers RENAME COLUMN global_code TO code;
ALTER TABLE momo_providers ALTER COLUMN code DROP DEFAULT;
ALTER TABLE momo_providers ALTER COLUMN code TYPE varchar(60);
ALTER TABLE momo_providers ADD COLUMN gateway_id uuid;
-- One row per gateway and network. A network can be mapped to the same gateway more than once
-- ('PAYSTACK' and 'paystack'), so only the latest of those mappings counts.
-- The first mapping (Paystack when present) stays on the existing row ...
CREATE TEMPORARY TABLE momo_rows ON COMMIT DROP AS
SELECT d.provider_id,
       d.gateway_code,
       d.gateway_id,
       row_number() OVER (PARTITION BY d.provider_id
           ORDER BY CASE d.gateway WHEN 'PAYSTACK' THEN 0 WHEN 'FLUTTERWAVE' THEN 1 ELSE 2 END) AS position
FROM (SELECT DISTINCT ON (m.provider_id, g.id) m.provider_id,
                                               m.gateway_code,
                                               g.id   AS gateway_id,
                                               g.code AS gateway
      FROM momo_gateway_mappings m
               JOIN gateways g ON g.code = upper(trim(m.gateway))
      ORDER BY m.provider_id, g.id, m.updated_at DESC, m.id) d;
UPDATE momo_providers p
SET gateway_id = r.gateway_id,
    code       = r.gateway_code
FROM momo_rows r
WHERE r.provider_id = p.id
  AND r.position = 1;
-- ... and every other mapping gets a row of its own
INSERT INTO momo_providers (id, name, code, country_code, gateway_id, active, created_at, updated_at)
SELECT gen_random_uuid(), p.name, r.gateway_code, p.country_code, r.gateway_id, p.active, p.created_at, p.updated_at
FROM momo_rows r
         JOIN momo_providers p ON p.id = r.provider_id
WHERE r.position > 1;
UPDATE momo_providers SET gateway_id = (SELECT id FROM gateways WHERE code = 'PAYSTACK') WHERE gateway_id IS NULL;
-- Two networks that ended up with the same gateway code in one country are the same entry: keep the
-- active, most recently updated one
DELETE
FROM momo_providers
WHERE id IN (SELECT id
             FROM (SELECT id,
                          row_number() OVER (PARTITION BY gateway_id, code, country_code
                              ORDER BY active DESC, updated_at DESC, id) AS position
                   FROM momo_providers) d
             WHERE d.position > 1);
-- Keep one row per (gateway_id, code, country_code) before adding the unique constraint
DELETE FROM momo_providers a
    USING momo_providers b
WHERE a.ctid > b.ctid
  AND a.gateway_id = b.gateway_id
  AND a.code = b.code
  AND a.country_code = b.country_code;
-- -- Remove the failed V21 entry from Flyway history
-- DELETE FROM flyway_schema_history
-- WHERE version = '21'
--   AND success = false;
ALTER TABLE momo_providers
    ALTER COLUMN gateway_id SET NOT NULL,
    ADD CONSTRAINT uk_momo_providers_gateway_code_country UNIQUE (gateway_id, code, country_code);

ALTER TABLE payment_channels DROP CONSTRAINT payment_channels_pkey;
ALTER TABLE payment_channels
    ADD COLUMN id         uuid         NOT NULL DEFAULT gen_random_uuid(),
    ADD COLUMN created_at timestamp(6) NOT NULL DEFAULT now(),
    ADD COLUMN updated_at timestamp(6) NOT NULL DEFAULT now();
UPDATE payment_channels SET gateway = upper(gateway);
ALTER TABLE payment_channels
    ADD CONSTRAINT payment_channels_pkey PRIMARY KEY (id),
    ADD CONSTRAINT uk_payment_channels_gateway_code_country UNIQUE (gateway, channel_code, country_code);

ALTER TABLE bill_providers DROP CONSTRAINT bill_providers_category_code_fkey;
ALTER TABLE bill_providers DROP CONSTRAINT fk_bill_providers_category_code;
ALTER TABLE bill_providers RENAME COLUMN provider_id TO id;
ALTER TABLE bill_providers RENAME COLUMN biller_code TO code;
ALTER TABLE bill_providers RENAME COLUMN biller_name TO name;
ALTER TABLE bill_providers
    ALTER COLUMN code DROP DEFAULT,
    ALTER COLUMN name DROP DEFAULT,
    ALTER COLUMN gateway DROP DEFAULT;
UPDATE bill_providers
SET gateway = CASE
                  WHEN upper(gateway) IN ('PAYSTACK', 'FLUTTERWAVE', 'ONAFRIQ') THEN upper(gateway)
                  ELSE 'FLUTTERWAVE' END;
UPDATE bill_providers SET channel_code = code WHERE channel_code IS NULL;
ALTER TABLE bill_providers
    ALTER COLUMN gateway SET NOT NULL,
    ALTER COLUMN channel_code SET NOT NULL;

ALTER TABLE service_providers DROP CONSTRAINT service_providers_category_code_fkey;
ALTER TABLE service_providers RENAME COLUMN provider_id TO id;
ALTER TABLE service_providers RENAME COLUMN provider_code TO code;
ALTER TABLE service_providers RENAME COLUMN provider_name TO name;

ALTER TABLE gateway_recipients DROP CONSTRAINT fk_gateway_recipients_customer_same_gateway;
ALTER TABLE gateway_recipients DROP CONSTRAINT gateway_recipients_gateway_id_fkey;
ALTER TABLE gateway_recipients DROP CONSTRAINT uq_gateway_recipient_destination;
ALTER TABLE gateway_customers DROP CONSTRAINT gateway_customers_gateway_id_fkey;
ALTER TABLE gateway_customers DROP CONSTRAINT uq_gateway_customer_id_gateway;
ALTER TABLE gateway_customers DROP CONSTRAINT uq_gateway_customer_user_gateway;

ALTER TABLE gateway_customers DROP CONSTRAINT gateway_customers_pkey;
ALTER TABLE gateway_customers RENAME COLUMN id TO legacy_id;
ALTER TABLE gateway_customers ALTER COLUMN legacy_id DROP IDENTITY IF EXISTS;
ALTER TABLE gateway_customers ALTER COLUMN legacy_id DROP NOT NULL;
ALTER TABLE gateway_customers ALTER COLUMN legacy_id DROP DEFAULT;
ALTER TABLE gateway_customers RENAME COLUMN gateway_customer_id TO gateway_customer_code;
ALTER TABLE gateway_customers
    ADD COLUMN id           uuid         NOT NULL DEFAULT gen_random_uuid(),
    ADD COLUMN active       boolean      NOT NULL DEFAULT true,
    ADD COLUMN gateway      varchar(255),
    ADD COLUMN name         varchar(255) NOT NULL DEFAULT '',
    ADD COLUMN phone_number varchar(255) NOT NULL DEFAULT '',
    ADD COLUMN metadata     jsonb;
UPDATE gateway_customers c SET gateway = g.code FROM gateways g WHERE g.id = c.gateway_id;
UPDATE gateway_customers c
SET name         = trim(concat_ws(' ', u.first_name, u.last_name)),
    phone_number = coalesce(u.phone_number, ''),
    email        = coalesce(c.email, u.email)
FROM users u
WHERE u.id = c.user_id;
UPDATE gateway_customers SET created_at = now() WHERE created_at IS NULL;
ALTER TABLE gateway_customers
    ALTER COLUMN gateway SET NOT NULL,
    ALTER COLUMN gateway_id DROP NOT NULL,
    ADD CONSTRAINT gateway_customers_pkey PRIMARY KEY (id),
    ADD CONSTRAINT uk_gateway_customers_user_gateway UNIQUE (user_id, gateway);

ALTER TABLE gateway_recipients DROP CONSTRAINT gateway_recipients_pkey;
ALTER TABLE gateway_recipients RENAME COLUMN id TO legacy_id;
ALTER TABLE gateway_recipients ALTER COLUMN legacy_id DROP IDENTITY IF EXISTS;
ALTER TABLE gateway_recipients ALTER COLUMN legacy_id DROP NOT NULL;
ALTER TABLE gateway_recipients ALTER COLUMN legacy_id DROP DEFAULT;
ALTER TABLE gateway_recipients RENAME COLUMN channel_code TO institution_code;
ALTER TABLE gateway_recipients
    ADD COLUMN id               uuid        NOT NULL DEFAULT gen_random_uuid(),
    ADD COLUMN currency         varchar(3),
    ADD COLUMN payout_type      varchar(32),
    ADD COLUMN rail_type        varchar(32),
    ADD COLUMN gateway          varchar(255),
    ADD COLUMN institution_name varchar(255);
UPDATE gateway_recipients r SET gateway = g.code FROM gateways g WHERE g.id = r.gateway_id;
UPDATE gateway_recipients r
SET currency = c.default_currency
FROM users u
         JOIN gateway_countries c ON c.country_code = u.country_code
WHERE u.id = r.user_id;
UPDATE gateway_recipients
SET currency    = coalesce(currency, 'GHS'),
    rail_type   = lower(checkout_type),
    payout_type = CASE
                      WHEN lower(checkout_type) LIKE '%mo%' THEN 'MOBILE_MONEY'
                      ELSE 'BANK' END;
ALTER TABLE gateway_recipients
    ALTER COLUMN currency SET NOT NULL,
    ALTER COLUMN payout_type SET NOT NULL,
    ALTER COLUMN rail_type SET NOT NULL,
    ALTER COLUMN gateway SET NOT NULL,
    ALTER COLUMN gateway_id DROP NOT NULL,
    ALTER COLUMN checkout_type DROP NOT NULL,
    ALTER COLUMN customer_id DROP NOT NULL,
    ADD CONSTRAINT gateway_recipients_pkey PRIMARY KEY (id);

ALTER TABLE user_bill_providers DROP CONSTRAINT IF EXISTS uq_user_bill_provider;
DROP INDEX IF EXISTS uq_user_bill_provider;
ALTER TABLE user_bill_providers RENAME COLUMN user_bill_provider_id TO id;
ALTER TABLE user_bill_providers
    ADD COLUMN active        boolean      NOT NULL DEFAULT true,
    ADD COLUMN label         varchar(100),
    ADD COLUMN currency_code varchar(120) NOT NULL DEFAULT '',
    ADD COLUMN customer_name varchar(150);
UPDATE user_bill_providers l
SET currency_code = c.default_currency
FROM bill_providers p
         JOIN gateway_countries c ON c.country_code = p.country_code
WHERE p.id = l.provider_id;
ALTER TABLE user_bill_providers
    ADD CONSTRAINT uk_user_bill_providers_user_provider_ref UNIQUE (user_id, provider_id, account_reference);

-- ============================================================ cards

ALTER TABLE cards RENAME COLUMN card_id TO id;
ALTER TABLE cards DROP CONSTRAINT cards_card_type_check;
UPDATE cards SET card_type = 'VIRTUAL_CARD' WHERE card_type = 'VIRTUAL';
UPDATE cards SET card_type = 'PHYSICAL_CARD' WHERE card_type = 'PHYSICAL';

ALTER TABLE user_cards RENAME COLUMN expiry_month TO exp_month;
ALTER TABLE user_cards RENAME COLUMN expiry_year TO exp_year;
ALTER TABLE user_cards DROP CONSTRAINT user_cards_status_check;
ALTER TABLE user_cards
    ADD COLUMN account_id      uuid,
    ADD COLUMN billing_country varchar(3),
    ADD COLUMN is_default      boolean NOT NULL DEFAULT false,
    ADD COLUMN last_used_at    timestamp(6),
    ADD COLUMN provider        varchar(20),
    ADD COLUMN brand           varchar(30),
    ADD COLUMN signature       varchar(120),
    ADD COLUMN token_encrypted text,
    ADD COLUMN name            varchar(255),
    ADD COLUMN type            varchar(255),
    ALTER COLUMN card_id DROP NOT NULL,
    ALTER COLUMN exp_month DROP NOT NULL,
    ALTER COLUMN exp_year DROP NOT NULL,
    ALTER COLUMN balance SET DEFAULT 0;
UPDATE user_cards u SET account_id = a.id
FROM virtual_accounts a
WHERE a.wallet_id = u.wallet_id AND a.currency_code = u.currency_code;
-- Cards from before tokenised cards carry no gateway token, so they can never be charged
UPDATE user_cards
SET provider        = 'LEGACY',
    signature       = 'legacy-' || id,
    token_encrypted = '',
    name            = 'Card ' || last4,
    type            = 'DEBIT',
    status          = 'REMOVED';
ALTER TABLE user_cards
    ALTER COLUMN provider SET NOT NULL,
    ALTER COLUMN signature SET NOT NULL,
    ALTER COLUMN token_encrypted SET NOT NULL,
    ALTER COLUMN name SET NOT NULL,
    ALTER COLUMN type SET NOT NULL,
    ADD CONSTRAINT user_cards_status_check CHECK (status IN ('ACTIVE', 'FROZEN', 'REMOVED')),
    ADD CONSTRAINT uk_user_cards_user_provider_signature UNIQUE (user_id, provider, signature);

-- Saved (tokenised) cards now live in user_cards
INSERT INTO user_cards (id, user_id, last4, balance, currency_code, name, provider, token_encrypted, signature,
                        brand, type, exp_month, exp_year, billing_country, is_default, nfc_enabled, qr_enabled,
                        status, issued_at, updated_at, last_used_at)
SELECT s.id,
       s.user_id,
       s.last4,
       0,
       coalesce(c.default_currency, 'GHS'),
       left(trim(coalesce(s.brand, 'Card')) || ' ' || s.last4, 255),
       s.gateway,
       s.token_encrypted,
       s.signature,
       s.brand,
       CASE
           WHEN lower(coalesce(s.card_type, '')) LIKE '%credit%' THEN 'CREDIT'
           WHEN lower(coalesce(s.card_type, '')) LIKE '%prepaid%' THEN 'PREPAID'
           ELSE 'DEBIT' END,
       s.exp_month,
       s.exp_year,
       s.country_code,
       s.is_default,
       false,
       false,
       s.status,
       s.created_at,
       s.updated_at,
       s.last_used_at
FROM saved_cards s
         JOIN users u ON u.id = s.user_id
         LEFT JOIN gateway_countries c ON c.country_code = u.country_code;

-- ============================================================ money movements

ALTER TABLE transactions DROP CONSTRAINT transactions_status_check;
ALTER TABLE transactions DROP CONSTRAINT transactions_gateway_id_fkey;
ALTER TABLE transactions RENAME COLUMN transaction_id TO id;
ALTER TABLE transactions
    ADD COLUMN exchange_rate   numeric(24, 10),
    ADD COLUMN rate_id         uuid,
    ADD COLUMN fee_amount      numeric(19, 4) NOT NULL DEFAULT 0,
    ADD COLUMN version         bigint         NOT NULL DEFAULT 0,
    ADD COLUMN idempotency_key varchar(120),
    ADD COLUMN gateway         varchar(255),
    ADD COLUMN transfer_code   varchar(255);
UPDATE transactions SET idempotency_key = 'legacy:' || id;
UPDATE transactions SET status = 'PENDING' WHERE status IN ('STK_PUSH_TRIGGERED', 'PENDING_USER_PIN');
UPDATE transactions t SET gateway = g.code
FROM gateways g
WHERE g.id = t.gateway_id AND g.code IN ('PAYSTACK', 'FLUTTERWAVE', 'ONAFRIQ');
ALTER TABLE transactions
    ALTER COLUMN idempotency_key SET NOT NULL,
    ADD CONSTRAINT uk_transactions_idempotency_key UNIQUE (idempotency_key);

ALTER TABLE ledger_entries RENAME COLUMN ledger_id TO id;
ALTER TABLE ledger_entries RENAME COLUMN account_id TO account_reference;
ALTER TABLE ledger_entries
    ALTER COLUMN account_reference DROP NOT NULL,
    ALTER COLUMN account_reference TYPE varchar(255) USING account_reference::text;
UPDATE ledger_entries l SET account_reference = a.zentag
FROM virtual_accounts a
WHERE l.account_reference = a.id::text;

ALTER TABLE bill_payments DROP CONSTRAINT bill_payments_status_check;
ALTER TABLE bill_payments RENAME COLUMN payment_id TO id;
ALTER TABLE bill_payments
    ADD COLUMN updated_at      timestamp(6) NOT NULL DEFAULT now(),
    ADD COLUMN idempotency_key varchar(255),
    ADD COLUMN token           varchar(255);
UPDATE bill_payments SET updated_at = created_at, idempotency_key = 'legacy:' || id;
ALTER TABLE bill_payments
    ALTER COLUMN idempotency_key SET NOT NULL,
    ADD CONSTRAINT uk_bill_payments_idempotency_key UNIQUE (idempotency_key);

ALTER TABLE remittances DROP CONSTRAINT remittances_status_check;
ALTER TABLE remittances RENAME COLUMN remittance_id TO id;
ALTER TABLE remittances ADD COLUMN idempotency_key varchar(100);
UPDATE remittances SET idempotency_key = 'legacy:' || id;
ALTER TABLE remittances
    ALTER COLUMN idempotency_key SET NOT NULL,
    ADD CONSTRAINT uk_remittances_sender_idempotency UNIQUE (sender_id, idempotency_key);

ALTER TABLE conversions RENAME COLUMN conversion_id TO id;
ALTER TABLE conversions RENAME COLUMN amount TO from_amount;
ALTER TABLE conversions RENAME COLUMN converted_amount TO to_amount;
ALTER TABLE conversions
    ALTER COLUMN from_amount DROP DEFAULT,
    ALTER COLUMN to_amount DROP DEFAULT;

ALTER TABLE exchange_rates RENAME COLUMN rate_id TO id;
ALTER TABLE exchange_rates ALTER COLUMN source SET DEFAULT 'MANUAL';

-- The rate shown to the sender before a cross-border payment, kept as the record of what was agreed
CREATE TABLE fx_quotes (
    id                        uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id                   uuid            NOT NULL REFERENCES users (id),
    source_currency_code      varchar(3)      NOT NULL,
    destination_currency_code varchar(3)      NOT NULL,
    destination_country_code  varchar(3)      NOT NULL,
    rate                      numeric(24, 10) NOT NULL,
    rate_id                   uuid,
    rate_effective_at         timestamp(6),
    source_amount             numeric(19, 4)  NOT NULL,
    destination_amount        numeric(19, 4)  NOT NULL,
    fee                       numeric(19, 4)  NOT NULL,
    total_debit               numeric(19, 4)  NOT NULL,
    expires_at                timestamp(6)    NOT NULL,
    used_at                   timestamp(6),
    created_at                timestamp(6)    NOT NULL DEFAULT now()
);
CREATE INDEX idx_fx_quotes_user ON fx_quotes (user_id, created_at);

-- ============================================================ savings, investments, loans, budgets

ALTER TABLE savings_goals RENAME TO goals;
ALTER TABLE goals RENAME COLUMN goal_id TO id;
ALTER TABLE goals RENAME COLUMN goal_name TO name;
ALTER TABLE goals ADD COLUMN version bigint NOT NULL DEFAULT 0;

ALTER TABLE investments DROP CONSTRAINT investments_investment_type_check;
ALTER TABLE investments RENAME COLUMN investment_id TO id;
ALTER TABLE investments RENAME COLUMN investment_type TO type;
ALTER TABLE investments ALTER COLUMN type DROP DEFAULT;
UPDATE investments SET type = 'OTHERS' WHERE type = 'OTHER';
ALTER TABLE investments
    ADD COLUMN sell_price         numeric(19, 4),
    ADD COLUMN sell_currency_code varchar(8);

ALTER TABLE investment_price_snapshots RENAME COLUMN snapshot_id TO id;
ALTER TABLE investment_price_snapshots ADD COLUMN action varchar(10) NOT NULL DEFAULT 'BUY';

ALTER TABLE loans DROP CONSTRAINT loans_status_check;
ALTER TABLE loans RENAME COLUMN loan_id TO id;
ALTER TABLE loans ADD COLUMN version bigint NOT NULL DEFAULT 0;
UPDATE loans SET status = 'DEFAULT' WHERE status = 'DEFAULTED';

ALTER TABLE user_budgets DROP CONSTRAINT user_budgets_pkey;
ALTER TABLE user_budgets RENAME COLUMN monthly_limit TO limit_amount;
ALTER TABLE user_budgets
    ADD COLUMN id      uuid        NOT NULL DEFAULT gen_random_uuid(),
    ADD COLUMN period  varchar(20) NOT NULL DEFAULT 'MONTHLY',
    ADD COLUMN version bigint      NOT NULL DEFAULT 0;
ALTER TABLE user_budgets
    ADD CONSTRAINT user_budgets_pkey PRIMARY KEY (id),
    ADD CONSTRAINT uk_user_budgets_user_currency_period UNIQUE (user_id, currency_code, period);

-- ============================================================ rewards and challenges

ALTER TABLE challenges DROP CONSTRAINT rewards_ids_fkey;
ALTER TABLE rewards DROP CONSTRAINT rewards_pkey;
ALTER TABLE rewards ADD COLUMN id uuid NOT NULL DEFAULT gen_random_uuid();
ALTER TABLE rewards ALTER COLUMN reward_id DROP IDENTITY IF EXISTS;
ALTER TABLE rewards ALTER COLUMN reward_id DROP NOT NULL;
ALTER TABLE rewards ADD CONSTRAINT rewards_pkey PRIMARY KEY (id);

ALTER TABLE challenges RENAME COLUMN is_active TO active;
ALTER TABLE challenges ADD COLUMN reward varchar(255);
UPDATE challenges c
SET reward = coalesce(
        (SELECT t.reward_type FROM challenges_targets t WHERE t.challenge_id = c.id ORDER BY t.tier_level LIMIT 1),
        (SELECT r.reward_type FROM rewards r WHERE r.reward_id = c.reward_id),
        'POINTS');
ALTER TABLE challenges ALTER COLUMN reward SET NOT NULL;

ALTER TABLE user_challenges
    ADD COLUMN created_at timestamp(6) NOT NULL DEFAULT now(),
    ADD COLUMN updated_at timestamp(6) NOT NULL DEFAULT now();

ALTER TABLE user_gamification_settings DROP CONSTRAINT pk_user_gamification_settings;
ALTER TABLE user_gamification_settings ADD COLUMN id uuid NOT NULL DEFAULT gen_random_uuid();
ALTER TABLE user_gamification_settings
    ADD CONSTRAINT user_gamification_settings_pkey PRIMARY KEY (id),
    ADD CONSTRAINT uk_user_gamification_settings_user UNIQUE (user_id);
