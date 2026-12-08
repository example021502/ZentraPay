--
-- PostgreSQL database dump
--

\restrict 0Gw6FIAM4m8Ex6SrNwc82f2zOKhAQ7Fk4bFMTR1j2gxxs1v4M8fG9myZIu4Iojs

-- Dumped from database version 18.4
-- Dumped by pg_dump version 18.4

-- Started on 2026-12-03 02:32:00

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- TOC entry 1082 (class 1247 OID 127270)
-- Name: payment_methods; Type: TYPE; Schema: public; Owner: postgres
--

CREATE TYPE public.payment_methods AS ENUM (
    'BANK_TRANSFER',
    'CARD_TRANSFER',
    'MOMO_TRANSFER'
);


ALTER TYPE public.payment_methods OWNER TO postgres;

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- TOC entry 284 (class 1259 OID 164020)
-- Name: accounts_limits; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.accounts_limits (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    currency_code character varying(3) NOT NULL,
    kyc_tier smallint NOT NULL,
    limit_amount numeric(19,4) NOT NULL,
    created_at timestamp(6) without time zone DEFAULT now() NOT NULL,
    updated_at timestamp(6) without time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.accounts_limits OWNER TO postgres;

--
-- TOC entry 272 (class 1259 OID 126582)
-- Name: alerts; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.alerts (
    id uuid DEFAULT gen_random_uuid() CONSTRAINT fraud_alerts_alert_id_not_null NOT NULL,
    user_id uuid CONSTRAINT fraud_alerts_user_id_not_null NOT NULL,
    name character varying(40) CONSTRAINT fraud_alerts_alert_type_not_null NOT NULL,
    message text CONSTRAINT fraud_alerts_message_not_null NOT NULL,
    severity character varying(20) DEFAULT 'LOW'::character varying CONSTRAINT fraud_alerts_severity_not_null NOT NULL,
    is_resolved boolean DEFAULT false CONSTRAINT fraud_alerts_is_resolved_not_null NOT NULL,
    related_transaction_id uuid,
    created_at timestamp with time zone DEFAULT now() CONSTRAINT fraud_alerts_created_at_not_null NOT NULL,
    CONSTRAINT alerts_severity_check CHECK (((severity)::text = ANY ((ARRAY['LOW'::character varying, 'MEDIUM'::character varying, 'HIGH'::character varying])::text[])))
);


ALTER TABLE public.alerts OWNER TO postgres;

--
-- TOC entry 245 (class 1259 OID 125946)
-- Name: banks; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.banks (
    id uuid DEFAULT gen_random_uuid() CONSTRAINT banks_bank_id_not_null NOT NULL,
    code character varying(255) NOT NULL,
    name character varying(255) CONSTRAINT banks_bank_name_not_null NOT NULL,
    gateway character varying(255) NOT NULL,
    iban character varying(255),
    currency_code character varying(3) NOT NULL,
    pay_with_bank boolean,
    swift_bic character varying(255),
    country_code character varying(3),
    country character varying(255),
    routing_number character varying(255),
    type character varying(255),
    active character varying(30) DEFAULT 'ACTIVE'::character varying NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    max_daily_value numeric(19,4),
    max_monthly_value numeric(19,4),
    min_txn_limit numeric(19,4),
    max_txn_limit numeric(19,4),
    max_weekly_value numeric(19,4)
);


ALTER TABLE public.banks OWNER TO postgres;

--
-- TOC entry 241 (class 1259 OID 125772)
-- Name: bill_payments; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.bill_payments (
    id uuid DEFAULT gen_random_uuid() CONSTRAINT bill_payments_payment_id_not_null NOT NULL,
    user_id uuid NOT NULL,
    provider_id uuid NOT NULL,
    transaction_id uuid NOT NULL,
    customer_reference character varying(60) NOT NULL,
    amount numeric(19,4) NOT NULL,
    currency_code character varying(3) NOT NULL,
    status character varying(20) DEFAULT 'PENDING'::character varying NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp(6) without time zone DEFAULT now() NOT NULL,
    idempotency_key character varying(255) NOT NULL,
    token character varying(255)
);


ALTER TABLE public.bill_payments OWNER TO postgres;

--
-- TOC entry 239 (class 1259 OID 125723)
-- Name: bill_providers; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.bill_providers (
    id uuid DEFAULT gen_random_uuid() CONSTRAINT bill_providers_provider_id_not_null NOT NULL,
    code character varying(255) CONSTRAINT bill_providers_biller_code_not_null NOT NULL,
    name character varying(255) CONSTRAINT bill_providers_biller_name_not_null NOT NULL,
    category_code character varying(255) NOT NULL,
    country_code character varying(3) NOT NULL,
    logo_url text,
    customer_params_schema character varying(255),
    fetch_requirement jsonb,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    channel_code character varying(255) NOT NULL,
    is_crossborder_allowed boolean DEFAULT false NOT NULL,
    active boolean DEFAULT true NOT NULL,
    gateway character varying(255) NOT NULL
);


ALTER TABLE public.bill_providers OWNER TO postgres;

--
-- TOC entry 289 (class 1259 OID 164106)
-- Name: business_branches; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.business_branches (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    business_id uuid,
    name character varying(120) NOT NULL,
    address character varying(255),
    city character varying(255),
    state character varying(255),
    created_at timestamp(6) without time zone DEFAULT now() NOT NULL,
    updated_at timestamp(6) without time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.business_branches OWNER TO postgres;

--
-- TOC entry 236 (class 1259 OID 125651)
-- Name: cards; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.cards (
    id uuid DEFAULT gen_random_uuid() CONSTRAINT cards_card_id_not_null NOT NULL,
    name character varying(255) NOT NULL,
    brand character varying(255) NOT NULL,
    card_type character varying(20) DEFAULT 'VIRTUAL'::character varying NOT NULL,
    description character varying(255),
    active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.cards OWNER TO postgres;

--
-- TOC entry 258 (class 1259 OID 126290)
-- Name: challenges; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.challenges (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    title character varying(150) NOT NULL,
    description text,
    category character varying(50) NOT NULL,
    challenge_type character varying(50) NOT NULL,
    duration_days integer NOT NULL,
    active boolean DEFAULT true NOT NULL,
    start_date timestamp without time zone,
    end_date timestamp without time zone,
    created_at timestamp without time zone DEFAULT now() NOT NULL,
    updated_at timestamp without time zone DEFAULT now() NOT NULL,
    reward_id integer,
    reward character varying(255) NOT NULL
);


ALTER TABLE public.challenges OWNER TO postgres;

--
-- TOC entry 261 (class 1259 OID 126345)
-- Name: challenges_progress; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.challenges_progress (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_challenge_id uuid NOT NULL,
    amount_contributed numeric(19,4) NOT NULL,
    new_total_amount numeric(19,4) NOT NULL,
    transaction_reference uuid,
    notes character varying(255),
    created_at timestamp without time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.challenges_progress OWNER TO postgres;

--
-- TOC entry 259 (class 1259 OID 126309)
-- Name: challenges_targets; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.challenges_targets (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    challenge_id uuid NOT NULL,
    target_amount numeric(19,4) NOT NULL,
    reward_type character varying(50) NOT NULL,
    reward_value character varying(100) NOT NULL,
    tier_level integer DEFAULT 1 NOT NULL,
    created_at timestamp without time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.challenges_targets OWNER TO postgres;

--
-- TOC entry 267 (class 1259 OID 126443)
-- Name: content_completions; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.content_completions (
    completion_id uuid DEFAULT gen_random_uuid() NOT NULL,
    content_id uuid NOT NULL,
    user_id uuid NOT NULL,
    completed_at timestamp with time zone DEFAULT now() NOT NULL,
    points_earned integer DEFAULT 0 NOT NULL
);


ALTER TABLE public.content_completions OWNER TO postgres;

--
-- TOC entry 244 (class 1259 OID 125930)
-- Name: conversions; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.conversions (
    id uuid DEFAULT gen_random_uuid() CONSTRAINT conversions_conversion_id_not_null NOT NULL,
    user_id uuid NOT NULL,
    from_currency_code character varying(3) NOT NULL,
    to_currency_code character varying(3) NOT NULL,
    from_amount numeric(19,4) CONSTRAINT conversions_amount_not_null NOT NULL,
    to_amount numeric(19,4) CONSTRAINT conversions_converted_amount_not_null NOT NULL,
    rate numeric(24,10) NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.conversions OWNER TO postgres;

--
-- TOC entry 282 (class 1259 OID 163960)
-- Name: countries; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.countries (
    code character varying(3) NOT NULL,
    name character varying(80) NOT NULL,
    dial_code character varying(6),
    gateway character varying(20),
    active boolean DEFAULT true NOT NULL,
    created_at timestamp(6) without time zone DEFAULT now() NOT NULL,
    updated_at timestamp(6) without time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.countries OWNER TO postgres;

--
-- TOC entry 276 (class 1259 OID 126711)
-- Name: credential_reset_requests; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.credential_reset_requests (
    id uuid DEFAULT gen_random_uuid() CONSTRAINT credential_reset_requests_request_id_not_null NOT NULL,
    user_id uuid NOT NULL,
    purpose character varying(10) NOT NULL,
    code_hash character varying(128) NOT NULL,
    attempts integer DEFAULT 0 NOT NULL,
    expires_at timestamp with time zone NOT NULL,
    verified_at timestamp with time zone,
    reset_token_hash character varying(128),
    reset_token_expires_at timestamp with time zone,
    used_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT credential_reset_requests_purpose_check CHECK (((purpose)::text = ANY (ARRAY[('PASSWORD'::character varying)::text, ('PIN'::character varying)::text])))
);


ALTER TABLE public.credential_reset_requests OWNER TO postgres;

--
-- TOC entry 235 (class 1259 OID 125628)
-- Name: crypto_accounts; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.crypto_accounts (
    id uuid DEFAULT gen_random_uuid() CONSTRAINT crypto_accounts_account_id_not_null NOT NULL,
    wallet_id uuid,
    currency_code character varying(20) NOT NULL,
    network character varying(30),
    address character varying(120) CONSTRAINT crypto_accounts_wallet_address_not_null NOT NULL,
    balance numeric(28,10) DEFAULT 0 NOT NULL,
    is_default boolean DEFAULT false NOT NULL,
    status character varying(255) DEFAULT 'ACTIVE'::character varying NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    user_id uuid NOT NULL
);


ALTER TABLE public.crypto_accounts OWNER TO postgres;

--
-- TOC entry 234 (class 1259 OID 125612)
-- Name: crypto_wallets; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.crypto_wallets (
    wallet_id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    status character varying(255) DEFAULT 'ACTIVE'::character varying NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT crypto_wallets_status_check CHECK (((status)::text = ANY (ARRAY[('ACTIVE'::character varying)::text, ('FROZEN'::character varying)::text, ('CLOSED'::character varying)::text])))
);


ALTER TABLE public.crypto_wallets OWNER TO postgres;

--
-- TOC entry 283 (class 1259 OID 163973)
-- Name: currencies; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.currencies (
    code character varying(3) NOT NULL,
    name character varying(80) NOT NULL,
    country_code character varying(80) NOT NULL,
    active boolean DEFAULT true NOT NULL,
    created_at timestamp(6) without time zone DEFAULT now() NOT NULL,
    updated_at timestamp(6) without time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.currencies OWNER TO postgres;

--
-- TOC entry 262 (class 1259 OID 126357)
-- Name: declined_challenges; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.declined_challenges (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    challenge_id uuid NOT NULL,
    declined_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.declined_challenges OWNER TO postgres;

--
-- TOC entry 226 (class 1259 OID 125426)
-- Name: documents; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.documents (
    id uuid DEFAULT gen_random_uuid() CONSTRAINT legal_documents_document_id_not_null NOT NULL,
    doc_key character varying(255) CONSTRAINT legal_documents_document_type_not_null NOT NULL,
    document_version character varying(255),
    title character varying(255) CONSTRAINT legal_documents_title_not_null NOT NULL,
    file_url character varying(255) CONSTRAINT legal_documents_file_url_not_null NOT NULL,
    content_hash character varying(255) CONSTRAINT legal_documents_content_hash_not_null NOT NULL,
    is_active boolean DEFAULT true CONSTRAINT legal_documents_is_active_not_null NOT NULL,
    effective_date timestamp with time zone DEFAULT now() CONSTRAINT legal_documents_effective_date_not_null NOT NULL,
    created_at timestamp with time zone DEFAULT now() CONSTRAINT legal_documents_created_at_not_null NOT NULL,
    service_code character varying(32) DEFAULT 'PLATFORM'::character varying NOT NULL,
    version integer NOT NULL,
    updated_at timestamp(6) without time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.documents OWNER TO postgres;

--
-- TOC entry 224 (class 1259 OID 125403)
-- Name: exchange_rates; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.exchange_rates (
    id uuid DEFAULT gen_random_uuid() CONSTRAINT exchange_rates_rate_id_not_null NOT NULL,
    base_currency_code character varying(3) NOT NULL,
    quote_currency_code character varying(3) NOT NULL,
    rate numeric(24,10) NOT NULL,
    source character varying(30) DEFAULT 'MANUAL'::character varying NOT NULL,
    effective_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT exchange_rates_rate_check CHECK ((rate > (0)::numeric))
);


ALTER TABLE public.exchange_rates OWNER TO postgres;

--
-- TOC entry 266 (class 1259 OID 126425)
-- Name: financial_literacy_content; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.financial_literacy_content (
    content_id uuid DEFAULT gen_random_uuid() NOT NULL,
    title character varying(150) NOT NULL,
    category character varying(40),
    content_url text,
    duration_minutes integer,
    points_reward integer DEFAULT 0 NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.financial_literacy_content OWNER TO postgres;

--
-- TOC entry 221 (class 1259 OID 125321)
-- Name: flyway_schema_history; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.flyway_schema_history (
    installed_rank integer NOT NULL,
    version character varying(50),
    description character varying(200) NOT NULL,
    type character varying(20) NOT NULL,
    script character varying(1000) NOT NULL,
    checksum integer,
    installed_by character varying(100) NOT NULL,
    installed_on timestamp without time zone DEFAULT now() NOT NULL,
    execution_time integer NOT NULL,
    success boolean NOT NULL
);


ALTER TABLE public.flyway_schema_history OWNER TO postgres;

--
-- TOC entry 277 (class 1259 OID 127865)
-- Name: funding_sources; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.funding_sources (
    source_id uuid DEFAULT gen_random_uuid() NOT NULL,
    name character varying(255) NOT NULL,
    payment_method character varying(255) NOT NULL,
    active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT funding_sources_method_check CHECK (((payment_method)::text = ANY (ARRAY[('BANK_TRANSFER'::character varying)::text, ('MOBILE_MONEY_TRANSFER'::character varying)::text, ('CARD_TRANSFER'::character varying)::text])))
);


ALTER TABLE public.funding_sources OWNER TO postgres;

--
-- TOC entry 290 (class 1259 OID 164260)
-- Name: fx_quotes; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.fx_quotes (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    source_currency_code character varying(3) NOT NULL,
    destination_currency_code character varying(3) NOT NULL,
    destination_country_code character varying(3) NOT NULL,
    rate numeric(24,10) NOT NULL,
    rate_id uuid,
    rate_effective_at timestamp(6) without time zone,
    source_amount numeric(19,4) NOT NULL,
    destination_amount numeric(19,4) NOT NULL,
    fee numeric(19,4) NOT NULL,
    total_debit numeric(19,4) NOT NULL,
    expires_at timestamp(6) without time zone NOT NULL,
    used_at timestamp(6) without time zone,
    created_at timestamp(6) without time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.fx_quotes OWNER TO postgres;

--
-- TOC entry 223 (class 1259 OID 125353)
-- Name: gateway_countries; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.gateway_countries (
    country_code character varying(3) NOT NULL,
    country_name character varying(80) NOT NULL,
    iso3_code character varying(3),
    dial_code character varying(6),
    region character varying(40),
    default_currency character varying(8) DEFAULT ''::character varying CONSTRAINT gateway_countries_currency_code_not_null NOT NULL,
    gateways character varying(255) DEFAULT ''::text NOT NULL,
    is_default boolean DEFAULT false NOT NULL,
    active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.gateway_countries OWNER TO postgres;

--
-- TOC entry 250 (class 1259 OID 126037)
-- Name: gateway_customers; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.gateway_customers (
    legacy_id integer,
    user_id uuid NOT NULL,
    gateway_id uuid,
    email character varying(100),
    gateway_customer_code character varying(128) CONSTRAINT gateway_customers_gateway_customer_id_not_null NOT NULL,
    created_at timestamp with time zone,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    active boolean DEFAULT true NOT NULL,
    gateway character varying(255) NOT NULL,
    name character varying(255) DEFAULT ''::character varying NOT NULL,
    phone_number character varying(255) DEFAULT ''::character varying NOT NULL,
    metadata jsonb
);


ALTER TABLE public.gateway_customers OWNER TO postgres;

--
-- TOC entry 222 (class 1259 OID 125338)
-- Name: gateway_providers; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.gateway_providers (
    provider_id uuid DEFAULT gen_random_uuid() NOT NULL,
    provider_name character varying(255) NOT NULL,
    description character varying(255) NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone
);


ALTER TABLE public.gateway_providers OWNER TO postgres;

--
-- TOC entry 251 (class 1259 OID 126053)
-- Name: gateway_recipients; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.gateway_recipients (
    legacy_id bigint,
    user_id uuid NOT NULL,
    gateway_id uuid,
    checkout_type character varying(32),
    institution_code character varying(32) CONSTRAINT gateway_recipients_channel_code_not_null NOT NULL,
    account_identifier character varying(64) NOT NULL,
    account_name character varying(150) NOT NULL,
    created_at timestamp with time zone,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    gateway_recipient_code character varying(128) NOT NULL,
    customer_id integer,
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    currency character varying(3) NOT NULL,
    payout_type character varying(32) NOT NULL,
    rail_type character varying(32) NOT NULL,
    gateway character varying(255) NOT NULL,
    institution_name character varying(255)
);


ALTER TABLE public.gateway_recipients OWNER TO postgres;

--
-- TOC entry 281 (class 1259 OID 163943)
-- Name: gateways; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.gateways (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code character varying(255) NOT NULL,
    name character varying(255) NOT NULL,
    description character varying(255),
    active boolean DEFAULT true NOT NULL,
    created_at timestamp(6) without time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.gateways OWNER TO postgres;

--
-- TOC entry 278 (class 1259 OID 127905)
-- Name: goals; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.goals (
    id uuid CONSTRAINT savings_goals_goal_id_not_null NOT NULL,
    created_at timestamp(6) without time zone CONSTRAINT savings_goals_created_at_not_null NOT NULL,
    currency_code character varying(3) CONSTRAINT savings_goals_currency_code_not_null NOT NULL,
    description character varying(255),
    name character varying(120) CONSTRAINT savings_goals_goal_name_not_null NOT NULL,
    saved_amount numeric(19,4) CONSTRAINT savings_goals_saved_amount_not_null NOT NULL,
    status character varying(20) CONSTRAINT savings_goals_status_not_null NOT NULL,
    target_amount numeric(19,4),
    target_date date,
    updated_at timestamp(6) without time zone CONSTRAINT savings_goals_updated_at_not_null NOT NULL,
    user_id uuid CONSTRAINT savings_goals_user_id_not_null NOT NULL,
    auto_amount numeric(19,4),
    auto_enabled boolean CONSTRAINT savings_goals_auto_enabled_not_null NOT NULL,
    auto_frequency character varying(10),
    auto_next_run timestamp(6) without time zone,
    frozen_until timestamp(6) without time zone,
    version bigint DEFAULT 0 NOT NULL,
    CONSTRAINT savings_goals_auto_check CHECK (((auto_enabled = false) OR ((auto_amount IS NOT NULL) AND (auto_amount > (0)::numeric) AND ((auto_frequency)::text = ANY ((ARRAY['DAILY'::character varying, 'WEEKLY'::character varying, 'MONTHLY'::character varying])::text[])) AND (auto_next_run IS NOT NULL))))
);


ALTER TABLE public.goals OWNER TO postgres;

--
-- TOC entry 270 (class 1259 OID 126495)
-- Name: investment_price_snapshots; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.investment_price_snapshots (
    id uuid DEFAULT gen_random_uuid() CONSTRAINT investment_price_snapshots_snapshot_id_not_null NOT NULL,
    investment_id uuid NOT NULL,
    price numeric(19,4) NOT NULL,
    recorded_at timestamp with time zone DEFAULT now() NOT NULL,
    action character varying(10) DEFAULT 'BUY'::character varying NOT NULL
);


ALTER TABLE public.investment_price_snapshots OWNER TO postgres;

--
-- TOC entry 269 (class 1259 OID 126472)
-- Name: investments; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.investments (
    id uuid DEFAULT gen_random_uuid() CONSTRAINT investments_investment_id_not_null NOT NULL,
    user_id uuid NOT NULL,
    name character varying(120) NOT NULL,
    type character varying(20) CONSTRAINT investments_investment_type_not_null NOT NULL,
    symbol character varying(20),
    quantity numeric(19,4) NOT NULL,
    buy_price numeric(19,4) NOT NULL,
    currency_code character varying(8) NOT NULL,
    status character varying(20) DEFAULT 'ACTIVE'::character varying NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    sell_price numeric(19,4),
    sell_currency_code character varying(8),
    CONSTRAINT investments_quantity_check CHECK ((quantity > (0)::numeric)),
    CONSTRAINT investments_status_check CHECK (((status)::text = ANY (ARRAY[('ACTIVE'::character varying)::text, ('CLOSED'::character varying)::text])))
);


ALTER TABLE public.investments OWNER TO postgres;

--
-- TOC entry 275 (class 1259 OID 126646)
-- Name: ledger_entries; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.ledger_entries (
    id uuid DEFAULT gen_random_uuid() CONSTRAINT ledger_entries_ledger_id_not_null NOT NULL,
    transaction_id uuid NOT NULL,
    entry_id character varying(64) NOT NULL,
    account_reference character varying(255),
    type character varying(10) NOT NULL,
    amount numeric(19,4) NOT NULL,
    running_balance numeric(19,4) NOT NULL,
    currency_code character varying(3) DEFAULT 'GHS'::character varying NOT NULL,
    narration character varying(255) NOT NULL,
    created_at timestamp with time zone DEFAULT now()
);


ALTER TABLE public.ledger_entries OWNER TO postgres;

--
-- TOC entry 254 (class 1259 OID 126119)
-- Name: loan_repayments; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.loan_repayments (
    repayment_id uuid DEFAULT gen_random_uuid() NOT NULL,
    loan_id uuid NOT NULL,
    transaction_id uuid NOT NULL,
    amount numeric(19,4) NOT NULL,
    paid_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT loan_repayments_amount_check CHECK ((amount > (0)::numeric))
);


ALTER TABLE public.loan_repayments OWNER TO postgres;

--
-- TOC entry 253 (class 1259 OID 126094)
-- Name: loans; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.loans (
    id uuid DEFAULT gen_random_uuid() CONSTRAINT loans_loan_id_not_null NOT NULL,
    user_id uuid NOT NULL,
    currency_code character varying(8) NOT NULL,
    principal_amount numeric(19,4) NOT NULL,
    interest_rate numeric(6,4) NOT NULL,
    term_months smallint NOT NULL,
    outstanding_balance numeric(19,4) NOT NULL,
    status character varying(20) DEFAULT 'PENDING'::character varying NOT NULL,
    disbursement_transaction_id uuid,
    applied_at timestamp with time zone DEFAULT now() NOT NULL,
    approved_at timestamp with time zone,
    due_date date,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    purpose character varying(30),
    employment_status character varying(30),
    employer_name character varying(120),
    job_title character varying(80),
    monthly_income numeric(19,4),
    monthly_obligations numeric(19,4),
    next_of_kin_name character varying(120),
    next_of_kin_relationship character varying(40),
    next_of_kin_phone character varying(20),
    credit_check_consent boolean DEFAULT false NOT NULL,
    terms_accepted boolean DEFAULT false NOT NULL,
    risk_grade character varying(2),
    decision_note character varying(255),
    closed_at timestamp(6) without time zone,
    repaid_amount numeric(19,4) NOT NULL,
    version bigint DEFAULT 0 NOT NULL,
    CONSTRAINT loans_principal_amount_check CHECK ((principal_amount > (0)::numeric)),
    CONSTRAINT loans_term_months_check CHECK ((term_months > 0))
);


ALTER TABLE public.loans OWNER TO postgres;

--
-- TOC entry 231 (class 1259 OID 125526)
-- Name: login_history; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.login_history (
    id uuid DEFAULT gen_random_uuid() CONSTRAINT login_history_login_id_not_null NOT NULL,
    user_id uuid NOT NULL,
    ip_address character varying(45),
    device_info character varying(200),
    location character varying(120),
    success boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.login_history OWNER TO postgres;

--
-- TOC entry 229 (class 1259 OID 125501)
-- Name: merchant_profiles; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.merchant_profiles (
    id uuid CONSTRAINT merchant_profiles_user_id_not_null NOT NULL,
    name character varying(120) CONSTRAINT merchant_profiles_business_name_not_null NOT NULL,
    reg_number character varying(60),
    tax_number character varying(60),
    category_code character varying(30),
    business_country_code character varying(2) NOT NULL,
    business_address character varying(200),
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.merchant_profiles OWNER TO postgres;

--
-- TOC entry 249 (class 1259 OID 126021)
-- Name: momo_gateway_mappings; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.momo_gateway_mappings (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    provider_id uuid NOT NULL,
    gateway character varying(255) NOT NULL,
    gateway_code character varying(255) NOT NULL,
    country_code character varying(3) NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.momo_gateway_mappings OWNER TO postgres;

--
-- TOC entry 248 (class 1259 OID 126004)
-- Name: momo_providers; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.momo_providers (
    id uuid DEFAULT gen_random_uuid() CONSTRAINT momo_providers_provider_id_not_null NOT NULL,
    name character varying(255) NOT NULL,
    code character varying(60) CONSTRAINT momo_providers_global_code_not_null NOT NULL,
    country_code character varying(3) NOT NULL,
    active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    gateway_id uuid NOT NULL
);


ALTER TABLE public.momo_providers OWNER TO postgres;

--
-- TOC entry 274 (class 1259 OID 126626)
-- Name: notifications; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.notifications (
    id uuid DEFAULT gen_random_uuid() CONSTRAINT notifications_notification_id_not_null NOT NULL,
    user_id uuid NOT NULL,
    title character varying(120) NOT NULL,
    message character varying(1000) NOT NULL,
    type character varying(30) NOT NULL,
    reference_id character varying(100),
    is_read boolean DEFAULT false NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.notifications OWNER TO postgres;

--
-- TOC entry 247 (class 1259 OID 125990)
-- Name: payment_channels; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.payment_channels (
    channel_code character varying(30) NOT NULL,
    channel_name character varying(120) NOT NULL,
    channel_type character varying(20) NOT NULL,
    country_code character varying(2) NOT NULL,
    gateway character varying(30) NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    created_at timestamp(6) without time zone DEFAULT now() NOT NULL,
    updated_at timestamp(6) without time zone DEFAULT now() NOT NULL,
    CONSTRAINT payment_channels_channel_type_check CHECK (((channel_type)::text = ANY (ARRAY[('BANK'::character varying)::text, ('MOBILE_MONEY'::character varying)::text])))
);


ALTER TABLE public.payment_channels OWNER TO postgres;

--
-- TOC entry 268 (class 1259 OID 126459)
-- Name: points_ledger; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.points_ledger (
    ledger_id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    points integer NOT NULL,
    reason character varying(60) NOT NULL,
    reference_type character varying(30),
    reference_id uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.points_ledger OWNER TO postgres;

--
-- TOC entry 225 (class 1259 OID 125419)
-- Name: provider_categories; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.provider_categories (
    category_code character varying(30) NOT NULL,
    category_name character varying(60) NOT NULL
);


ALTER TABLE public.provider_categories OWNER TO postgres;

--
-- TOC entry 243 (class 1259 OID 125899)
-- Name: remittances; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.remittances (
    id uuid DEFAULT gen_random_uuid() CONSTRAINT remittances_remittance_id_not_null NOT NULL,
    sender_id uuid NOT NULL,
    receiver_id uuid,
    transaction_id uuid NOT NULL,
    amount numeric(19,4) NOT NULL,
    source_currency_code character varying(3) NOT NULL,
    destination_currency_code character varying(3) NOT NULL,
    exchange_rate numeric(24,10) NOT NULL,
    fee numeric(19,4) DEFAULT 0 NOT NULL,
    status character varying(20) DEFAULT 'PENDING'::character varying NOT NULL,
    channel character varying(30) NOT NULL,
    recipient_name character varying(120) NOT NULL,
    recipient_phone_number character varying(20),
    recipient_country_code character varying(2) NOT NULL,
    reference character varying(100) NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    idempotency_key character varying(100) NOT NULL
);


ALTER TABLE public.remittances OWNER TO postgres;

--
-- TOC entry 257 (class 1259 OID 126270)
-- Name: rewards; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.rewards (
    reward_id integer,
    reward_type character varying(255) NOT NULL,
    title character varying(255) NOT NULL,
    description character varying(255) NOT NULL,
    worth numeric(10,2) NOT NULL,
    currency_code character varying(3) NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp without time zone DEFAULT now() NOT NULL,
    updated_at timestamp without time zone DEFAULT now() NOT NULL,
    id uuid DEFAULT gen_random_uuid() NOT NULL
);


ALTER TABLE public.rewards OWNER TO postgres;

--
-- TOC entry 279 (class 1259 OID 128107)
-- Name: saved_cards; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.saved_cards (
    id uuid NOT NULL,
    bank character varying(100),
    brand character varying(30),
    card_type character varying(30),
    country_code character varying(3),
    created_at timestamp(6) without time zone NOT NULL,
    exp_month integer,
    exp_year integer,
    gateway character varying(20) NOT NULL,
    is_default boolean NOT NULL,
    last4 character varying(4) NOT NULL,
    last_used_at timestamp(6) without time zone,
    signature character varying(120) NOT NULL,
    status character varying(20) NOT NULL,
    token_encrypted text NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    user_id uuid NOT NULL
);


ALTER TABLE public.saved_cards OWNER TO postgres;

--
-- TOC entry 255 (class 1259 OID 126135)
-- Name: savings_accounts; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.savings_accounts (
    savings_id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    wallet_id uuid,
    savings_name character varying(80) NOT NULL,
    currency_code character varying(8) NOT NULL,
    balance numeric(19,4) DEFAULT 0 NOT NULL,
    description text,
    target_date date,
    target_amount numeric(19,4),
    status character varying(20) DEFAULT 'ACTIVE'::character varying NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT savings_accounts_balance_check CHECK ((balance >= (0)::numeric)),
    CONSTRAINT savings_accounts_status_check CHECK (((status)::text = ANY (ARRAY[('ACTIVE'::character varying)::text, ('CLOSED'::character varying)::text])))
);


ALTER TABLE public.savings_accounts OWNER TO postgres;

--
-- TOC entry 240 (class 1259 OID 125747)
-- Name: service_providers; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.service_providers (
    id uuid DEFAULT gen_random_uuid() CONSTRAINT service_providers_provider_id_not_null NOT NULL,
    code character varying(40) CONSTRAINT service_providers_provider_code_not_null NOT NULL,
    name character varying(120) CONSTRAINT service_providers_provider_name_not_null NOT NULL,
    category_code character varying(30) NOT NULL,
    aggregator_gateway character varying(30),
    country_code character varying(2) NOT NULL,
    logo_url text,
    metadata jsonb,
    min_amount numeric(19,2),
    max_amount numeric(19,2),
    is_active boolean DEFAULT true NOT NULL,
    is_maintenance_mode boolean DEFAULT false NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.service_providers OWNER TO postgres;

--
-- TOC entry 271 (class 1259 OID 126562)
-- Name: settings; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.settings (
    id uuid DEFAULT gen_random_uuid() CONSTRAINT security_settings_settings_id_not_null NOT NULL,
    user_id uuid CONSTRAINT security_settings_user_id_not_null NOT NULL,
    biometric_enabled boolean DEFAULT false CONSTRAINT security_settings_biometric_enabled_not_null NOT NULL,
    biometric_type character varying(20),
    two_factor_enabled boolean DEFAULT false CONSTRAINT security_settings_two_factor_enabled_not_null NOT NULL,
    two_factor_method character varying(20),
    fraud_protection_enabled boolean DEFAULT true CONSTRAINT security_settings_fraud_protection_enabled_not_null NOT NULL,
    created_at timestamp with time zone DEFAULT now() CONSTRAINT security_settings_created_at_not_null NOT NULL,
    updated_at timestamp with time zone DEFAULT now() CONSTRAINT security_settings_updated_at_not_null NOT NULL,
    dark_mode boolean DEFAULT false CONSTRAINT security_settings_dark_mode_not_null NOT NULL,
    push_notifications_enabled boolean DEFAULT true CONSTRAINT security_settings_push_notifications_enabled_not_null NOT NULL,
    transaction_alerts_enabled boolean DEFAULT true CONSTRAINT security_settings_transaction_alerts_enabled_not_null NOT NULL
);


ALTER TABLE public.settings OWNER TO postgres;

--
-- TOC entry 288 (class 1259 OID 164087)
-- Name: supported_identity_types; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.supported_identity_types (
    id integer NOT NULL,
    country_code character varying(3) NOT NULL,
    currency_code character varying(3) NOT NULL,
    identity_type_key character varying(40) NOT NULL,
    identity_type_name character varying(100) NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    regex_pattern character varying(255) NOT NULL,
    created_at timestamp(6) without time zone DEFAULT now() NOT NULL,
    updated_at timestamp(6) without time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.supported_identity_types OWNER TO postgres;

--
-- TOC entry 287 (class 1259 OID 164086)
-- Name: supported_identity_types_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.supported_identity_types ALTER COLUMN id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.supported_identity_types_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 238 (class 1259 OID 125699)
-- Name: transactions; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.transactions (
    id uuid DEFAULT gen_random_uuid() CONSTRAINT transactions_transaction_id_not_null NOT NULL,
    amount numeric(19,4) NOT NULL,
    status character varying(20) DEFAULT 'PENDING'::character varying NOT NULL,
    metadata jsonb,
    failure_reason character varying(255),
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    entry_id character varying(64),
    transaction_type character varying(30),
    sender_id uuid,
    receiver_id uuid,
    sender_name character varying(150),
    receiver_name character varying(150),
    source_currency_code character varying(3),
    destination_currency_code character varying(3),
    destination_identifier character varying(100),
    purpose character varying(255),
    sender_email character varying(150),
    sender_phone_number character varying(20),
    receiver_email character varying(150),
    receiver_phone_number character varying(20),
    internal_reference_id character varying(64) NOT NULL,
    external_reference_id character varying(255),
    gateway_id uuid,
    destination_amount numeric(19,4),
    exchange_rate numeric(24,10),
    rate_id uuid,
    fee_amount numeric(19,4) DEFAULT 0 NOT NULL,
    version bigint DEFAULT 0 NOT NULL,
    idempotency_key character varying(120) NOT NULL,
    gateway character varying(255),
    transfer_code character varying(255),
    CONSTRAINT transactions_amount_check CHECK ((amount >= (0)::numeric))
);


ALTER TABLE public.transactions OWNER TO postgres;

--
-- TOC entry 252 (class 1259 OID 126072)
-- Name: transfer_recipients; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.transfer_recipients (
    recipient_id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    recipient_name character varying(120) NOT NULL,
    destination_type character varying(20) NOT NULL,
    account_identifier character varying(50) NOT NULL,
    provider_code character varying(30) NOT NULL,
    provider_name character varying(120) NOT NULL,
    country_code character varying(3) NOT NULL,
    currency_code character varying(3) NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.transfer_recipients OWNER TO postgres;

--
-- TOC entry 265 (class 1259 OID 126403)
-- Name: tutorials; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.tutorials (
    id integer NOT NULL,
    title character varying(255) NOT NULL,
    type character varying(255) NOT NULL,
    description character varying(255) NOT NULL,
    video_url character varying(255) NOT NULL,
    thumbnail_url character varying(255) NOT NULL,
    duration_seconds integer NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp without time zone DEFAULT now() NOT NULL,
    updated_at timestamp without time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.tutorials OWNER TO postgres;

--
-- TOC entry 5874 (class 0 OID 0)
-- Dependencies: 265
-- Name: TABLE tutorials; Type: COMMENT; Schema: public; Owner: postgres
--

COMMENT ON TABLE public.tutorials IS 'Learn & Earn catalog behind GET /api/zgrow/tutorials (created in V26 because no earlier migration ever defined it).';


--
-- TOC entry 246 (class 1259 OID 125967)
-- Name: user_bank; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.user_bank (
    id uuid DEFAULT gen_random_uuid() CONSTRAINT user_bank_user_bank_id_not_null NOT NULL,
    user_id uuid NOT NULL,
    balance numeric(38,2) DEFAULT 0 NOT NULL,
    bank_id uuid,
    last_digits character varying(255) DEFAULT ''::character varying NOT NULL,
    connection_status character varying(255) DEFAULT 'active'::character varying NOT NULL,
    connection_id character varying(255) NOT NULL,
    linked_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    is_primary boolean DEFAULT false NOT NULL,
    link_label character varying(120),
    provider character varying(30) DEFAULT 'LEGACY'::character varying NOT NULL,
    provider_account_id character varying(128),
    institution_id character varying(128),
    institution_name character varying(180),
    account_type character varying(40),
    currency_code character varying(3),
    country_code character varying(3),
    balance_synced_at timestamp(6) without time zone
);


ALTER TABLE public.user_bank OWNER TO postgres;

--
-- TOC entry 242 (class 1259 OID 125793)
-- Name: user_bill_providers; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.user_bill_providers (
    id uuid DEFAULT gen_random_uuid() CONSTRAINT user_bill_providers_user_bill_provider_id_not_null NOT NULL,
    user_id uuid NOT NULL,
    provider_id uuid NOT NULL,
    account_reference character varying(255) NOT NULL,
    linked_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    active boolean DEFAULT true NOT NULL,
    label character varying(100),
    currency_code character varying(120) DEFAULT ''::character varying NOT NULL,
    customer_name character varying(150)
);


ALTER TABLE public.user_bill_providers OWNER TO postgres;

--
-- TOC entry 256 (class 1259 OID 126158)
-- Name: user_budgets; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.user_budgets (
    user_id uuid NOT NULL,
    limit_amount numeric(19,4) CONSTRAINT user_budgets_monthly_limit_not_null NOT NULL,
    currency_code character varying(3) NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    period character varying(20) DEFAULT 'MONTHLY'::character varying NOT NULL,
    version bigint DEFAULT 0 NOT NULL
);


ALTER TABLE public.user_budgets OWNER TO postgres;

--
-- TOC entry 237 (class 1259 OID 125672)
-- Name: user_cards; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.user_cards (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    card_id uuid,
    wallet_id uuid,
    last4 character varying(4) NOT NULL,
    balance numeric(38,2) DEFAULT 0 NOT NULL,
    exp_month integer,
    exp_year integer,
    nfc_enabled boolean DEFAULT true NOT NULL,
    qr_enabled boolean DEFAULT true NOT NULL,
    status character varying(20) DEFAULT 'ACTIVE'::character varying NOT NULL,
    issued_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    currency_code character varying(3),
    provider_id uuid,
    account_id uuid,
    billing_country character varying(3),
    is_default boolean DEFAULT false NOT NULL,
    last_used_at timestamp(6) without time zone,
    provider character varying(20) NOT NULL,
    brand character varying(30),
    signature character varying(120) NOT NULL,
    token_encrypted text NOT NULL,
    name character varying(255) NOT NULL,
    type character varying(255) NOT NULL,
    CONSTRAINT user_cards_expiry_month_check CHECK (((exp_month >= 1) AND (exp_month <= 12))),
    CONSTRAINT user_cards_status_check CHECK (((status)::text = ANY ((ARRAY['ACTIVE'::character varying, 'FROZEN'::character varying, 'REMOVED'::character varying])::text[])))
);


ALTER TABLE public.user_cards OWNER TO postgres;

--
-- TOC entry 260 (class 1259 OID 126325)
-- Name: user_challenges; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.user_challenges (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    challenge_id uuid NOT NULL,
    status character varying(30) DEFAULT 'IN_PROGRESS'::character varying NOT NULL,
    current_amount numeric(19,4) DEFAULT 0.0000 NOT NULL,
    target_amount numeric(19,4) NOT NULL,
    started_at timestamp without time zone DEFAULT now() NOT NULL,
    ends_at timestamp without time zone NOT NULL,
    completed_at timestamp without time zone,
    created_at timestamp(6) without time zone DEFAULT now() NOT NULL,
    updated_at timestamp(6) without time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.user_challenges OWNER TO postgres;

--
-- TOC entry 230 (class 1259 OID 125513)
-- Name: user_consents; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.user_consents (
    id uuid DEFAULT gen_random_uuid() CONSTRAINT user_consents_consent_id_not_null NOT NULL,
    user_id uuid NOT NULL,
    document_id uuid NOT NULL,
    ip_address character varying(20) NOT NULL,
    accepted_at timestamp with time zone DEFAULT now() NOT NULL,
    device_info character varying(255)
);


ALTER TABLE public.user_consents OWNER TO postgres;

--
-- TOC entry 263 (class 1259 OID 126371)
-- Name: user_gamification_settings; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.user_gamification_settings (
    user_id uuid NOT NULL,
    challenges_enabled boolean DEFAULT false NOT NULL,
    created_at timestamp without time zone DEFAULT now() NOT NULL,
    updated_at timestamp without time zone DEFAULT now() NOT NULL,
    id uuid DEFAULT gen_random_uuid() NOT NULL
);


ALTER TABLE public.user_gamification_settings OWNER TO postgres;

--
-- TOC entry 5875 (class 0 OID 0)
-- Dependencies: 263
-- Name: TABLE user_gamification_settings; Type: COMMENT; Schema: public; Owner: postgres
--

COMMENT ON TABLE public.user_gamification_settings IS 'Per-user gamification preferences (challenges_enabled).';


--
-- TOC entry 5876 (class 0 OID 0)
-- Dependencies: 263
-- Name: COLUMN user_gamification_settings.challenges_enabled; Type: COMMENT; Schema: public; Owner: postgres
--

COMMENT ON COLUMN public.user_gamification_settings.challenges_enabled IS 'When FALSE the ZGrow challenges section stays collapsed and never tracks.';


--
-- TOC entry 285 (class 1259 OID 164037)
-- Name: user_identity_verifications; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.user_identity_verifications (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    country_code character varying(2) NOT NULL,
    identity_type_key character varying(40) NOT NULL,
    identity_number_encrypted text NOT NULL,
    masked_identity_number character varying(40),
    verification_status character varying(20) NOT NULL,
    provider_reference character varying(120),
    rejection_reason character varying(500),
    front_image_url text,
    back_image_url text,
    selfie_image_url text,
    issue_date date,
    expiry_date date,
    verified_at timestamp(6) without time zone,
    created_at timestamp(6) without time zone DEFAULT now() NOT NULL,
    updated_at timestamp(6) without time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.user_identity_verifications OWNER TO postgres;

--
-- TOC entry 286 (class 1259 OID 164061)
-- Name: user_kyc_documents; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.user_kyc_documents (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    verification_id uuid,
    document_type character varying(40),
    document_number character varying(80),
    document_issuing_country character varying(3),
    document_expiration_date date,
    kyc_status character varying(20) NOT NULL,
    front_image_url character varying(512),
    back_image_url character varying(512),
    selfie_image_url character varying(512),
    verification_status character varying(30) NOT NULL,
    rejection_reason character varying(500),
    kyc_reviewed_at timestamp(6) without time zone,
    kyc_reviewed_by uuid,
    kyc_review_note character varying(500),
    version bigint DEFAULT 0 NOT NULL,
    submitted_at timestamp(6) without time zone DEFAULT now() NOT NULL,
    updated_at timestamp(6) without time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.user_kyc_documents OWNER TO postgres;

--
-- TOC entry 228 (class 1259 OID 125481)
-- Name: user_profiles; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.user_profiles (
    user_id uuid NOT NULL,
    date_of_birth date,
    identity_document_type character varying(30),
    identity_document_number character varying(60),
    identity_document_issuing_country_code character varying(255),
    address_1 character varying(120),
    address_2 character varying(120),
    city_name character varying(60),
    state_or_region character varying(60),
    postal_code character varying(20),
    occupation_title character varying(80),
    anti_money_laundering_status character varying(20) DEFAULT 'CLEAR'::character varying CONSTRAINT user_profiles_aml_status_not_null NOT NULL,
    politically_exposed_person boolean DEFAULT false CONSTRAINT user_profiles_is_pep_not_null NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    nationality_country_code character varying(3),
    identity_document_expiration_date date,
    kyc_status character varying(20) DEFAULT 'pending'::character varying NOT NULL,
    id_document_front_path character varying(255),
    id_document_back_path character varying(255),
    selfie_path character varying(255),
    id_document_front_image_url character varying(500),
    id_document_back_image_url character varying(500),
    selfie_image_url character varying(500),
    risk_score_level character varying(20),
    kyc_submitted_at timestamp with time zone,
    kyc_reviewed_at timestamp with time zone,
    kyc_reviewed_by uuid,
    kyc_review_note character varying(500),
    country_code character varying(3),
    CONSTRAINT user_profiles_aml_status_check CHECK (((anti_money_laundering_status)::text = ANY ((ARRAY['CLEAR'::character varying, 'IN_REVIEW'::character varying, 'PENDING_REVIEW'::character varying, 'FLAGGED'::character varying])::text[]))),
    CONSTRAINT user_profiles_id_document_type_check CHECK (((identity_document_type)::text = ANY (ARRAY[('NATIONAL_ID'::character varying)::text, ('PASSPORT'::character varying)::text, ('VOTERS_ID'::character varying)::text, ('DRIVERS_LICENSE'::character varying)::text, ('RESIDENCE_PERMIT'::character varying)::text])))
);


ALTER TABLE public.user_profiles OWNER TO postgres;

--
-- TOC entry 264 (class 1259 OID 126383)
-- Name: user_savings; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.user_savings (
    saving_id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    currency_code character varying(3) NOT NULL,
    amount numeric(19,4) NOT NULL,
    source character varying(30) NOT NULL,
    reference_id uuid,
    note character varying(255),
    created_at timestamp without time zone DEFAULT now() NOT NULL,
    updated_at timestamp without time zone DEFAULT now() NOT NULL,
    CONSTRAINT chk_user_savings_source CHECK (((source)::text = ANY (ARRAY[('MILESTONE'::character varying)::text, ('CHALLENGE'::character varying)::text, ('MANUAL'::character varying)::text, ('DEPOSIT'::character varying)::text]))),
    CONSTRAINT user_savings_source_check CHECK (((source)::text = ANY (ARRAY[('MILESTONE'::character varying)::text, ('CHALLENGE'::character varying)::text, ('MANUAL'::character varying)::text, ('DEPOSIT'::character varying)::text])))
);


ALTER TABLE public.user_savings OWNER TO postgres;

--
-- TOC entry 5877 (class 0 OID 0)
-- Dependencies: 264
-- Name: TABLE user_savings; Type: COMMENT; Schema: public; Owner: postgres
--

COMMENT ON TABLE public.user_savings IS 'Per-user savings ledger — source of truth for the "Overall Savings" hero total.';


--
-- TOC entry 5878 (class 0 OID 0)
-- Dependencies: 264
-- Name: COLUMN user_savings.source; Type: COMMENT; Schema: public; Owner: postgres
--

COMMENT ON COLUMN public.user_savings.source IS 'Where the saved money came from (challenge progress, manual top-up, milestone, deposit).';


--
-- TOC entry 280 (class 1259 OID 128529)
-- Name: user_services; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.user_services (
    id uuid CONSTRAINT user_services_user_service_id_not_null NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    provider_id uuid NOT NULL,
    service_kind character varying(10) NOT NULL,
    user_id uuid NOT NULL
);


ALTER TABLE public.user_services OWNER TO postgres;

--
-- TOC entry 227 (class 1259 OID 125450)
-- Name: users; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.users (
    id uuid DEFAULT gen_random_uuid() CONSTRAINT users_user_id_not_null NOT NULL,
    first_name character varying(60) NOT NULL,
    last_name character varying(60) NOT NULL,
    email character varying(120) NOT NULL,
    phone_number character varying(20) NOT NULL,
    country_code character varying(3) NOT NULL,
    password_hash character varying(120) NOT NULL,
    transaction_pin_hash character varying(120) NOT NULL,
    user_type character varying(20) DEFAULT 'APP_USER'::character varying NOT NULL,
    status character varying(20) DEFAULT 'ACTIVE'::character varying NOT NULL,
    kyc_tier smallint DEFAULT 0 NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    version bigint DEFAULT 0 NOT NULL
);


ALTER TABLE public.users OWNER TO postgres;

--
-- TOC entry 233 (class 1259 OID 125585)
-- Name: virtual_accounts; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.virtual_accounts (
    id uuid DEFAULT gen_random_uuid() CONSTRAINT accounts_account_id_not_null NOT NULL,
    wallet_id uuid,
    label character varying(255) CONSTRAINT accounts_account_name_not_null NOT NULL,
    currency_code character varying(3) CONSTRAINT accounts_currency_code_not_null NOT NULL,
    zentag character varying(128) CONSTRAINT accounts_zentag_not_null NOT NULL,
    balance numeric(38,2) DEFAULT 0 CONSTRAINT accounts_balance_not_null NOT NULL,
    is_default boolean DEFAULT false CONSTRAINT accounts_is_default_not_null NOT NULL,
    status character varying(50) DEFAULT 'ACTIVE'::character varying CONSTRAINT accounts_status_not_null NOT NULL,
    created_at timestamp with time zone DEFAULT now() CONSTRAINT accounts_created_at_not_null NOT NULL,
    updated_at timestamp with time zone DEFAULT now() CONSTRAINT accounts_updated_at_not_null NOT NULL,
    user_id uuid NOT NULL,
    account_type character varying(40) DEFAULT 'USER'::character varying NOT NULL,
    phone_number character varying(40) DEFAULT ''::character varying NOT NULL,
    email character varying(120) DEFAULT ''::character varying NOT NULL,
    version bigint DEFAULT 0 NOT NULL,
    CONSTRAINT chk_accounts_balance_not_negative CHECK ((balance >= (0)::numeric))
);


ALTER TABLE public.virtual_accounts OWNER TO postgres;

--
-- TOC entry 273 (class 1259 OID 126602)
-- Name: voice_ai_commands; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.voice_ai_commands (
    id uuid DEFAULT gen_random_uuid() CONSTRAINT voice_commands_command_id_not_null NOT NULL,
    user_id uuid CONSTRAINT voice_commands_user_id_not_null NOT NULL,
    command_type character varying(20) CONSTRAINT voice_commands_command_type_not_null NOT NULL,
    language character varying(10) DEFAULT 'en'::character varying CONSTRAINT voice_commands_language_not_null NOT NULL,
    transcript text CONSTRAINT voice_commands_transcript_not_null NOT NULL,
    response_text text,
    status character varying(20) DEFAULT 'PROCESSED'::character varying CONSTRAINT voice_commands_status_not_null NOT NULL,
    fraud_alert boolean DEFAULT false CONSTRAINT voice_commands_fraud_alert_not_null NOT NULL,
    fraud_reason text,
    created_at timestamp with time zone DEFAULT now() CONSTRAINT voice_commands_created_at_not_null NOT NULL,
    updated_at timestamp with time zone DEFAULT now() CONSTRAINT voice_commands_updated_at_not_null NOT NULL,
    intent character varying(40),
    duration_ms integer,
    confidence numeric(4,3),
    CONSTRAINT voice_ai_commands_type_check CHECK (((command_type)::text = ANY ((ARRAY['VOICE'::character varying, 'CHAT'::character varying, 'TEXT'::character varying])::text[])))
);


ALTER TABLE public.voice_ai_commands OWNER TO postgres;

--
-- TOC entry 232 (class 1259 OID 125569)
-- Name: wallets; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.wallets (
    wallet_id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    wallet_name character varying(255) NOT NULL,
    country_code character varying(3),
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.wallets OWNER TO postgres;

--
-- TOC entry 5862 (class 0 OID 164020)
-- Dependencies: 284
-- Data for Name: accounts_limits; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.accounts_limits (id, currency_code, kyc_tier, limit_amount, created_at, updated_at) FROM stdin;
\.


--
-- TOC entry 5850 (class 0 OID 126582)
-- Dependencies: 272
-- Data for Name: alerts; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.alerts (id, user_id, name, message, severity, is_resolved, related_transaction_id, created_at) FROM stdin;
\.


--
-- TOC entry 5823 (class 0 OID 125946)
-- Dependencies: 245
-- Data for Name: banks; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.banks (id, code, name, gateway, iban, currency_code, pay_with_bank, swift_bic, country_code, country, routing_number, type, active, created_at, updated_at, max_daily_value, max_monthly_value, min_txn_limit, max_txn_limit, max_weekly_value) FROM stdin;
0b495244-e082-4fe4-8b05-76b1431f533d	11	Co-operative Bank of Kenya Ltd	PAYSTACK	\N	KES	f	\N	KE	Kenya	\N	kepss	ACTIVE	2026-11-01 05:08:57.882676+05:30	2026-11-29 16:17:44.064849+05:30	\N	\N	\N	\N	\N
ef9f9cb4-4140-4584-8411-f9d0beede75f	100882	CARDINALSTONE FINANCE	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-29 13:38:04.760229+05:30	2026-11-29 13:38:04.760229+05:30	\N	\N	\N	\N	\N
44e9de1e-b2fa-4def-832b-dd9fa495542a	54	Victoria Commercial Bank Ltd	PAYSTACK	\N	USD	f	\N	KE	Kenya	\N	kepss	ACTIVE	2026-11-01 05:08:58.412677+05:30	2026-11-29 16:17:44.726849+05:30	\N	\N	\N	\N	\N
09f5289a-6ce4-4978-bfdb-6927179f4c22	Airtel	AIRTEL	FLUTTERWAVE	\N	KES	\N	\N	KE	\N	\N	\N	ACTIVE	2026-10-26 21:04:41.001934+05:30	2026-11-29 16:17:45.74185+05:30	\N	\N	\N	\N	\N
8135e1c9-21f3-4856-956b-4918983b3b8e	airtel	AIRTEL	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-10-26 21:04:46.087931+05:30	2026-11-29 16:17:50.031845+05:30	\N	\N	\N	\N	\N
896dff92-3621-4fc6-ac4a-98c158e0352d	50572	BANKIT MICROFINANCE BANK LTD	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.442566+05:30	2026-11-29 16:17:36.009768+05:30	\N	\N	\N	\N	\N
d138f593-4725-4ffa-88e3-130d074f695b	100025	KONGAPAY (Kongapay Technologies Limited)(formerly Zinternet)	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.801083+05:30	2026-11-29 16:17:36.335768+05:30	\N	\N	\N	\N	\N
711aa121-e054-448e-94ad-e30cd09ddb29	50840	U&C Microfinance Bank Ltd (U AND C MFB)	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:38.067085+05:30	2026-11-29 16:17:36.632769+05:30	\N	\N	\N	\N	\N
d08a65e2-d170-47e3-8bcb-522c39215d34	51253	YCT MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:38.037085+05:30	2026-11-29 16:17:36.709767+05:30	\N	\N	\N	\N	\N
a8f7599f-8669-4e78-9cad-e3c68a344559	90667	KAYI MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.785083+05:30	2026-11-01 05:08:37.785083+05:30	\N	\N	\N	\N	\N
f9b12182-72f0-4f58-9c0b-7f7d4a0db20e	431010	Ubank Ltd	PAYSTACK	\N	ZAR	f	\N	ZA	South Africa	\N	basa	ACTIVE	2026-11-01 05:10:23.515535+05:30	2026-11-01 05:10:23.515535+05:30	\N	\N	\N	\N	\N
39ed2a88-e675-4bbe-aa5d-64d921ae9325	588000	VBS Mutual Bank	PAYSTACK	\N	ZAR	f	\N	ZA	South Africa	\N	basa	ACTIVE	2026-11-01 05:10:23.518531+05:30	2026-11-01 05:10:23.518531+05:30	\N	\N	\N	\N	\N
5d4d22d9-086a-49eb-bbbd-922ef0890d89	CI260	AFG Bank (Financière de Atlantic Group)	PAYSTACK	\N	XOF	f	\N	CI	Côte d'Ivoire	\N	bceao	ACTIVE	2026-11-01 05:10:42.838497+05:30	2026-11-01 05:10:42.838497+05:30	\N	\N	\N	\N	\N
f253eea0-07ab-45aa-9c34-b6c6db1a5c35	CI194	Afrika Banque Côte d’Ivoire	PAYSTACK	\N	XOF	f	\N	CI	Côte d'Ivoire	\N	bceao	ACTIVE	2026-11-01 05:10:42.840497+05:30	2026-11-01 05:10:42.840497+05:30	\N	\N	\N	\N	\N
7643c6db-8869-4058-a516-341ec9216215	CI106	Afriland First Bank Ivory Coast	PAYSTACK	\N	XOF	f	\N	CI	Côte d'Ivoire	\N	bceao	ACTIVE	2026-11-01 05:10:42.842497+05:30	2026-11-01 05:10:42.842497+05:30	\N	\N	\N	\N	\N
dce60334-1fc4-4c29-8fb3-f336bed49100	CI032	Bank of Africa Côte d'Ivoire	PAYSTACK	\N	XOF	f	\N	CI	Côte d'Ivoire	\N	bceao	ACTIVE	2026-11-01 05:10:42.844497+05:30	2026-11-01 05:10:42.844497+05:30	\N	\N	\N	\N	\N
e40379ea-c60d-4ccd-90d4-7b4906da9935	CI034	Banque Atlantique Côte d'Ivoire	PAYSTACK	\N	XOF	f	\N	CI	Côte d'Ivoire	\N	bceao	ACTIVE	2026-11-01 05:10:42.846497+05:30	2026-11-01 05:10:42.846497+05:30	\N	\N	\N	\N	\N
e73f4688-2ce9-49f3-a2fa-78fb7d88f267	CI068	Banque de l'Habitat de Côte d'Ivoire	PAYSTACK	\N	XOF	f	\N	CI	Côte d'Ivoire	\N	bceao	ACTIVE	2026-11-01 05:10:42.848498+05:30	2026-11-01 05:10:42.848498+05:30	\N	\N	\N	\N	\N
193703b5-620c-49da-ac2f-6c94cc9af6d4	CI180	Banque De l'Union CI	PAYSTACK	\N	XOF	f	\N	CI	Côte d'Ivoire	\N	bceao	ACTIVE	2026-11-01 05:10:42.849497+05:30	2026-11-01 05:10:42.849497+05:30	\N	\N	\N	\N	\N
f84d320c-4bcc-4187-b025-b95a4cc23515	CI162	BGFI Bank	PAYSTACK	\N	XOF	f	\N	CI	Côte d'Ivoire	\N	bceao	ACTIVE	2026-11-01 05:10:42.857496+05:30	2026-11-01 05:10:42.857496+05:30	\N	\N	\N	\N	\N
6f82d493-364a-4a51-bad6-4c9ef9fd16d0	MTN	MTN Mobile Money	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.076876+05:30	2026-10-26 21:04:27.076876+05:30	\N	\N	\N	\N	\N
f14ce2b6-67ee-47b6-a4e1-c56741112aab	VODAFONE	Vodafone Mobile Money	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.087875+05:30	2026-10-26 21:04:27.087875+05:30	\N	\N	\N	\N	\N
02e8eb0e-62bd-4a7d-b45e-c75b2c8b5d70	AIRTELTIGO	Airtel-Tigo Mobile Money	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.092877+05:30	2026-10-26 21:04:27.092877+05:30	\N	\N	\N	\N	\N
9831d5d2-8988-4614-92c4-b84d5cf36364	10550214	The Hongkong and Shanghai Banking Corporation Limited	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.097876+05:30	2026-10-26 21:04:27.097876+05:30	\N	\N	\N	\N	\N
65e81ea0-e237-4449-b0e2-89102bd8f1f1	11088200	Giro Elszamolasforgalmi Zrt.	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.101873+05:30	2026-10-26 21:04:27.101873+05:30	\N	\N	\N	\N	\N
06b4a5d7-1774-4806-a066-167b273dabb9	11276282	First National Bank Ghana Limited	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.105874+05:30	2026-10-26 21:04:27.105874+05:30	\N	\N	\N	\N	\N
1e3fd228-0dff-4d61-8511-0abf92b2acdc	11299458	OMNIBANK GHANA LIMITED	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.110873+05:30	2026-10-26 21:04:27.110873+05:30	\N	\N	\N	\N	\N
d7d5d780-be02-48f4-a768-c41ffce0739b	11319374	GHL Bank Ltd	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.114872+05:30	2026-10-26 21:04:27.114872+05:30	\N	\N	\N	\N	\N
6cf0aecb-5fea-4895-abd3-fd4f64150a02	11350352	Consolidated Bank Ghana Limited	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.118874+05:30	2026-10-26 21:04:27.118874+05:30	\N	\N	\N	\N	\N
8d0fac3e-816c-4b13-bf0a-3a51d1a46dac	1812142W72	GH PREPAID	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.121873+05:30	2026-10-26 21:04:27.121873+05:30	\N	\N	\N	\N	\N
b41f39ff-db1a-4241-8a81-9b5fbf918e20	190815670S	 VISA	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.125876+05:30	2026-10-26 21:04:27.125876+05:30	\N	\N	\N	\N	\N
da7c00e0-b90c-4fb1-8a00-454e3300820c	2006168ICS	Standard Chartered Bk Ghana Int	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.129874+05:30	2026-10-26 21:04:27.129874+05:30	\N	\N	\N	\N	\N
c56f4728-ddc9-460d-981e-9aab763260d1	2006228LG0	UNITED BANK FOR AFRICA (GHANA) LTD	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.132875+05:30	2026-10-26 21:04:27.132875+05:30	\N	\N	\N	\N	\N
e536dd08-7b78-4c0e-8ce1-aa96c76c744f	20112200	Partner Banka d.d.	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.136873+05:30	2026-10-26 21:04:27.136873+05:30	\N	\N	\N	\N	\N
7da7d957-cae2-48b4-9f64-64bbd7bd8dde	20313200	Agricultural Development Bank Limited	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.140874+05:30	2026-10-26 21:04:27.140874+05:30	\N	\N	\N	\N	\N
7ec8dfaa-eed1-4f8c-b7ff-4dfbcdc3ee67	20313400	Bank of Ghana	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.145875+05:30	2026-10-26 21:04:27.145875+05:30	\N	\N	\N	\N	\N
57ce980c-6fea-4c58-8789-082f0da9bea7	20313500	Barclays Bank of Ghana Limited	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.149874+05:30	2026-10-26 21:04:27.149874+05:30	\N	\N	\N	\N	\N
acf4c7b5-06b2-4984-aabd-4ac218247ead	20313600	GCB Bank Limited	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.152874+05:30	2026-10-26 21:04:27.152874+05:30	\N	\N	\N	\N	\N
9996a6cc-03b8-4a58-8434-63c2a4725c16	20313800	Universal Merchant Bank	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.155874+05:30	2026-10-26 21:04:27.155874+05:30	\N	\N	\N	\N	\N
6ac5985c-7a3f-4c4a-8f8c-59f4e7994a8c	20313900	National Investment Bank Ltd	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.160875+05:30	2026-10-26 21:04:27.160875+05:30	\N	\N	\N	\N	\N
b1f8f3eb-19e2-4e77-939c-dd15c47cb86e	20314100	Societe Generale Ghana Limited	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.164875+05:30	2026-10-26 21:04:27.164875+05:30	\N	\N	\N	\N	\N
98357f56-9ac4-4b9d-8fe9-235c3be32b31	20314200	Standard Chartered Bank Ghana Limited	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.167873+05:30	2026-10-26 21:04:27.167873+05:30	\N	\N	\N	\N	\N
41b1b7d7-c749-4e9f-80e7-4ae4950cd500	20321900	Societe Generale Haitienne de Banque S.A. (Sogebank)	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.171875+05:30	2026-10-26 21:04:27.171875+05:30	\N	\N	\N	\N	\N
d2e9b460-432f-450f-befe-308f2e5ed8a9	20497300	BNG Bank N V	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.175875+05:30	2026-10-26 21:04:27.175875+05:30	\N	\N	\N	\N	\N
1bd7e189-387d-48a8-a778-93232fb7fee0	22031960	Cal Bank Limited	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.181874+05:30	2026-10-26 21:04:27.181874+05:30	\N	\N	\N	\N	\N
64a0e431-afd9-4dde-a107-cc2c5a5fa3c7	25449292	DBS Group Holdings Ltd	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.184874+05:30	2026-10-26 21:04:27.184874+05:30	\N	\N	\N	\N	\N
6b32fc7b-d511-4f1b-bcdc-c32966dc1473	25528546	Financial Brokerage Group (Fbg)	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.188873+05:30	2026-10-26 21:04:27.188873+05:30	\N	\N	\N	\N	\N
410d68ff-ad5c-4ef2-8c0d-0c0ea801050e	25544088	Arb Apex Bank Limited	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.193875+05:30	2026-10-26 21:04:27.193875+05:30	\N	\N	\N	\N	\N
815edd79-74b3-4658-9510-50f999ba24fd	25549518	Stock Exchange Of Hong Kong Ltd, The	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.197874+05:30	2026-10-26 21:04:27.197874+05:30	\N	\N	\N	\N	\N
dabd8813-8fbe-4757-b6fd-b9bedd3258ef	25562284	Guaranty Trust Bank (Ghana) Ltd	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.200874+05:30	2026-10-26 21:04:27.200874+05:30	\N	\N	\N	\N	\N
f458c10a-f102-4156-a1c1-aee197e34dd5	25570554	Fidelity Bank Ghana Ltd.	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.203874+05:30	2026-10-26 21:04:27.203874+05:30	\N	\N	\N	\N	\N
ae7c4d44-6de3-4324-829e-0d3f5fbf3e4c	25785380	Banque Sahelo-Saharienne Pour LInvestissment et le Commerce (Ghana) Lt	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.206873+05:30	2026-10-26 21:04:27.206873+05:30	\N	\N	\N	\N	\N
d7912728-59f1-44c7-a21b-81c1c2cbd2b7	25817360	Guaranty Trust Bank (UK) Limited	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.211872+05:30	2026-10-26 21:04:27.211872+05:30	\N	\N	\N	\N	\N
6078f98e-f8ac-42b6-93d6-fabe0273896b	25892776	Bank of Baroda (Ghana) Limited	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.214874+05:30	2026-10-26 21:04:27.214874+05:30	\N	\N	\N	\N	\N
c1edfef9-07b2-4acf-b330-cee8818c7551	25897096	Gatehouse Bank Plc	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.218873+05:30	2026-10-26 21:04:27.218873+05:30	\N	\N	\N	\N	\N
19c2de28-fdf5-4a31-bba9-9c372861bb5e	26153374	Access Bank (Ghana) PLC	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.221873+05:30	2026-10-26 21:04:27.221873+05:30	\N	\N	\N	\N	\N
c69d849c-6515-4fe4-bde0-6f361a531842	26153460	Noble Group Ltd	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.224872+05:30	2026-10-26 21:04:27.224872+05:30	\N	\N	\N	\N	\N
c18233af-33cc-4002-87ea-a2b9e1a5edf8	26156818	Ghazanfar Bank	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.229874+05:30	2026-10-26 21:04:27.229874+05:30	\N	\N	\N	\N	\N
5bc01428-87fb-4df0-8664-132e31eda093	26545578	Social Security And National Insurance Trust	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.232872+05:30	2026-10-26 21:04:27.232872+05:30	\N	\N	\N	\N	\N
ec175aba-cb8f-4e60-b0b6-060a32714bc6	26675842	Energy Bank Ghana Limited	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.235873+05:30	2026-10-26 21:04:27.235873+05:30	\N	\N	\N	\N	\N
4551fd05-388f-47fc-9875-22bb7c9ae174	26699422	Ghana Revenue Authority	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.238873+05:30	2026-10-26 21:04:27.238873+05:30	\N	\N	\N	\N	\N
fd1cf115-3c6c-41ef-9301-811f2c2eb46b	26708398	Pacific Eagle Asset Management Ltd	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.243878+05:30	2026-10-26 21:04:27.243878+05:30	\N	\N	\N	\N	\N
ff33515b-dd92-43dd-9e7e-a8ddef837ef8	26852136	Independent Petroleum Group	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.249872+05:30	2026-10-26 21:04:27.249872+05:30	\N	\N	\N	\N	\N
82c66f73-0c7f-4015-8b3c-0643d54906fd	26935088	Controller And Accountant-GeneralS Department	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.252875+05:30	2026-10-26 21:04:27.252875+05:30	\N	\N	\N	\N	\N
2781d239-496f-4fe2-9014-d6a1a64fb5c0	26935170	Partners Group AG	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.255882+05:30	2026-10-26 21:04:27.255882+05:30	\N	\N	\N	\N	\N
bd84ec54-9485-4167-a47c-719a49f8f608	26955918	Compass Global Holdings Pty Ltd	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.260875+05:30	2026-10-26 21:04:27.260875+05:30	\N	\N	\N	\N	\N
33a03334-da59-424e-bff7-d494660641fc	27096388	Global Exchange Centre Limited	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.263874+05:30	2026-10-26 21:04:27.263874+05:30	\N	\N	\N	\N	\N
ffac0535-d843-435e-a7db-84c51e27f738	27108818	Volta River Authority	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.266874+05:30	2026-10-26 21:04:27.266874+05:30	\N	\N	\N	\N	\N
34a359ef-de30-4b92-b89c-b7581676c69b	27127004	Norma Group Holding	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.269872+05:30	2026-10-26 21:04:27.269872+05:30	\N	\N	\N	\N	\N
f381e2a2-ab66-48bc-8e7a-dacd77b2d1eb	27208826	Tronox Global Holdings Pty Limited	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.273873+05:30	2026-10-26 21:04:27.273873+05:30	\N	\N	\N	\N	\N
3c543777-163d-4902-8091-f5dd427df9c9	27209142	Cqlt Saargummi Technologies SAR.l	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.278874+05:30	2026-10-26 21:04:27.278874+05:30	\N	\N	\N	\N	\N
8e92792e-f028-43de-bbc9-73334bb5299f	27257744	Pigeon Corporation	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.283874+05:30	2026-10-26 21:04:27.283874+05:30	\N	\N	\N	\N	\N
608ebb7b-4610-42bd-8353-ca18534fc11d	27349456	Ping An Of China Asset Management (Hong Kong) Company Ltd	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.287874+05:30	2026-10-26 21:04:27.287874+05:30	\N	\N	\N	\N	\N
c6f01d10-1488-4cba-bcd8-12255ef33431	27352014	Gebr. Heinemann Se And Co.KG	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.290874+05:30	2026-10-26 21:04:27.290874+05:30	\N	\N	\N	\N	\N
5614fa17-e381-4689-9a68-5281593cf4ef	27404306	Cgnpc Huasheng Investment Limited	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.294876+05:30	2026-10-26 21:04:27.294876+05:30	\N	\N	\N	\N	\N
95dfffd1-4804-43bd-a24b-6051c88d86a7	27451510	Premium Bank Ghana Limited	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.298875+05:30	2026-10-26 21:04:27.298875+05:30	\N	\N	\N	\N	\N
48f05f42-3e24-4eef-b52a-092dfb94756f	27452668	G.H. Financials Ltd	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.300875+05:30	2026-10-26 21:04:27.300875+05:30	\N	\N	\N	\N	\N
e4568899-bf32-41ba-a64c-17e04b1f110b	GH_FIDELITY	Fidelity Bank Ghana	PAYSTACK	\N	GHS	t	FBLIGHAC	GH	Ghana	240100	BANK	SUSPENDED	2026-10-23 14:22:17.693286+05:30	2026-10-23 14:22:17.693286+05:30	\N	\N	\N	\N	\N
cfe180ab-1bf6-4d60-bff4-1495fcd041af	GH_CAL	CalBank Ghana	PAYSTACK	\N	GHS	t	CBGHGHAC	GH	Ghana	140100	BANK	SUSPENDED	2026-10-23 14:22:17.693286+05:30	2026-10-23 14:22:17.693286+05:30	\N	\N	\N	\N	\N
79910b26-7a3b-4781-8032-7d3167c3b4d7	GH_GCB	GCB Bank Ghana	PAYSTACK	\N	GHS	t	GHCBGHAC	GH	Ghana	040100	BANK	SUSPENDED	2026-10-23 14:22:17.693286+05:30	2026-10-23 14:22:17.693286+05:30	\N	\N	\N	\N	\N
5d55563a-6a41-4e2e-a41f-ef29c0168d2c	GH_ABSA	Absa Bank Ghana	PAYSTACK	\N	GHS	t	ABNAGHAC	GH	Ghana	060100	BANK	SUSPENDED	2026-10-23 14:22:17.693286+05:30	2026-10-23 14:22:17.693286+05:30	\N	\N	\N	\N	\N
e04b7848-d78d-4762-93f0-0a738d4280fd	27457008	Asahi Group Holdings, Ltd.	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.303875+05:30	2026-10-26 21:04:27.303875+05:30	\N	\N	\N	\N	\N
2b7b2a3f-7d15-402d-97a1-d449e3ff775a	27462484	Heritage Bank Limited	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.307874+05:30	2026-10-26 21:04:27.307874+05:30	\N	\N	\N	\N	\N
46785f07-8587-4b89-aea8-e724be353451	27464082	Grabtaxi Holdings PTE LTD	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.312875+05:30	2026-10-26 21:04:27.312875+05:30	\N	\N	\N	\N	\N
9cda1272-a33d-4f61-a7ae-736599f41472	27466360	Al Ghurair International Exchange	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.315874+05:30	2026-10-26 21:04:27.315874+05:30	\N	\N	\N	\N	\N
924ea024-3d60-437e-9916-cd4326f9d844	27547278	Dogan Sirketler Grubu Holding AS	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.318886+05:30	2026-10-26 21:04:27.318886+05:30	\N	\N	\N	\N	\N
be805a40-f155-4491-a191-5d847cca21ed	50480908	GN Bank Limited	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.322875+05:30	2026-10-26 21:04:27.322875+05:30	\N	\N	\N	\N	\N
55f4b58e-bd97-4056-9dfc-349b44082347	60002121	Banque Populaire de Rabat-Kenitra	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.332872+05:30	2026-10-26 21:04:27.332872+05:30	\N	\N	\N	\N	\N
fc27da06-ee31-44e9-9cda-572017982fe4	60003190	Prudential Bank Ltd	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.336873+05:30	2026-10-26 21:04:27.336873+05:30	\N	\N	\N	\N	\N
a7b44c91-42b8-4e87-9123-1c99f50892b9	60003191	First Atlantic Bank Ltd	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.339875+05:30	2026-10-26 21:04:27.339875+05:30	\N	\N	\N	\N	\N
c58de1f9-85e1-4dd3-9d80-4fd0c11397fb	60003193	FBN Bank (Ghana) Limited	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.343879+05:30	2026-10-26 21:04:27.344873+05:30	\N	\N	\N	\N	\N
34aeeaa7-08ad-44d6-9047-0c779d138273	96683220	Privredna banka Zagreb d.d.	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.347875+05:30	2026-10-26 21:04:27.347875+05:30	\N	\N	\N	\N	\N
014c388f-d50b-4686-8248-272cf4063695	96788653	Ghana International Bank plc	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.349875+05:30	2026-10-26 21:04:27.350875+05:30	\N	\N	\N	\N	\N
96e7ee47-4d71-4bfc-949e-c01f89b51b0b	96793657	Republic Bank (Ghana) Ltd	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.353875+05:30	2026-10-26 21:04:27.353875+05:30	\N	\N	\N	\N	\N
3184f8b2-86f2-4a09-896a-d7fab84b737e	96855152	Guaranty Trust Bank Kenya Limited	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.357875+05:30	2026-10-26 21:04:27.357875+05:30	\N	\N	\N	\N	\N
9ca9db24-3bdb-4cd6-83b1-cfd0f6182357	97151844	Stanbic Bank Ghana Limited	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.361875+05:30	2026-10-26 21:04:27.361875+05:30	\N	\N	\N	\N	\N
ad2bbc6d-8aca-41fd-99b9-fe705b3b3290	97155860	Bank of Africa - Ghana	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.365875+05:30	2026-10-26 21:04:27.365875+05:30	\N	\N	\N	\N	\N
768e0af2-7324-4742-bac7-7d92cd59bbc8	98357706	ZENITH BANK (GHANA) LIMITED	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.367875+05:30	2026-10-26 21:04:27.367875+05:30	\N	\N	\N	\N	\N
1083f362-baf0-4ed6-a0a5-96db8f7642b7	99730556	FINANCIJSKA AGENCIJA	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.370874+05:30	2026-10-26 21:04:27.370874+05:30	\N	\N	\N	\N	\N
42169b8f-49ab-4770-83d9-bea554b031db	GH130100	Ecobank Ghana (GH130100)	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.373875+05:30	2026-10-26 21:04:27.373875+05:30	\N	\N	\N	\N	\N
d84a5c81-97f8-40ea-a4bb-4fc06f005b7c	SISL	SERVICES INTEGRITY SAVINGS & LOANS	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.377877+05:30	2026-10-26 21:04:27.377877+05:30	\N	\N	\N	\N	\N
957978b9-2fc1-408f-b9dc-a197fa2e375e	DFLC	DALEX FINANCE AND LEASING COMPANY	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.381874+05:30	2026-10-26 21:04:27.381874+05:30	\N	\N	\N	\N	\N
63057668-de52-4634-8045-7a2f06cd953e	FBN	FIRST BANK OF NIGERIA	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.385875+05:30	2026-10-26 21:04:27.385875+05:30	\N	\N	\N	\N	\N
d7d2acbc-5bcd-43c3-8ed3-7b766fc057e4	BSIC	SAHEL - SAHARA BANK (BSIC)	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.387875+05:30	2026-10-26 21:04:27.388875+05:30	\N	\N	\N	\N	\N
adb6c3b1-68b2-4009-867f-2a6b18185811	BPSL	BESTPOINT SAVINGS AND LOANS	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.390875+05:30	2026-10-26 21:04:27.391876+05:30	\N	\N	\N	\N	\N
1ca21289-f08d-42a6-81ab-54f0425173a1	ABSA	ABSA BANK GHANA LIMITED	FLUTTERWAVE	\N	GHS	\N	\N	GH	\N	\N	\N	ACTIVE	2026-10-26 21:04:27.395877+05:30	2026-10-26 21:04:27.395877+05:30	\N	\N	\N	\N	\N
baaa958e-5753-47dc-9332-f05e45fbe67f	560	Page MFBank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:32.756339+05:30	2026-10-26 21:04:32.756339+05:30	\N	\N	\N	\N	\N
2cd37a9a-36db-4189-a90c-3a86bb154a6d	304	Stanbic Mobile Money	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:32.762339+05:30	2026-10-26 21:04:32.762339+05:30	\N	\N	\N	\N	\N
ff2f76ea-fdc0-4829-aef2-d7c743c23cef	308	FortisMobile	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:32.766396+05:30	2026-10-26 21:04:32.766396+05:30	\N	\N	\N	\N	\N
30a19571-7f2d-4f53-a0d2-7b31a38cd79d	328	TagPay	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:32.76934+05:30	2026-10-26 21:04:32.76934+05:30	\N	\N	\N	\N	\N
1222ed83-6d86-43ab-8e56-87f1938f53af	309	FBNMobile	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:32.772341+05:30	2026-10-26 21:04:32.772341+05:30	\N	\N	\N	\N	\N
a0cee21e-9fca-4c75-a26f-2538e751a9d1	011	First Bank of Nigeria	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:32.777344+05:30	2026-10-26 21:04:32.777344+05:30	\N	\N	\N	\N	\N
cd0d6724-49e4-4c93-9ec1-9c6ee37e1556	326	Sterling Mobile	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:32.781338+05:30	2026-10-26 21:04:32.781338+05:30	\N	\N	\N	\N	\N
082c571e-9930-4ab4-951e-fa7428623335	990	Omoluabi Mortgage Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:32.784339+05:30	2026-10-26 21:04:32.784339+05:30	\N	\N	\N	\N	\N
0714397d-f76c-4129-af7f-14b983206bbd	311	ReadyCash (Parkway)	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:32.788341+05:30	2026-10-26 21:04:32.788341+05:30	\N	\N	\N	\N	\N
448eb636-6358-46a5-8fd3-1bc6b64add16	057	Zenith Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:32.79134+05:30	2026-10-26 21:04:32.79134+05:30	\N	\N	\N	\N	\N
6c187d9c-8cee-4efa-878e-f4f09b2749de	068	Standard Chartered Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:32.796342+05:30	2026-10-26 21:04:32.796342+05:30	\N	\N	\N	\N	\N
7d3a3d1f-8a2b-45f8-bd8c-7dc680d09e97	306	eTranzact	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:32.799339+05:30	2026-10-26 21:04:32.799339+05:30	\N	\N	\N	\N	\N
bffd82a5-f16e-4773-a362-887f7b66ddc0	070	Fidelity Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:32.803343+05:30	2026-10-26 21:04:32.803343+05:30	\N	\N	\N	\N	\N
cb33d81f-a618-425e-8c43-1269619da926	023	CitiBank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:32.806339+05:30	2026-10-26 21:04:32.806339+05:30	\N	\N	\N	\N	\N
9bdee938-f163-4b5d-8f46-b8f557fef41d	215	Unity Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:32.81134+05:30	2026-10-26 21:04:32.81134+05:30	\N	\N	\N	\N	\N
74c88ae2-9af5-450e-9094-d2a3e72dd4c6	323	Access Money	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:32.81434+05:30	2026-10-26 21:04:32.81434+05:30	\N	\N	\N	\N	\N
674db2ef-2036-4c08-b6e9-a1203e5f5b04	302	Eartholeum	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:32.817338+05:30	2026-10-26 21:04:32.817338+05:30	\N	\N	\N	\N	\N
3a041176-61f3-4212-9b2e-6cc1edf76264	324	Hedonmark	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:32.82034+05:30	2026-10-26 21:04:32.82034+05:30	\N	\N	\N	\N	\N
d8012eef-350b-4a4b-bfb0-e675c2b7f7d8	325	MoneyBox	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:32.824339+05:30	2026-10-26 21:04:32.824339+05:30	\N	\N	\N	\N	\N
a91a8049-60a0-469e-850a-1b35480cdc85	301	JAIZ Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:32.828343+05:30	2026-10-26 21:04:32.828343+05:30	\N	\N	\N	\N	\N
7e10fb41-b368-4ef6-8181-9784214b7a82	050	Ecobank Plc	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:32.83134+05:30	2026-10-26 21:04:32.83234+05:30	\N	\N	\N	\N	\N
e704c68e-fc01-405e-9e6c-94c9f7582f38	307	EcoMobile	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:32.835341+05:30	2026-10-26 21:04:32.835341+05:30	\N	\N	\N	\N	\N
e1f681d8-d0eb-4e4f-9fee-0916eabc2465	318	Fidelity Mobile	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:32.839341+05:30	2026-10-26 21:04:32.839341+05:30	\N	\N	\N	\N	\N
615bb63b-a405-4cad-a3ea-650d2e15a539	319	TeasyMobile	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:32.847341+05:30	2026-10-26 21:04:32.847341+05:30	\N	\N	\N	\N	\N
e8e1dc2a-60a0-43e4-a5f2-740e3fc85417	999	NIP Virtual Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:32.85034+05:30	2026-10-26 21:04:32.85034+05:30	\N	\N	\N	\N	\N
dff2fe4b-0633-4961-90cf-ee4f7d209d8c	320	VTNetworks	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:32.853339+05:30	2026-10-26 21:04:32.853339+05:30	\N	\N	\N	\N	\N
c947277c-1324-4640-b390-c055ae30c2f1	221	Stanbic IBTC Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:32.85734+05:30	2026-10-26 21:04:32.85734+05:30	\N	\N	\N	\N	\N
1c205aee-f174-458b-8e91-db73bd6f4244	501	Fortis Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:32.861341+05:30	2026-10-26 21:04:32.861341+05:30	\N	\N	\N	\N	\N
d8f8e1ff-cc7f-486c-a6aa-ededd1645488	329	PayAttitude Online	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:32.86534+05:30	2026-10-26 21:04:32.86534+05:30	\N	\N	\N	\N	\N
309a44a4-735f-4b4f-8035-a43351724440	322	ZenithMobile	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:32.868341+05:30	2026-10-26 21:04:32.868341+05:30	\N	\N	\N	\N	\N
b838f7c7-78ba-4a2d-b4d6-8ecffa3e4289	303	ChamsMobile	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:32.872339+05:30	2026-10-26 21:04:32.872339+05:30	\N	\N	\N	\N	\N
abfe7e10-e70c-44cf-a21c-50100a0fd437	403	SafeTrust Mortgage Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:32.876344+05:30	2026-10-26 21:04:32.876344+05:30	\N	\N	\N	\N	\N
50e74be9-e4ba-459a-880f-700aa600c46f	551	Covenant Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:32.88134+05:30	2026-10-26 21:04:32.88134+05:30	\N	\N	\N	\N	\N
c1b0dc4a-862b-4be8-9437-aa941601d2eb	415	Imperial Homes Mortgage Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:32.885341+05:30	2026-10-26 21:04:32.885341+05:30	\N	\N	\N	\N	\N
83fb7552-a464-42d5-a1f6-bd57e7105b0e	552	NPF MicroFinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:32.888339+05:30	2026-10-26 21:04:32.888339+05:30	\N	\N	\N	\N	\N
fa81e771-dbc4-4eb1-8c1f-d8d935ac5090	526	Parralex	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:32.896339+05:30	2026-10-26 21:04:32.896339+05:30	\N	\N	\N	\N	\N
94bbacd5-42f3-4d1c-bc4c-e595dc56cdd9	035	Wema Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:32.90134+05:30	2026-10-26 21:04:32.90134+05:30	\N	\N	\N	\N	\N
acbf9bcb-478d-44eb-be89-e478aafd8ecc	084	Enterprise Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:32.90534+05:30	2026-10-26 21:04:32.90534+05:30	\N	\N	\N	\N	\N
3c515304-67ce-4448-a746-791f3028f5f7	063	Diamond Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:32.908339+05:30	2026-10-26 21:04:32.908339+05:30	\N	\N	\N	\N	\N
d64b9299-75fc-4375-9595-99e98c6283e8	305	Paycom	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:32.913339+05:30	2026-10-26 21:04:32.913339+05:30	\N	\N	\N	\N	\N
32e8fe49-39f5-40d9-9072-4ad40e43f933	100	SunTrust Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:32.91734+05:30	2026-10-26 21:04:32.91734+05:30	\N	\N	\N	\N	\N
36790501-1250-41a6-b926-674d51cfffb7	317	Cellulant	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:32.919348+05:30	2026-10-26 21:04:32.919348+05:30	\N	\N	\N	\N	\N
91663226-cd77-4981-887c-d04967d4125f	401	ASO Savings and & Loans	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:32.922341+05:30	2026-10-26 21:04:32.922341+05:30	\N	\N	\N	\N	\N
fc5d35b9-c0ae-4993-8c7f-47b37ab79a69	030	Heritage	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:32.925339+05:30	2026-10-26 21:04:32.925339+05:30	\N	\N	\N	\N	\N
c3dbd340-9153-4cc2-a157-4d7d14da3d3c	402	Jubilee Life Mortgage Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:32.929353+05:30	2026-10-26 21:04:32.929353+05:30	\N	\N	\N	\N	\N
3ea6b6b7-c22f-4dcc-b693-415aec8269c2	058	GTBank Plc	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:32.93334+05:30	2026-10-26 21:04:32.93334+05:30	\N	\N	\N	\N	\N
f70b3fa9-5783-4ce5-9831-7baf1612cad2	032	Union Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:32.93734+05:30	2026-10-26 21:04:32.93734+05:30	\N	\N	\N	\N	\N
fae2a305-79a7-4da6-9c11-729e7e882c39	232	Sterling Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:32.940339+05:30	2026-10-26 21:04:32.940339+05:30	\N	\N	\N	\N	\N
08472a0f-591d-451e-bd90-920bc0aedf9f	076	Polaris Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:32.944359+05:30	2026-10-26 21:04:32.944359+05:30	\N	\N	\N	\N	\N
97fb3e1b-b05b-4008-9c7b-67e9409facc4	082	Keystone Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:32.94734+05:30	2026-10-26 21:04:32.94734+05:30	\N	\N	\N	\N	\N
a88d199c-99a5-4788-83c9-051e10dc33c6	327	Pagatech	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:32.949341+05:30	2026-10-26 21:04:32.949341+05:30	\N	\N	\N	\N	\N
8d1fc4d2-1dbb-48e6-ac3b-babcd789938d	559	Coronation Merchant Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:32.95234+05:30	2026-10-26 21:04:32.95234+05:30	\N	\N	\N	\N	\N
41e3283e-8446-4519-9771-62b4f5eb2f13	601	FSDH	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:32.954339+05:30	2026-10-26 21:04:32.954339+05:30	\N	\N	\N	\N	\N
0948d786-4ebe-4a32-9ecf-64f290318ecb	313	Mkudi	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:32.957339+05:30	2026-10-26 21:04:32.957339+05:30	\N	\N	\N	\N	\N
0ef5f73e-efdf-467f-8728-1997ac3c1cdb	214	First City Monument Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:32.960342+05:30	2026-10-26 21:04:32.960342+05:30	\N	\N	\N	\N	\N
fd271dc6-116d-4843-ad5b-07a301ef8bf3	314	FET	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:32.963339+05:30	2026-10-26 21:04:32.963339+05:30	\N	\N	\N	\N	\N
73e89997-e54a-4f7e-8f95-fb4c8d8bf179	523	Trustbond	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:32.966339+05:30	2026-10-26 21:04:32.966339+05:30	\N	\N	\N	\N	\N
00207fe3-3190-4439-ab39-076ae6e678ac	315	GTMobile	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:32.969348+05:30	2026-10-26 21:04:32.969348+05:30	\N	\N	\N	\N	\N
957b5901-a9a4-4569-bf8f-27830b76bb12	033	United Bank for Africa	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:32.97334+05:30	2026-10-26 21:04:32.97334+05:30	\N	\N	\N	\N	\N
78d1e00c-6429-42b9-a8ef-3520d1310ef3	044	Access Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:32.978341+05:30	2026-10-26 21:04:32.978341+05:30	\N	\N	\N	\N	\N
7a3ee3cc-574a-4984-afe4-7e72544850f0	90115	TCF MFB	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:32.981341+05:30	2026-10-26 21:04:32.981341+05:30	\N	\N	\N	\N	\N
c5824080-b496-4151-b33c-8641dbdb777d	090175	Test bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:32.984352+05:30	2026-10-26 21:04:32.984352+05:30	\N	\N	\N	\N	\N
889419c2-dd15-4694-a52a-231f2f576855	103	Globus Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:32.986337+05:30	2026-10-26 21:04:32.986337+05:30	\N	\N	\N	\N	\N
c09c5f6c-fb9a-47dc-a9cd-99a8d6a6385c	000019	Enterprise Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:32.989346+05:30	2026-10-26 21:04:32.989346+05:30	\N	\N	\N	\N	\N
8d2fd92f-d3fe-4789-8098-3d433723c6ad	000025	Titan Trust Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:32.991337+05:30	2026-10-26 21:04:32.991337+05:30	\N	\N	\N	\N	\N
46a13129-34a9-42bc-81cb-0287bde58f45	000026	Taj Bank Limited	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:32.99534+05:30	2026-10-26 21:04:32.99534+05:30	\N	\N	\N	\N	\N
bde57314-107e-41d5-8846-50430baadc35	000028	Central Bank Of Nigeria	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:32.99834+05:30	2026-10-26 21:04:32.99834+05:30	\N	\N	\N	\N	\N
d8ff71ba-4c0a-47c8-a244-d81fe07c92e2	000029	Lotus Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.001338+05:30	2026-10-26 21:04:33.001338+05:30	\N	\N	\N	\N	\N
3e71c3e1-56d3-4a42-afae-9be4fb4a8152	000030	Parallex Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.003339+05:30	2026-10-26 21:04:33.003339+05:30	\N	\N	\N	\N	\N
4c106ab4-936a-4859-b7a8-0fbf793c652e	000031	PremiumTrust Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.00534+05:30	2026-10-26 21:04:33.00534+05:30	\N	\N	\N	\N	\N
9d792973-b0c0-4fe7-ba9f-8d5f0e02bdfe	000033	ENaira	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.00834+05:30	2026-10-26 21:04:33.00834+05:30	\N	\N	\N	\N	\N
93310c57-3f3c-4668-a67f-09a5b8eee96f	000034	SIGNATURE BANK	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.012338+05:30	2026-10-26 21:04:33.012338+05:30	\N	\N	\N	\N	\N
c08255c9-4068-4a9a-bf56-63e73177113a	000036	Optimus Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.015339+05:30	2026-10-26 21:04:33.015339+05:30	\N	\N	\N	\N	\N
420c847f-f423-4bcb-aab3-3678d82ff132	050001	County Finance Ltd	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.017339+05:30	2026-10-26 21:04:33.017339+05:30	\N	\N	\N	\N	\N
c075b9d8-0e10-41ef-b2d6-c730b9f7e0ad	050002	Fewchore Finance Company Limited	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.02034+05:30	2026-10-26 21:04:33.02034+05:30	\N	\N	\N	\N	\N
86ad353b-8d8e-465a-96f4-0045878caff5	050003	Sagegrey Finance Limited	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.022339+05:30	2026-10-26 21:04:33.022339+05:30	\N	\N	\N	\N	\N
b66a5548-8296-4d63-b0c4-18e9a4587980	050004	Newedge Finance Ltd	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.02534+05:30	2026-10-26 21:04:33.02534+05:30	\N	\N	\N	\N	\N
2334e59a-f510-4f03-9b8e-58fb5b497607	050005	Aaa Finance	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.028338+05:30	2026-10-26 21:04:33.028338+05:30	\N	\N	\N	\N	\N
56be0405-c19c-4f02-856b-555ebc1c932b	050006	Branch International Financial Services	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.031339+05:30	2026-10-26 21:04:33.031339+05:30	\N	\N	\N	\N	\N
e354d389-534c-4d44-9861-c80cf0d5227a	050007	Tekla Finance Ltd	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.034349+05:30	2026-10-26 21:04:33.034349+05:30	\N	\N	\N	\N	\N
b9506eb1-939a-47d8-9976-d496f713c42c	050008	SIMPLE FINANCE LIMITED	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.038339+05:30	2026-10-26 21:04:33.038339+05:30	\N	\N	\N	\N	\N
7c4ef5d2-e49b-4362-bc86-98954acc42d2	050009	FAST CREDIT	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.040339+05:30	2026-10-26 21:04:33.040339+05:30	\N	\N	\N	\N	\N
fbb60f28-5c1f-40a2-9136-f847f12cccee	050010	FUNDQUEST FINANCIAL SERVICES LTD	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.044353+05:30	2026-10-26 21:04:33.044353+05:30	\N	\N	\N	\N	\N
bc6774da-9f0b-4d54-9681-cf5d40c860ce	050012	Enco Finance	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.047341+05:30	2026-10-26 21:04:33.047341+05:30	\N	\N	\N	\N	\N
ff8454c1-00c7-4585-aa86-5d129c3e20d9	050013	Dignity Finance	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.050339+05:30	2026-10-26 21:04:33.050339+05:30	\N	\N	\N	\N	\N
950de5e7-98ce-476c-9059-689d97c9f757	050014	TRINITY FINANCIAL SERVICES LIMITED	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.053338+05:30	2026-10-26 21:04:33.053338+05:30	\N	\N	\N	\N	\N
31a75ba8-18dc-4968-88a9-006eb45c15d0	060001	Coronation Merchant Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.056339+05:30	2026-10-26 21:04:33.057338+05:30	\N	\N	\N	\N	\N
18ad41aa-6eac-477c-93a7-0f9306588979	060002	FBNQUEST Merchant Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.063339+05:30	2026-10-26 21:04:33.063339+05:30	\N	\N	\N	\N	\N
fcee3ae4-213a-4ae5-812f-2a08a41f2555	060003	Nova Merchant Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.066339+05:30	2026-10-26 21:04:33.066339+05:30	\N	\N	\N	\N	\N
aa15b372-3541-401f-8a08-fa8a0dabcbaf	060004	Greenwich Merchant Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.069345+05:30	2026-10-26 21:04:33.069345+05:30	\N	\N	\N	\N	\N
058b040c-dacd-42c6-874f-ba92926ba811	070001	NPF MicroFinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.072343+05:30	2026-10-26 21:04:33.072343+05:30	\N	\N	\N	\N	\N
270efb7b-b914-4c60-9ce0-94a2858c1b2b	070002	Fortis Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.074347+05:30	2026-10-26 21:04:33.074347+05:30	\N	\N	\N	\N	\N
c88145a0-dd23-4d86-a41e-fbaef49e87e3	070006	Covenant Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.07834+05:30	2026-10-26 21:04:33.07834+05:30	\N	\N	\N	\N	\N
eb177777-94c0-43ff-9e39-f69fa58821da	070007	Omoluabi savings and loans	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.08134+05:30	2026-10-26 21:04:33.08134+05:30	\N	\N	\N	\N	\N
009ebd70-6bef-4ddb-8961-10ab1e6ee464	070008	Page Financials	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.084345+05:30	2026-10-26 21:04:33.084345+05:30	\N	\N	\N	\N	\N
8a9fe37f-bcfe-4791-9f6c-8e648b27bc2d	070009	Gateway Mortgage Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.08734+05:30	2026-10-26 21:04:33.08734+05:30	\N	\N	\N	\N	\N
3aaa868e-10da-4d69-98e4-a71b3ba10501	070010	Abbey Mortgage Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.09034+05:30	2026-10-26 21:04:33.09034+05:30	\N	\N	\N	\N	\N
d6fa8478-210a-46f7-ab3d-de581bde0a30	070011	Refuge Mortgage Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.09534+05:30	2026-10-26 21:04:33.09534+05:30	\N	\N	\N	\N	\N
38705c18-1234-4a02-8672-ee07872327ce	070012	Lagos Building Investment Company	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.10034+05:30	2026-10-26 21:04:33.10034+05:30	\N	\N	\N	\N	\N
ed966e88-c695-41a0-920d-dd086caa93b9	070013	Platinum Mortgage Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.103341+05:30	2026-10-26 21:04:33.103341+05:30	\N	\N	\N	\N	\N
0373c226-844b-4c59-8400-5ec3ef02ab6b	070014	First Generation Mortgage Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.105339+05:30	2026-10-26 21:04:33.105339+05:30	\N	\N	\N	\N	\N
b2311b01-7ed0-49cc-bbb1-404166d5b5d9	070015	Brent Mortgage Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.108339+05:30	2026-10-26 21:04:33.108339+05:30	\N	\N	\N	\N	\N
80d54420-5988-4702-974a-21b00b8838b7	070016	Infinity Trust Mortgage Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.11234+05:30	2026-10-26 21:04:33.11234+05:30	\N	\N	\N	\N	\N
23670432-5e30-477c-8418-5e5267dee483	070017	Haggai Mortgage Bank Limited	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.11534+05:30	2026-10-26 21:04:33.11534+05:30	\N	\N	\N	\N	\N
fc2f9cf8-de0a-4af0-85c9-18653086f2a5	070019	Mayfresh Mortgage Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.118339+05:30	2026-10-26 21:04:33.118339+05:30	\N	\N	\N	\N	\N
de4a6029-a3de-43d7-84ab-d8931d682921	070021	Coop Mortgage Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.120339+05:30	2026-10-26 21:04:33.120339+05:30	\N	\N	\N	\N	\N
730242a1-bf9b-424d-b6f9-7d10585bb4bc	070022	Stb Mortgage Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.123341+05:30	2026-10-26 21:04:33.123341+05:30	\N	\N	\N	\N	\N
8b470e27-0697-4745-b2d8-f0eb728fb824	070023	Delta Trust Mortgage Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.12734+05:30	2026-10-26 21:04:33.12734+05:30	\N	\N	\N	\N	\N
6de21756-043d-4353-9fe3-0dba4934d381	070024	Homebase Mortgage	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.130341+05:30	2026-10-26 21:04:33.130341+05:30	\N	\N	\N	\N	\N
de4f9294-0fe3-4074-9b54-1536a68c59de	070025	Akwa Savings & Loans Limited	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.133339+05:30	2026-10-26 21:04:33.133339+05:30	\N	\N	\N	\N	\N
f0045b56-8ab2-47de-adc7-456ca1148c08	070026	Fha Mortgage Bank Ltd	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.136341+05:30	2026-10-26 21:04:33.136341+05:30	\N	\N	\N	\N	\N
c45c91a1-290e-4891-a5b5-41f0caa6d204	080002	Tajwallet	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.139347+05:30	2026-10-26 21:04:33.139347+05:30	\N	\N	\N	\N	\N
42bafd4f-58ce-46fb-a04f-b4c132b0f425	090001	ASOSavings & Loans	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.143352+05:30	2026-10-26 21:04:33.143352+05:30	\N	\N	\N	\N	\N
a83b3ff7-c4c5-4ddd-bdac-e8e2c4bbd04b	090003	Jubilee-Life Mortgage  Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.146341+05:30	2026-10-26 21:04:33.146341+05:30	\N	\N	\N	\N	\N
4124f973-fd1b-4ea8-8f29-38bef729bacc	090004	Parralex Microfinance bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.149352+05:30	2026-10-26 21:04:33.149352+05:30	\N	\N	\N	\N	\N
d88993b5-46d0-4838-9260-7e11158e4114	090005	Trustbond Mortgage Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.15234+05:30	2026-10-26 21:04:33.15234+05:30	\N	\N	\N	\N	\N
dc2312c1-31c5-4730-9a14-eda4a5394b07	090006	SafeTrust 	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.154352+05:30	2026-10-26 21:04:33.154352+05:30	\N	\N	\N	\N	\N
c9f1a363-8811-4e3a-8792-953cdbb61c8c	090097	Ekondo MFB	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.156338+05:30	2026-10-26 21:04:33.156338+05:30	\N	\N	\N	\N	\N
f5206c88-5b1c-4120-a361-ca27d29ff3f7	090107	FBN Mortgages Limited	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.161341+05:30	2026-10-26 21:04:33.161341+05:30	\N	\N	\N	\N	\N
b4b6e031-1dfe-44f8-a346-34b8da3dccab	090108	New Prudential Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.165341+05:30	2026-10-26 21:04:33.165341+05:30	\N	\N	\N	\N	\N
39516273-949d-4dbd-bab5-bf77186907d3	090110	VFD Micro Finance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.168339+05:30	2026-10-26 21:04:33.168339+05:30	\N	\N	\N	\N	\N
0a765c55-6075-4680-9084-18490c493455	090112	Seed Capital Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.170338+05:30	2026-10-26 21:04:33.171341+05:30	\N	\N	\N	\N	\N
c230e0a8-a069-4461-827e-d7052235a2b1	090113	Microvis Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.17334+05:30	2026-10-26 21:04:33.17334+05:30	\N	\N	\N	\N	\N
244fee5f-4e68-4fc3-befb-740a0fc959d2	090114	Empire trust MFB	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.177342+05:30	2026-10-26 21:04:33.177342+05:30	\N	\N	\N	\N	\N
11d0ff18-95ef-4af0-b2d6-628c122ebd27	090115	TCF MFB	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.18034+05:30	2026-10-26 21:04:33.18034+05:30	\N	\N	\N	\N	\N
523af0cd-f380-44b0-826f-d3c629b24412	090116	AMML MFB	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.182338+05:30	2026-10-26 21:04:33.182338+05:30	\N	\N	\N	\N	\N
82fb9ccc-e824-4e81-9933-5b3f702e093d	090117	Boctrust Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.184345+05:30	2026-10-26 21:04:33.184345+05:30	\N	\N	\N	\N	\N
c08d6999-9e6f-4729-a40f-d966974f23fc	090118	IBILE Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.18734+05:30	2026-10-26 21:04:33.18734+05:30	\N	\N	\N	\N	\N
a66c65a3-4dad-4ac7-bfd3-30161bae875b	090119	Ohafia Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.189362+05:30	2026-10-26 21:04:33.189362+05:30	\N	\N	\N	\N	\N
227528bd-46fe-40a2-b518-e57a06aa4ac3	090120	Wetland Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.191339+05:30	2026-10-26 21:04:33.191339+05:30	\N	\N	\N	\N	\N
28369ebb-e9d9-430c-b088-a0b000564964	090121	Hasal Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.195338+05:30	2026-10-26 21:04:33.195338+05:30	\N	\N	\N	\N	\N
924740ac-b39f-450d-b641-112d9b858faf	090122	Gowans Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.198339+05:30	2026-10-26 21:04:33.198339+05:30	\N	\N	\N	\N	\N
a796a6f4-1a6e-41cb-8c3a-adce54125704	090123	Verite Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.200341+05:30	2026-10-26 21:04:33.200341+05:30	\N	\N	\N	\N	\N
59c828b8-1481-4690-a362-aae7ed8ecc06	090124	Xslnce Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.203339+05:30	2026-10-26 21:04:33.203339+05:30	\N	\N	\N	\N	\N
b799942d-5281-42e8-8c8a-c1aae5c2a194	090125	Regent Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.20634+05:30	2026-10-26 21:04:33.20634+05:30	\N	\N	\N	\N	\N
80672b76-9137-41a5-af04-8448b5f748f7	090126	Fidfund Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.210342+05:30	2026-10-26 21:04:33.210342+05:30	\N	\N	\N	\N	\N
5500c91b-a656-4220-a32d-a25de6eb18b9	090127	BC Kash Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.213342+05:30	2026-10-26 21:04:33.213342+05:30	\N	\N	\N	\N	\N
7fa8af99-b6d3-4a37-a4ce-3777b0191c85	090128	Ndiorah Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.21634+05:30	2026-10-26 21:04:33.21634+05:30	\N	\N	\N	\N	\N
c9f49f53-444e-443f-a19e-5cc86f32556e	090129	Money Trust Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.218339+05:30	2026-10-26 21:04:33.218339+05:30	\N	\N	\N	\N	\N
67875c82-067f-49bc-865b-f1f4f768e312	090130	Consumer Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.22134+05:30	2026-10-26 21:04:33.22134+05:30	\N	\N	\N	\N	\N
57231b03-f322-41d5-831f-24fd7ca48927	090131	Allworkers Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.223338+05:30	2026-10-26 21:04:33.223338+05:30	\N	\N	\N	\N	\N
183cc851-fc05-4912-8935-a5d9cfeef3b8	090132	Richway Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.226342+05:30	2026-10-26 21:04:33.226342+05:30	\N	\N	\N	\N	\N
e1415b28-8c6e-40c9-a694-69636fe2793f	090133	 AL-Barakah Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.229351+05:30	2026-10-26 21:04:33.229351+05:30	\N	\N	\N	\N	\N
0741b17f-459e-41c3-81a4-ac2422cded53	090134	Accion Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.23234+05:30	2026-10-26 21:04:33.23234+05:30	\N	\N	\N	\N	\N
64989469-d29d-424d-9ddc-6489e8ecde89	090135	Personal Trust Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.234349+05:30	2026-10-26 21:04:33.234349+05:30	\N	\N	\N	\N	\N
5e177a43-88d4-4c16-ab82-4d7c47957703	090136	Baobab Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.23634+05:30	2026-10-26 21:04:33.23634+05:30	\N	\N	\N	\N	\N
4a864ccc-4ab4-4dcf-b281-8144b5329bb0	090137	PecanTrust Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.23834+05:30	2026-10-26 21:04:33.23834+05:30	\N	\N	\N	\N	\N
c164b49d-4603-4977-b531-4fdf10c49128	090138	Royal Exchange Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.240337+05:30	2026-10-26 21:04:33.240337+05:30	\N	\N	\N	\N	\N
2ccd7f40-45c8-432c-bd44-c413ff643155	090139	Visa Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.244392+05:30	2026-10-26 21:04:33.244392+05:30	\N	\N	\N	\N	\N
b5934243-3564-42f4-a345-7e085efc5c6a	090140	Sagamu Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.24834+05:30	2026-10-26 21:04:33.24834+05:30	\N	\N	\N	\N	\N
17d0a582-3d6d-4b58-9cb0-feeccdaab797	090141	Chikum Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.250338+05:30	2026-10-26 21:04:33.250338+05:30	\N	\N	\N	\N	\N
919cf347-6cbe-47c6-9d1f-0e3ddf24fe04	090142	Yes Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.252339+05:30	2026-10-26 21:04:33.252339+05:30	\N	\N	\N	\N	\N
95a6bf04-fd96-446a-83ca-adb9a567d250	090143	Apeks Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.255339+05:30	2026-10-26 21:04:33.255339+05:30	\N	\N	\N	\N	\N
ee804d0d-68d0-4e54-89e4-928bdb38a437	090144	CIT Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.259343+05:30	2026-10-26 21:04:33.259343+05:30	\N	\N	\N	\N	\N
dd6f78d4-236a-4a95-ab08-10846634b57b	090145	Fullrange Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.263342+05:30	2026-10-26 21:04:33.263342+05:30	\N	\N	\N	\N	\N
25d388ce-6b33-4c90-9f4d-947932dfb217	090146	Trident Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.266339+05:30	2026-10-26 21:04:33.266339+05:30	\N	\N	\N	\N	\N
0eaaa4f1-b369-41fb-baae-ca28ace83c60	090147	Hackman Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.268342+05:30	2026-10-26 21:04:33.268342+05:30	\N	\N	\N	\N	\N
a5926567-6f80-40d3-8255-f06b383c4811	090148	Bowen Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.272341+05:30	2026-10-26 21:04:33.272341+05:30	\N	\N	\N	\N	\N
9ab9dc7d-f45e-4289-8e06-0473f6d4d8e8	090149	IRL Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.279354+05:30	2026-10-26 21:04:33.279354+05:30	\N	\N	\N	\N	\N
d0422f17-7402-4879-8473-a52869145eac	090150	Virtue Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.281341+05:30	2026-10-26 21:04:33.281341+05:30	\N	\N	\N	\N	\N
b6c2cb3d-e96f-468b-a90c-1319c6ed41a6	090151	Mutual Trust Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.283339+05:30	2026-10-26 21:04:33.283339+05:30	\N	\N	\N	\N	\N
1a0cee3b-497f-4406-baee-324d044fbf31	090152	Nagarta Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.286339+05:30	2026-10-26 21:04:33.286339+05:30	\N	\N	\N	\N	\N
ec2c111a-54af-4dd9-badc-18cc79ab1643	090153	FFS Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.289356+05:30	2026-10-26 21:04:33.289356+05:30	\N	\N	\N	\N	\N
969a0d5f-770e-4fde-a5a0-8c77affad784	090154	CEMCS Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.297341+05:30	2026-10-26 21:04:33.297341+05:30	\N	\N	\N	\N	\N
e67e81ed-a54e-47e9-a9b7-677881094748	090155	La  Fayette Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.30134+05:30	2026-10-26 21:04:33.30134+05:30	\N	\N	\N	\N	\N
bc32875b-9c9e-4702-9893-e89e2dc6f138	090156	e-Barcs Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.304354+05:30	2026-10-26 21:04:33.304354+05:30	\N	\N	\N	\N	\N
3167e1c7-178d-42f4-9f3c-dc9faeef87ea	090157	Infinity Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.306339+05:30	2026-10-26 21:04:33.306339+05:30	\N	\N	\N	\N	\N
abde6845-e4af-44d6-8b37-5c791bee2dfe	090158	Futo Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.310341+05:30	2026-10-26 21:04:33.310341+05:30	\N	\N	\N	\N	\N
a4f002d4-4c88-465e-874e-e868f86022dc	090159	Credit Afrique Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.31634+05:30	2026-10-26 21:04:33.31634+05:30	\N	\N	\N	\N	\N
348506b9-7146-4dd6-be51-8c1472b097cf	090160	Addosser Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.319356+05:30	2026-10-26 21:04:33.319356+05:30	\N	\N	\N	\N	\N
aae1ddf4-c3ea-493a-a12c-0a79ee7ef035	090161	Okpoga Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.321339+05:30	2026-10-26 21:04:33.321339+05:30	\N	\N	\N	\N	\N
70c120ca-8532-4c33-9884-89cc0b2ed83c	090162	Stanford Microfinance Bak	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.323338+05:30	2026-10-26 21:04:33.323338+05:30	\N	\N	\N	\N	\N
c49269af-106b-42ad-b94b-b1d4752fd0cb	090163	First Multiple Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.326347+05:30	2026-10-26 21:04:33.326347+05:30	\N	\N	\N	\N	\N
5c01824a-2f96-41f4-9c20-2539be1fc76e	090164	First Royal Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.330339+05:30	2026-10-26 21:04:33.330339+05:30	\N	\N	\N	\N	\N
dea480da-89ca-4e66-a97a-86a86dff502f	090165	Petra Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.33334+05:30	2026-10-26 21:04:33.33334+05:30	\N	\N	\N	\N	\N
e6d69950-a228-4185-8f8d-2d8db5b0d1b3	090166	Eso-E Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.33534+05:30	2026-10-26 21:04:33.33534+05:30	\N	\N	\N	\N	\N
1f10be99-466f-471f-8681-74ba7234b9cf	090167	Daylight Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.338338+05:30	2026-10-26 21:04:33.338338+05:30	\N	\N	\N	\N	\N
0ef0e034-a929-4afd-b5e3-5bd20d5404cf	090168	Gashua Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.340339+05:30	2026-10-26 21:04:33.340339+05:30	\N	\N	\N	\N	\N
9d994e7f-f34f-4608-b594-2da5da0d85de	090169	Alpha Kapital Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.34234+05:30	2026-10-26 21:04:33.34234+05:30	\N	\N	\N	\N	\N
2e0986c3-5128-44de-b798-84789158211f	090170	Rahama Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.345341+05:30	2026-10-26 21:04:33.345341+05:30	\N	\N	\N	\N	\N
7b9b4697-8dc9-47c6-91d3-e7fc2b3ff5dc	090171	Mainstreet Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.348339+05:30	2026-10-26 21:04:33.348339+05:30	\N	\N	\N	\N	\N
95f918ff-747d-452c-85fe-bc36f7c3845f	090172	Astrapolaris Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.350339+05:30	2026-10-26 21:04:33.350339+05:30	\N	\N	\N	\N	\N
d58c1889-236e-4b44-8273-2b32765309d3	090173	Reliance Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.35234+05:30	2026-10-26 21:04:33.35234+05:30	\N	\N	\N	\N	\N
a19241f2-7862-45d4-9252-0c37b9188376	090174	Malachy Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.35435+05:30	2026-10-26 21:04:33.35435+05:30	\N	\N	\N	\N	\N
e4c65d10-98be-4e11-81b8-3628d73f4c44	090176	Bosak Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.356337+05:30	2026-10-26 21:04:33.356337+05:30	\N	\N	\N	\N	\N
5458cfea-c639-4e0e-8b69-b1c187990aea	090177	Lapo Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.358339+05:30	2026-10-26 21:04:33.358339+05:30	\N	\N	\N	\N	\N
a5f58723-ffa5-4bf9-9631-2af762727c77	090178	GreenBank Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.362338+05:30	2026-10-26 21:04:33.362338+05:30	\N	\N	\N	\N	\N
9926bbd2-b084-4b80-9d60-429cbdec1e48	090179	FAST Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.365339+05:30	2026-10-26 21:04:33.365339+05:30	\N	\N	\N	\N	\N
9382c220-4428-4af5-abf0-477d88a4b364	090180	AMJU Unique Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.367339+05:30	2026-10-26 21:04:33.367339+05:30	\N	\N	\N	\N	\N
af32fc3c-b953-4317-af41-4213263a3a18	090181	Balogun Fulani  Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.369349+05:30	2026-10-26 21:04:33.369349+05:30	\N	\N	\N	\N	\N
7d1f20d5-0553-4863-975b-b2a8006efc65	090182	Standard Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.371338+05:30	2026-10-26 21:04:33.371338+05:30	\N	\N	\N	\N	\N
3a5c8522-2490-4353-a1bc-0232db43df59	090186	Girei Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.373339+05:30	2026-10-26 21:04:33.373339+05:30	\N	\N	\N	\N	\N
d70ca15d-28bf-4f39-875b-aeb21771eaaf	090188	Baines Credit Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.375339+05:30	2026-10-26 21:04:33.375339+05:30	\N	\N	\N	\N	\N
66ebf7e8-7c6a-4095-bc29-a93460f1caba	090189	Esan Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.37834+05:30	2026-10-26 21:04:33.37834+05:30	\N	\N	\N	\N	\N
537493e2-904a-4fae-b461-e2e8be4cc7ff	090190	Mutual Benefits Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.38034+05:30	2026-10-26 21:04:33.38034+05:30	\N	\N	\N	\N	\N
135ceb32-3a80-4977-97e6-91e447168bc5	090191	KCMB Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.38234+05:30	2026-10-26 21:04:33.38234+05:30	\N	\N	\N	\N	\N
62143fa2-1b85-4500-a2df-7ef4a2ce99c8	090192	Midland Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.384348+05:30	2026-10-26 21:04:33.384348+05:30	\N	\N	\N	\N	\N
9105b115-88b7-411a-a140-50b82a870ac4	090193	Unical Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.387339+05:30	2026-10-26 21:04:33.387339+05:30	\N	\N	\N	\N	\N
a266871d-8a40-494e-96e5-b77b3012f96e	090194	NIRSAL Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.389345+05:30	2026-10-26 21:04:33.389345+05:30	\N	\N	\N	\N	\N
9d5a2880-79f5-417b-8a1c-9f5772fffee7	090195	Grooming Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.391338+05:30	2026-10-26 21:04:33.391338+05:30	\N	\N	\N	\N	\N
34d12f31-596e-40c4-9156-4a223c11f90c	090196	Pennywise Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.394396+05:30	2026-10-26 21:04:33.394396+05:30	\N	\N	\N	\N	\N
0e9b9532-f29c-445a-9d2c-b832d77c4eec	090197	ABU Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.397339+05:30	2026-10-26 21:04:33.397339+05:30	\N	\N	\N	\N	\N
0a885d1f-95f3-4ba0-b59d-44071d4f911b	090198	RenMoney Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.39935+05:30	2026-10-26 21:04:33.39935+05:30	\N	\N	\N	\N	\N
c4efaa74-2ade-4828-948e-f80251397b87	090201	Xpress Payments	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.401338+05:30	2026-10-26 21:04:33.401338+05:30	\N	\N	\N	\N	\N
b4a9f074-0599-42e6-ae0c-885967ee1e14	090202	Accelerex Network	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.403338+05:30	2026-10-26 21:04:33.403338+05:30	\N	\N	\N	\N	\N
bbeb69f1-4d18-49e3-a5cd-3779b7957938	090205	New Dawn Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.405338+05:30	2026-10-26 21:04:33.405338+05:30	\N	\N	\N	\N	\N
344ce8fd-a734-40ed-adb0-7eda9a2ea6be	090211	Itex Integrated Services Limited	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.407338+05:30	2026-10-26 21:04:33.407338+05:30	\N	\N	\N	\N	\N
9d2399f9-4959-45c5-9552-24466f8f4527	090251	UNN MFB	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.41134+05:30	2026-10-26 21:04:33.41134+05:30	\N	\N	\N	\N	\N
f21c9ed5-a2f9-4da2-b338-a9907bf31ac0	090252	Yobe Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.413339+05:30	2026-10-26 21:04:33.413339+05:30	\N	\N	\N	\N	\N
dd90cbd0-c590-4660-b9e4-b138dd0c279b	090254	Coalcamp Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.415339+05:30	2026-10-26 21:04:33.415339+05:30	\N	\N	\N	\N	\N
dd824af1-ab7e-4360-86d9-5bb71d176195	090258	Imo State Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.417339+05:30	2026-10-26 21:04:33.417339+05:30	\N	\N	\N	\N	\N
fd3b298f-04be-4ec1-8ffc-000363aa2232	090259	Alekun Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.42034+05:30	2026-10-26 21:04:33.42034+05:30	\N	\N	\N	\N	\N
27ea675f-a88f-41c7-b985-bd7737b45dc5	090260	Above Only Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.42234+05:30	2026-10-26 21:04:33.42234+05:30	\N	\N	\N	\N	\N
8221c325-ce69-43e8-ae1e-1a93104d2b93	090261	Quickfund Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.424356+05:30	2026-10-26 21:04:33.424356+05:30	\N	\N	\N	\N	\N
28a62e81-f048-4637-b11b-55f8be945fb0	090262	Stellas Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.429354+05:30	2026-10-26 21:04:33.429354+05:30	\N	\N	\N	\N	\N
7643d629-5df1-4c58-9c54-08df6d6e273c	090263	Navy Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.432339+05:30	2026-10-26 21:04:33.432339+05:30	\N	\N	\N	\N	\N
95e52089-2047-4b41-a2d6-d87c0f5b410d	090264	Auchi Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.436341+05:30	2026-10-26 21:04:33.436341+05:30	\N	\N	\N	\N	\N
0dbd5f31-4932-4be8-9df1-b4105f5efbdd	090265	Lovonus Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.438339+05:30	2026-10-26 21:04:33.438339+05:30	\N	\N	\N	\N	\N
6b4ff8a8-e101-490f-b01d-28f2ebc9045a	090266	Uniben Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.44134+05:30	2026-10-26 21:04:33.44134+05:30	\N	\N	\N	\N	\N
d509afc8-610b-4ff5-94f0-05961f4df25d	090267	Kuda	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.445343+05:30	2026-10-26 21:04:33.445343+05:30	\N	\N	\N	\N	\N
4c5bff83-b0f2-4281-8670-ac8439ed50d1	090268	Adeyemi College Staff Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.447342+05:30	2026-10-26 21:04:33.447342+05:30	\N	\N	\N	\N	\N
83369c16-002c-42c4-9182-e9919b29de65	090269	Greenville Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.45034+05:30	2026-10-26 21:04:33.45034+05:30	\N	\N	\N	\N	\N
61f94518-6355-43b2-aef0-d9f8ddd17d07	090270	AB Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.452339+05:30	2026-10-26 21:04:33.452339+05:30	\N	\N	\N	\N	\N
f57a1121-5e00-438f-a25f-b60ecbc58335	090271	Lavender Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.454349+05:30	2026-10-26 21:04:33.454349+05:30	\N	\N	\N	\N	\N
771afe70-148d-41f7-a153-283678458478	090272	Olabisi Onabanjo University Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.457339+05:30	2026-10-26 21:04:33.457339+05:30	\N	\N	\N	\N	\N
46e52557-cefb-43c7-b949-478251916026	090273	Emeralds Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.459347+05:30	2026-10-26 21:04:33.459347+05:30	\N	\N	\N	\N	\N
49472e17-d174-47fa-bcd2-dd3f28c2037e	090274	Prestige Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.46234+05:30	2026-10-26 21:04:33.46234+05:30	\N	\N	\N	\N	\N
0ea556b9-f914-4969-a453-3b8e34a919a0	090275	Meridian Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.464352+05:30	2026-10-26 21:04:33.464352+05:30	\N	\N	\N	\N	\N
128ea9bc-9b5a-4715-846b-c1799b4757de	090276	Trustfund Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.46634+05:30	2026-10-26 21:04:33.46634+05:30	\N	\N	\N	\N	\N
743fb858-de18-47a5-8541-dcdb452d023d	090277	Al-Hayat Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.468338+05:30	2026-10-26 21:04:33.468338+05:30	\N	\N	\N	\N	\N
b5a58e6f-cae5-4d2e-93ab-240da85fc8b2	090278	Glory Microfinance Bank 	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.470339+05:30	2026-10-26 21:04:33.470339+05:30	\N	\N	\N	\N	\N
4d138731-db4d-4027-93c4-68990e0ac430	090279	Ikire Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.47234+05:30	2026-10-26 21:04:33.47234+05:30	\N	\N	\N	\N	\N
db9a551b-daad-4e69-ad94-d5a290a84305	090280	Megapraise Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.474349+05:30	2026-10-26 21:04:33.474349+05:30	\N	\N	\N	\N	\N
da01ad78-5483-48cd-aeea-0da31a510384	090281	Mint-Finex MICROFINANCE BANK	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.477341+05:30	2026-10-26 21:04:33.477341+05:30	\N	\N	\N	\N	\N
bf4542d6-c295-4936-ad95-987d2611a2d5	090282	Arise Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.479355+05:30	2026-10-26 21:04:33.479355+05:30	\N	\N	\N	\N	\N
2e837cb3-e9d9-4a76-a10e-280d49b922c6	090283	Thrive Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.482339+05:30	2026-10-26 21:04:33.482339+05:30	\N	\N	\N	\N	\N
1f2949a7-cda5-428b-9bca-e042d2bee77c	090285	First Option Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.485338+05:30	2026-10-26 21:04:33.485338+05:30	\N	\N	\N	\N	\N
220fdc07-5807-453c-b0b0-5c10defa0eb4	090286	Safe Haven MFB	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.487338+05:30	2026-10-26 21:04:33.487338+05:30	\N	\N	\N	\N	\N
4335d273-cfed-4af6-b5b8-14e08fd42490	090287	Assets Matrix Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.489354+05:30	2026-10-26 21:04:33.489354+05:30	\N	\N	\N	\N	\N
a0f20e8a-2e11-4a54-890c-a0a6a29421eb	090289	Pillar Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.49134+05:30	2026-10-26 21:04:33.49134+05:30	\N	\N	\N	\N	\N
44937cd2-2cf7-4e00-8b21-1f06b576a9d0	090290	Fct Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.495342+05:30	2026-10-26 21:04:33.495342+05:30	\N	\N	\N	\N	\N
831e3c64-cd7a-446b-b807-3403520bcda1	090291	Halacredit Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.49734+05:30	2026-10-26 21:04:33.49734+05:30	\N	\N	\N	\N	\N
d9aa58c0-b8d5-4aa6-8f93-1f46bd466783	090292	Afekhafe Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.499357+05:30	2026-10-26 21:04:33.499357+05:30	\N	\N	\N	\N	\N
e91661e6-3d42-46b7-9770-c61c399900a9	090293	Brethren Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.50134+05:30	2026-10-26 21:04:33.50134+05:30	\N	\N	\N	\N	\N
40c5ea8a-fa85-476c-af9e-99f865fed9ff	090294	Eagle Flight Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.503337+05:30	2026-10-26 21:04:33.503337+05:30	\N	\N	\N	\N	\N
b09f5788-2ddd-4259-ad43-25568248eb8d	090295	Omiye Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.505338+05:30	2026-10-26 21:04:33.505338+05:30	\N	\N	\N	\N	\N
258a536c-7bb6-46c6-bce8-1ed5db4d9eed	090296	Polyuwanna Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.508339+05:30	2026-10-26 21:04:33.508339+05:30	\N	\N	\N	\N	\N
77d5ad15-533c-484e-9f92-2f452153ed3b	090297	Alert Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.512339+05:30	2026-10-26 21:04:33.512339+05:30	\N	\N	\N	\N	\N
554a0fa0-d618-48ca-b046-88c41e2d9254	090298	Federalpoly Nasarawamfb	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.514368+05:30	2026-10-26 21:04:33.514368+05:30	\N	\N	\N	\N	\N
db9d1967-4623-43b5-a85f-33e8ca40580c	090299	Kontagora Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.516339+05:30	2026-10-26 21:04:33.516339+05:30	\N	\N	\N	\N	\N
7b75a9b1-f356-4b2a-9d89-460f89eb54af	090302	Sunbeam Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.518339+05:30	2026-10-26 21:04:33.519362+05:30	\N	\N	\N	\N	\N
34bbe83d-8210-4926-adaf-74e7b5777eb4	090303	Purplemoney Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.52034+05:30	2026-10-26 21:04:33.52034+05:30	\N	\N	\N	\N	\N
5c46ee97-d234-4213-ac55-09740214bdff	090304	Evangel Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.522339+05:30	2026-10-26 21:04:33.522339+05:30	\N	\N	\N	\N	\N
b9efc655-cf18-4fdc-a657-a64b50190a25	090305	Sulsap Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.524352+05:30	2026-10-26 21:04:33.524352+05:30	\N	\N	\N	\N	\N
d9f53ce0-ef1d-4b25-981d-4954973c2e67	090307	Aramoko Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.527339+05:30	2026-10-26 21:04:33.527339+05:30	\N	\N	\N	\N	\N
9e2861c2-306c-40b0-b213-4d452c373154	090308	Brightway Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.530339+05:30	2026-10-26 21:04:33.530339+05:30	\N	\N	\N	\N	\N
ab695067-f6bb-468c-86d6-62646b39bfe4	090310	Edfin Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.53234+05:30	2026-10-26 21:04:33.53234+05:30	\N	\N	\N	\N	\N
9932d14b-f7bb-4ced-a1c6-7447483f443d	090315	U And C Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.534351+05:30	2026-10-26 21:04:33.534351+05:30	\N	\N	\N	\N	\N
174fc84f-353d-4b9f-a608-4b2ab9a27a70	090316	Bayero Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.536341+05:30	2026-10-26 21:04:33.536341+05:30	\N	\N	\N	\N	\N
c7b5b74e-7c78-4977-a6be-846a4062788b	090317	PatrickGold Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.539379+05:30	2026-10-26 21:04:33.539379+05:30	\N	\N	\N	\N	\N
3f437866-834d-4492-99fb-36904a387f0d	090318	Federal University Dutse  Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.54234+05:30	2026-10-26 21:04:33.54234+05:30	\N	\N	\N	\N	\N
fe17587d-d574-4d83-86e4-e58131571638	090319	Bonghe Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.546341+05:30	2026-10-26 21:04:33.546341+05:30	\N	\N	\N	\N	\N
07871c27-f998-45f0-bc12-fd91275c9ac1	090320	Kadpoly Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.54834+05:30	2026-10-26 21:04:33.54834+05:30	\N	\N	\N	\N	\N
3cd5b14d-0c80-4b6f-b5c5-31fdf82e1648	090321	Mayfair  Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.554347+05:30	2026-10-26 21:04:33.554347+05:30	\N	\N	\N	\N	\N
903e7125-a3ea-4b4a-bb6e-9e7c45ec3a98	090322	Rephidim Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.561343+05:30	2026-10-26 21:04:33.561343+05:30	\N	\N	\N	\N	\N
1343edc5-d093-46d2-bfc2-0a08512cf100	090323	Mainland Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.563341+05:30	2026-10-26 21:04:33.563341+05:30	\N	\N	\N	\N	\N
ddaea6e5-9577-4a0c-9769-d7fa81e6c76c	090324	Ikenne Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.565339+05:30	2026-10-26 21:04:33.565339+05:30	\N	\N	\N	\N	\N
40dde2ae-62f4-499f-b594-a19ac02f5d17	090325	Sparkle	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.567339+05:30	2026-10-26 21:04:33.567339+05:30	\N	\N	\N	\N	\N
45361ccd-8925-4c1a-9470-c761b7bec42f	090326	Balogun Gambari Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.569349+05:30	2026-10-26 21:04:33.569349+05:30	\N	\N	\N	\N	\N
31d00717-1163-4afa-a65b-b17988145fa4	090327	Trust Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.571338+05:30	2026-10-26 21:04:33.571338+05:30	\N	\N	\N	\N	\N
0f711139-df80-4cde-adca-60ae398103f9	090328	Eyowo MFB	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.573339+05:30	2026-10-26 21:04:33.573339+05:30	\N	\N	\N	\N	\N
06f2d983-cd21-49dc-8c5f-0f757378a64e	090329	Neptune Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.576349+05:30	2026-10-26 21:04:33.576349+05:30	\N	\N	\N	\N	\N
ca8106b4-9bf5-49be-a383-45724fccfeb6	090330	Fame Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.579378+05:30	2026-10-26 21:04:33.579378+05:30	\N	\N	\N	\N	\N
f4278e83-cd47-4837-b2e4-41b981961295	090331	Unaab Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.582339+05:30	2026-10-26 21:04:33.582339+05:30	\N	\N	\N	\N	\N
46f585c4-dbca-4913-bea6-1744e8cee08d	090332	Evergreen Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.584349+05:30	2026-10-26 21:04:33.584349+05:30	\N	\N	\N	\N	\N
77c8579e-8ca0-4dac-b9e6-f0db2800e932	090333	Oche Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.586339+05:30	2026-10-26 21:04:33.586339+05:30	\N	\N	\N	\N	\N
bbc3e417-a91a-4d5f-94e7-f96be52d8a90	090335	Grant MF Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.58834+05:30	2026-10-26 21:04:33.58834+05:30	\N	\N	\N	\N	\N
85218296-4eff-423d-8666-1637dc8a905e	090336	Bipc Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.590338+05:30	2026-10-26 21:04:33.590338+05:30	\N	\N	\N	\N	\N
37cd8f40-9ba7-42d1-bdcb-df8ef251b7a4	090337	Iyeru Okin Microfinance Bank Ltd	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.594376+05:30	2026-10-26 21:04:33.594376+05:30	\N	\N	\N	\N	\N
6ab82208-3c95-46d7-bacb-d2088c10106e	090338	Uniuyo Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.597341+05:30	2026-10-26 21:04:33.597341+05:30	\N	\N	\N	\N	\N
c15c1717-42f7-4c71-9af9-9b293a4f11ed	090340	Stockcorp  Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.598338+05:30	2026-10-26 21:04:33.598338+05:30	\N	\N	\N	\N	\N
b4349613-8308-4773-9584-3a0deda892f8	090341	Unilorin Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.600339+05:30	2026-10-26 21:04:33.600339+05:30	\N	\N	\N	\N	\N
5122badd-213c-42f2-bccf-23751e8fd95c	090343	Citizen Trust Microfinance Bank Ltd	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.60234+05:30	2026-10-26 21:04:33.60234+05:30	\N	\N	\N	\N	\N
3674b4cd-3a8e-4051-b9bd-dbfd60e3a30e	090345	Oau Microfinance Bank Ltd	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.604352+05:30	2026-10-26 21:04:33.604352+05:30	\N	\N	\N	\N	\N
0ae51603-2e2f-4d03-a5fd-f2edf2afdc06	090349	Nasarawa Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.606338+05:30	2026-10-26 21:04:33.606338+05:30	\N	\N	\N	\N	\N
288dcd12-7402-40e3-aa83-0ff687c44d09	090350	Illorin Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.610341+05:30	2026-10-26 21:04:33.610341+05:30	\N	\N	\N	\N	\N
9646da02-d470-4f66-b5fe-dafb4aa05f4b	090352	Jessefield Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.613339+05:30	2026-10-26 21:04:33.613339+05:30	\N	\N	\N	\N	\N
763b1531-8a2e-468e-abe7-8fe9c2d02d65	090353	Isuofia Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.616341+05:30	2026-10-26 21:04:33.616341+05:30	\N	\N	\N	\N	\N
273a1d11-608d-4610-a8d0-1f34dc6cf49d	090360	Cashconnect   Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.619361+05:30	2026-10-26 21:04:33.619361+05:30	\N	\N	\N	\N	\N
2054b574-328e-4726-8d4a-523ac1a17e32	090362	Molusi Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.621339+05:30	2026-10-26 21:04:33.621339+05:30	\N	\N	\N	\N	\N
bb061072-e155-451a-a53e-9a198af3906d	090363	Headway Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.623339+05:30	2026-10-26 21:04:33.623339+05:30	\N	\N	\N	\N	\N
f11144bd-1742-4902-96ff-15b4fcc73395	090364	Nuture Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.630342+05:30	2026-10-26 21:04:33.630342+05:30	\N	\N	\N	\N	\N
097e0bb6-b842-4fed-93db-b50a502574e4	090365	Corestep Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.633339+05:30	2026-10-26 21:04:33.633339+05:30	\N	\N	\N	\N	\N
13fb6973-41a9-459f-9b6d-bad9a22e9ccf	090366	Firmus MFB	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.63634+05:30	2026-10-26 21:04:33.63634+05:30	\N	\N	\N	\N	\N
eb2fa5cd-5f88-4fd2-936d-00486724b3be	090369	Seedvest Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.638339+05:30	2026-10-26 21:04:33.638339+05:30	\N	\N	\N	\N	\N
79d49497-3815-4a6f-a023-6b5d260316f7	090370	Ilasan Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.640339+05:30	2026-10-26 21:04:33.640339+05:30	\N	\N	\N	\N	\N
8afa6da2-ecb6-4957-8cfc-d2eb3839b6a7	090371	Agosasa Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.647341+05:30	2026-10-26 21:04:33.647341+05:30	\N	\N	\N	\N	\N
805d776f-694a-4628-ba62-292741034ae7	090372	Legend Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.649355+05:30	2026-10-26 21:04:33.649355+05:30	\N	\N	\N	\N	\N
310b3024-467a-4893-8600-18fa86c0a084	090373	Tf Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.651339+05:30	2026-10-26 21:04:33.651339+05:30	\N	\N	\N	\N	\N
df19ad8f-86bf-416e-bf1c-de52c68e321f	090374	Coastline Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.65334+05:30	2026-10-26 21:04:33.65334+05:30	\N	\N	\N	\N	\N
03e7c75e-fc23-46fb-967a-278ee44f49cd	090376	Apple  Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.655341+05:30	2026-10-26 21:04:33.655341+05:30	\N	\N	\N	\N	\N
0d13bf9f-d504-4d24-b3ac-8fbba6432218	090377	Isaleoyo Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.657339+05:30	2026-10-26 21:04:33.657339+05:30	\N	\N	\N	\N	\N
984c40fe-da72-4005-bacc-f0ee5c949e0b	090378	New Golden Pastures Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.660342+05:30	2026-10-26 21:04:33.660342+05:30	\N	\N	\N	\N	\N
25b65f69-6346-4742-8037-e1d2cabdb3e7	090379	Peniel Micorfinance Bank Ltd	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.66234+05:30	2026-10-26 21:04:33.66234+05:30	\N	\N	\N	\N	\N
ad7a1204-b28a-46b5-bcce-c07be7a41bfb	090380	Kredi Money Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.664346+05:30	2026-10-26 21:04:33.664346+05:30	\N	\N	\N	\N	\N
d81abf98-dc73-48d0-8d6b-9f7f8d6d82bf	090383	Manny Microfinance bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.666339+05:30	2026-10-26 21:04:33.666339+05:30	\N	\N	\N	\N	\N
74f04e39-b4ed-4d90-98f2-fab51f0e68ae	090385	Gti  Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.668339+05:30	2026-10-26 21:04:33.668339+05:30	\N	\N	\N	\N	\N
b36ab570-deca-44af-9895-b4bebfdb1914	090386	Interland Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.670339+05:30	2026-10-26 21:04:33.670339+05:30	\N	\N	\N	\N	\N
3a230859-e3f4-4acd-8e85-fe8edb17ba85	090389	Ek-Reliable Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.671338+05:30	2026-10-26 21:04:33.671338+05:30	\N	\N	\N	\N	\N
d98d7e14-741f-4bef-9827-9e40c1f63fc7	090390	Parkway Mf Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.673339+05:30	2026-10-26 21:04:33.673339+05:30	\N	\N	\N	\N	\N
4654b9b4-f378-4fcd-bd9b-3a792cbb2761	090391	Davodani  Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.675339+05:30	2026-10-26 21:04:33.675339+05:30	\N	\N	\N	\N	\N
79db32a0-b1bb-43ee-ba06-822fbdd7c06c	090392	Mozfin Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.678342+05:30	2026-10-26 21:04:33.678342+05:30	\N	\N	\N	\N	\N
41513921-b5a5-49e9-bc96-e18351081001	090393	BRIDGEWAY MICROFINANCE BANK	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.680339+05:30	2026-10-26 21:04:33.680339+05:30	\N	\N	\N	\N	\N
cc7782c8-db33-4378-81c3-3e6bb0e482f5	090394	Amac Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.681338+05:30	2026-10-26 21:04:33.682341+05:30	\N	\N	\N	\N	\N
0bb8cd1a-4002-4837-9c25-fc456beb77d0	090395	Borgu Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.683338+05:30	2026-10-26 21:04:33.683338+05:30	\N	\N	\N	\N	\N
e5a7272f-820e-4319-bdfa-22f84b0fee63	090396	Oscotech Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.68534+05:30	2026-10-26 21:04:33.68534+05:30	\N	\N	\N	\N	\N
920f0ed3-5be1-4099-bef3-19599195a16a	090397	Chanelle Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.68734+05:30	2026-10-26 21:04:33.68734+05:30	\N	\N	\N	\N	\N
9888690c-75fa-4807-a116-50c27cf960a6	090398	Federal Polytechnic Nekede Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.689351+05:30	2026-10-26 21:04:33.689351+05:30	\N	\N	\N	\N	\N
b22f4f51-42e5-4533-b129-dcb57bec33e6	090399	Nwannegadi Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.691338+05:30	2026-10-26 21:04:33.691338+05:30	\N	\N	\N	\N	\N
4f1fc3ae-0ba4-41bd-8e78-8288048b751f	090400	Finca Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.694372+05:30	2026-10-26 21:04:33.694372+05:30	\N	\N	\N	\N	\N
cf053e73-e0a7-4f75-bb53-15b08960e8c0	090401	Shepherd Trust Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.696341+05:30	2026-10-26 21:04:33.696341+05:30	\N	\N	\N	\N	\N
7509ef55-fe7f-4843-84d1-2684acadad5c	090402	Peace Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.698338+05:30	2026-10-26 21:04:33.698338+05:30	\N	\N	\N	\N	\N
d88fbf1a-ff2f-4861-a042-17b407bd5a33	090403	Uda Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.70034+05:30	2026-10-26 21:04:33.70034+05:30	\N	\N	\N	\N	\N
ffa343ef-06a7-4e1b-b9ae-cbc1966ce6a6	090404	Olowolagba Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.70234+05:30	2026-10-26 21:04:33.70234+05:30	\N	\N	\N	\N	\N
56618980-2170-45d8-9dcd-ff9913f6b331	090405	Moniepoint Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.704354+05:30	2026-10-26 21:04:33.704354+05:30	\N	\N	\N	\N	\N
b48d13bc-3233-4c4d-b5c0-0e81b9a28cb0	090406	Business Support Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.705338+05:30	2026-10-26 21:04:33.705338+05:30	\N	\N	\N	\N	\N
1e026907-309b-473e-b941-096b73a73e77	090408	Gmb Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.707338+05:30	2026-10-26 21:04:33.707338+05:30	\N	\N	\N	\N	\N
dca90051-296b-479a-aaf0-0d3b4682b6a9	090409	Fcmb Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.710342+05:30	2026-10-26 21:04:33.710342+05:30	\N	\N	\N	\N	\N
23456975-9915-465d-820b-a289ba1b6f37	090410	Maritime Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.712341+05:30	2026-10-26 21:04:33.712341+05:30	\N	\N	\N	\N	\N
c3604e31-8d7f-48f4-9e9d-6a4fa6d4477c	090411	Giginya Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.714349+05:30	2026-10-26 21:04:33.714349+05:30	\N	\N	\N	\N	\N
31605515-e114-4de0-a5eb-9a56e626c32b	090412	Preeminent Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.71634+05:30	2026-10-26 21:04:33.71634+05:30	\N	\N	\N	\N	\N
82b18bb2-6a68-4e1c-b310-cd196c7d1223	090413	Benysta Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.71834+05:30	2026-10-26 21:04:33.71834+05:30	\N	\N	\N	\N	\N
8f3e245d-8c01-4d9c-ba28-203c599927fb	090414	Crutech  Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.720338+05:30	2026-10-26 21:04:33.720338+05:30	\N	\N	\N	\N	\N
0d5d978f-485a-407b-a839-d5f7e4b5a80e	090415	Calabar Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.721337+05:30	2026-10-26 21:04:33.721337+05:30	\N	\N	\N	\N	\N
438a0f3e-8029-4fdf-85b4-baca650a6e07	090416	Chibueze Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.723339+05:30	2026-10-26 21:04:33.723339+05:30	\N	\N	\N	\N	\N
255a5446-7ede-4aeb-b5c9-c496eff0eb17	090417	Imowo Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.725339+05:30	2026-10-26 21:04:33.725339+05:30	\N	\N	\N	\N	\N
3be78453-ef53-4024-a682-473012df9b8d	090418	Highland Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.728341+05:30	2026-10-26 21:04:33.728341+05:30	\N	\N	\N	\N	\N
f231c8ad-2ab5-427d-a494-3aacd9af1f95	090419	Winview Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.730338+05:30	2026-10-26 21:04:33.730338+05:30	\N	\N	\N	\N	\N
855b4e23-ff9e-437c-9073-2a3375e43b9f	090420	Letshego MFB	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.732339+05:30	2026-10-26 21:04:33.732339+05:30	\N	\N	\N	\N	\N
7ebfc932-a0b4-4228-b280-4a2f557477da	090421	Izon Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.734353+05:30	2026-10-26 21:04:33.734353+05:30	\N	\N	\N	\N	\N
d7cc695f-af47-44a9-96af-ae422f30fc8f	090422	Landgold  Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.735337+05:30	2026-10-26 21:04:33.735337+05:30	\N	\N	\N	\N	\N
27f0b047-0097-4660-b43c-d64fbce32d34	090423	MAUTECH Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.737339+05:30	2026-10-26 21:04:33.737339+05:30	\N	\N	\N	\N	\N
af944c93-734c-4d1e-bb68-221ff9d90ff7	090424	Abucoop  Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.739343+05:30	2026-10-26 21:04:33.739343+05:30	\N	\N	\N	\N	\N
440f45ab-478b-47b3-a22f-a5dbc7440053	090425	Banex Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.740338+05:30	2026-10-26 21:04:33.740338+05:30	\N	\N	\N	\N	\N
ffc88474-66eb-4538-b18c-e383d487a772	090426	Tangerine Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.743347+05:30	2026-10-26 21:04:33.743347+05:30	\N	\N	\N	\N	\N
0e6fc600-513b-4699-a5ac-4df74cc53e26	090427	Ebsu Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.746343+05:30	2026-10-26 21:04:33.746343+05:30	\N	\N	\N	\N	\N
b0932e69-bb29-469f-9fb6-b9421cbcc688	090428	Ishie  Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.748339+05:30	2026-10-26 21:04:33.748339+05:30	\N	\N	\N	\N	\N
58cb4019-d4b2-4188-94f7-df18103586ff	090429	Crossriver  Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.750338+05:30	2026-10-26 21:04:33.750338+05:30	\N	\N	\N	\N	\N
90bb590c-0728-47e3-a3a9-5b6fd22c9421	090430	Ilora Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.751339+05:30	2026-10-26 21:04:33.751339+05:30	\N	\N	\N	\N	\N
2e72e9df-1ac0-4aac-8b52-7107f7b0df00	090431	Bluewhales  Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.753339+05:30	2026-10-26 21:04:33.753339+05:30	\N	\N	\N	\N	\N
bd69ed6c-cea7-4a39-aea2-a6c62eedeb53	090432	Memphis Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.755336+05:30	2026-10-26 21:04:33.755336+05:30	\N	\N	\N	\N	\N
e07bbaf3-90ad-433f-b2a3-d37689e04efc	090433	Rigo Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.75734+05:30	2026-10-26 21:04:33.75734+05:30	\N	\N	\N	\N	\N
e55c69f3-f76d-4e47-9567-38b33e355335	090434	Insight Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.760342+05:30	2026-10-26 21:04:33.760342+05:30	\N	\N	\N	\N	\N
9fa99646-b41d-466c-a313-e18fd15f62c5	090435	Links Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.762341+05:30	2026-10-26 21:04:33.762341+05:30	\N	\N	\N	\N	\N
fa1a8ed7-6585-4ed3-9eb1-47ffa6aed1b5	090436	Spectrum Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.764349+05:30	2026-10-26 21:04:33.764349+05:30	\N	\N	\N	\N	\N
4f1490be-3038-4c0e-bf83-ca19833f4a76	090437	Oakland Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.76634+05:30	2026-10-26 21:04:33.76634+05:30	\N	\N	\N	\N	\N
2ca5e548-8abe-48e7-8b39-f3a05848a373	090438	Futminna Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.767337+05:30	2026-10-26 21:04:33.767337+05:30	\N	\N	\N	\N	\N
623a4eaa-25ee-45a9-92f4-022dca034537	090439	Ibeto  Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.769346+05:30	2026-10-26 21:04:33.769346+05:30	\N	\N	\N	\N	\N
e4f02461-87e3-43b1-aea0-1c49ccf5592a	090440	Cherish Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.771339+05:30	2026-10-26 21:04:33.771339+05:30	\N	\N	\N	\N	\N
4d6331cc-c2d7-469a-b1ba-6ccec4d10687	090441	Giwa Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.77334+05:30	2026-10-26 21:04:33.77334+05:30	\N	\N	\N	\N	\N
b653ffe1-e4fd-4d4b-b8c1-9a97d206f0cf	090443	Rima Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.774365+05:30	2026-10-26 21:04:33.774365+05:30	\N	\N	\N	\N	\N
66daf5b6-e8da-4ea4-9528-86d950e42b94	090444	Boi Mf Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.777342+05:30	2026-10-26 21:04:33.777342+05:30	\N	\N	\N	\N	\N
50b5ce32-700f-4adb-9b69-a0ed32203cc9	090445	Capstone Mf Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.780341+05:30	2026-10-26 21:04:33.780341+05:30	\N	\N	\N	\N	\N
a1e533ad-9093-4d47-b6a1-5fa92e5b786b	090446	Support Mf Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.78334+05:30	2026-10-26 21:04:33.78334+05:30	\N	\N	\N	\N	\N
9f03714f-cc11-4818-b25f-71ccebb6f153	090448	Moyofade Mf Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.785341+05:30	2026-10-26 21:04:33.785341+05:30	\N	\N	\N	\N	\N
419ac031-2f69-4df4-98fe-af03a6093baf	090449	Sls  Mf Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.787339+05:30	2026-10-26 21:04:33.787339+05:30	\N	\N	\N	\N	\N
c7fe7a49-1603-4409-a61c-9269804f57b0	090450	Kwasu Mf Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.789346+05:30	2026-10-26 21:04:33.789346+05:30	\N	\N	\N	\N	\N
286651f2-1e9e-46ed-ac13-0fcac1f10df5	090451	Atbu  Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.791339+05:30	2026-10-26 21:04:33.791339+05:30	\N	\N	\N	\N	\N
a6a5c53a-21c6-434d-b9e6-d2fa21f1c32e	090452	Unilag  Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.794377+05:30	2026-10-26 21:04:33.794377+05:30	\N	\N	\N	\N	\N
31fec6dc-d504-41bc-9d42-5190d8ee378c	090453	Uzondu Mf Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.797341+05:30	2026-10-26 21:04:33.797341+05:30	\N	\N	\N	\N	\N
89248580-3875-49b0-a20c-245370a4eca3	090454	Borstal Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.798338+05:30	2026-10-26 21:04:33.798338+05:30	\N	\N	\N	\N	\N
ee17aa34-fa23-4224-b8b7-a8ac5c47e709	090455	MKOBO MICROFINANCE BANK LTD	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.80034+05:30	2026-10-26 21:04:33.80034+05:30	\N	\N	\N	\N	\N
5ea5fc4a-12b5-4f87-a58c-12729fe75f6a	090456	Ospoly Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.802339+05:30	2026-10-26 21:04:33.802339+05:30	\N	\N	\N	\N	\N
7a68389d-6c4d-43b8-b5e6-b3043983ed7c	090459	Nice Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.803338+05:30	2026-10-26 21:04:33.803338+05:30	\N	\N	\N	\N	\N
a81c3d14-07d8-494b-af51-12c4ff8a64b6	090460	Oluyole Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.805339+05:30	2026-10-26 21:04:33.805339+05:30	\N	\N	\N	\N	\N
ebe59c9f-6a38-45bf-bbfa-4d9f81d1d109	090461	Uniibadan Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.811339+05:30	2026-10-26 21:04:33.811339+05:30	\N	\N	\N	\N	\N
6a8b1567-16fd-4110-8816-ea648adf8162	090462	Monarch Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.814356+05:30	2026-10-26 21:04:33.814356+05:30	\N	\N	\N	\N	\N
1668d1d5-94b6-47ec-8e38-4192b12151d9	090463	Rehoboth Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.816341+05:30	2026-10-26 21:04:33.816341+05:30	\N	\N	\N	\N	\N
cd7fe60e-383d-420f-b7b1-8450a4a48928	090464	Unimaid Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.817339+05:30	2026-10-26 21:04:33.81834+05:30	\N	\N	\N	\N	\N
36079b32-52a4-4eb6-9cfc-4e0f3b25c6f7	090465	Maintrust Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.819347+05:30	2026-10-26 21:04:33.819347+05:30	\N	\N	\N	\N	\N
dd74943a-e430-4fc6-8cb1-8d8b9da41917	090466	Yct Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.821337+05:30	2026-10-26 21:04:33.821337+05:30	\N	\N	\N	\N	\N
99c51e6c-e47d-4b7b-8384-23a2d66a3652	090467	Good Neighbours Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.82334+05:30	2026-10-26 21:04:33.82334+05:30	\N	\N	\N	\N	\N
4f348590-ed9d-4b56-b719-b84811485b28	090468	Olofin Owena Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.824346+05:30	2026-10-26 21:04:33.824346+05:30	\N	\N	\N	\N	\N
e3b13074-84be-41f3-9dc0-f42cf7533b53	090469	Aniocha Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.827341+05:30	2026-10-26 21:04:33.827341+05:30	\N	\N	\N	\N	\N
f5a91075-14db-4a88-b59f-6d17242e3e9d	090470	DOT MICROFINANCE BANK	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.830339+05:30	2026-10-26 21:04:33.830339+05:30	\N	\N	\N	\N	\N
eeedcab0-4ec8-40a9-892b-ce5fdd54443d	090471	Oluchukwu Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.831338+05:30	2026-10-26 21:04:33.831338+05:30	\N	\N	\N	\N	\N
abea2974-9fb5-48bf-8255-aa878c7007a1	090472	Caretaker Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.83334+05:30	2026-10-26 21:04:33.83334+05:30	\N	\N	\N	\N	\N
1982d0cb-e9f5-4fc6-bd37-b17c4532c174	090473	Assets Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.835339+05:30	2026-10-26 21:04:33.835339+05:30	\N	\N	\N	\N	\N
73df501f-a641-42b6-8538-bd989f911064	090474	Verdant Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.837339+05:30	2026-10-26 21:04:33.837339+05:30	\N	\N	\N	\N	\N
00397912-45d1-4e84-b980-6eb85619bb47	090475	Giant Stride Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.839349+05:30	2026-10-26 21:04:33.839349+05:30	\N	\N	\N	\N	\N
2764517d-7e1c-4cb0-a7bd-06335d2c80f2	090476	Anchorage Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.84134+05:30	2026-10-26 21:04:33.84134+05:30	\N	\N	\N	\N	\N
d0cc9c89-c469-4d54-ba86-00d8704f750a	090477	Light Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.84834+05:30	2026-10-26 21:04:33.84834+05:30	\N	\N	\N	\N	\N
73c2e0b9-f0c7-40d4-a20f-563f2da6ddda	090478	Avuenegbe Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.851339+05:30	2026-10-26 21:04:33.851339+05:30	\N	\N	\N	\N	\N
f29f02f5-b7da-4ab1-83df-c58bb7665744	090479	First Heritage Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.853342+05:30	2026-10-26 21:04:33.853342+05:30	\N	\N	\N	\N	\N
5baa489a-4d98-45fc-ab80-0938db757954	090480	Cintrust Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.85534+05:30	2026-10-26 21:04:33.85534+05:30	\N	\N	\N	\N	\N
154924b3-05aa-4801-be58-783585104a0e	090481	Prisco  Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.857337+05:30	2026-10-26 21:04:33.857337+05:30	\N	\N	\N	\N	\N
1cf3cc88-1357-4c97-8309-b36aafc92ffe	090482	FEDETH MICROFINANCE BANK	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.860342+05:30	2026-10-26 21:04:33.860342+05:30	\N	\N	\N	\N	\N
423b515f-d978-48bc-af56-5a96911604d1	090483	Ada Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.862339+05:30	2026-10-26 21:04:33.862339+05:30	\N	\N	\N	\N	\N
a24e8501-aa22-4965-9708-a50c8c8c65c0	090484	Garki Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.864345+05:30	2026-10-26 21:04:33.864345+05:30	\N	\N	\N	\N	\N
3a3f27c6-03bd-4b85-beed-5c49bc179390	090485	Safegate Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.866339+05:30	2026-10-26 21:04:33.866339+05:30	\N	\N	\N	\N	\N
8d8af91f-f79a-490c-b5a2-0c8a7bc5d4f5	090486	Fortress Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.868338+05:30	2026-10-26 21:04:33.868338+05:30	\N	\N	\N	\N	\N
c4f28287-22bd-49da-b1a5-ef2744803594	090487	Kingdom College  Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.869344+05:30	2026-10-26 21:04:33.869344+05:30	\N	\N	\N	\N	\N
cd0af41a-7216-49e2-a2aa-db3475e3dcf7	090488	Ibu-Aje Microfinance	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.87134+05:30	2026-10-26 21:04:33.87134+05:30	\N	\N	\N	\N	\N
33800757-5d94-4a92-8fb1-b1fc099d59be	090489	Alvana Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.873338+05:30	2026-10-26 21:04:33.873338+05:30	\N	\N	\N	\N	\N
4e162fd2-8a38-479f-a6c1-55216548dfeb	090490	Chukwunenye  Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.874345+05:30	2026-10-26 21:04:33.874345+05:30	\N	\N	\N	\N	\N
09c3e3b3-2345-4f09-afff-fd7c26bfe672	090491	Nsuk  Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.877341+05:30	2026-10-26 21:04:33.877341+05:30	\N	\N	\N	\N	\N
e5fec106-9710-4929-afa4-3f4746762a52	090492	Oraukwu  Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.879351+05:30	2026-10-26 21:04:33.879351+05:30	\N	\N	\N	\N	\N
9e029605-5a82-4177-813c-58f703223398	090493	Iperu Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.881338+05:30	2026-10-26 21:04:33.881338+05:30	\N	\N	\N	\N	\N
bf41e8a3-3c33-4b89-b040-403855b7f245	090494	Boji Boji Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.882339+05:30	2026-10-26 21:04:33.882339+05:30	\N	\N	\N	\N	\N
ccccf0ac-b822-4f65-be99-af3e18be1947	090495	GOODNEWS MFB	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.884345+05:30	2026-10-26 21:04:33.884345+05:30	\N	\N	\N	\N	\N
3269b6d7-b690-431c-9705-4403ce642a02	090496	Radalpha Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.886339+05:30	2026-10-26 21:04:33.886339+05:30	\N	\N	\N	\N	\N
a3263ee5-1f3b-462a-a9e6-c21c139e832a	090497	Palmcoast Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.887337+05:30	2026-10-26 21:04:33.887337+05:30	\N	\N	\N	\N	\N
ff48e5c6-3599-4bb7-8683-d94c0b287156	090498	Catland Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.889348+05:30	2026-10-26 21:04:33.889348+05:30	\N	\N	\N	\N	\N
e37bbda0-b80e-4f8c-a644-461bdf6bd5d1	090499	Pristine Divitis Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.891338+05:30	2026-10-26 21:04:33.891338+05:30	\N	\N	\N	\N	\N
9dfe1e2a-fae2-4da0-85a7-54277ce57a05	090500	Gwong Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.900339+05:30	2026-10-26 21:04:33.900339+05:30	\N	\N	\N	\N	\N
04ba658f-7db9-410f-a168-cd46c40d4e94	090501	Boromu Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.902338+05:30	2026-10-26 21:04:33.902338+05:30	\N	\N	\N	\N	\N
6d6dce2e-5bd8-4d7b-ba62-9200d9e1d3df	090502	Shalom Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.904347+05:30	2026-10-26 21:04:33.904347+05:30	\N	\N	\N	\N	\N
d28787da-08da-492a-b01f-f491d0671c14	090503	Projects Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.906338+05:30	2026-10-26 21:04:33.906338+05:30	\N	\N	\N	\N	\N
b2cd3acf-414a-42d7-b32f-9b8ea395d7c4	090504	Zikora Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.907338+05:30	2026-10-26 21:04:33.907338+05:30	\N	\N	\N	\N	\N
4ef43535-6869-44d9-ba11-dde1b84ed5b3	090505	Nigeria Prisonsmicrofinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.911342+05:30	2026-10-26 21:04:33.911342+05:30	\N	\N	\N	\N	\N
6947fc6b-8bfb-487c-96c9-b98a627d3dc9	090506	Solid Allianze Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.917341+05:30	2026-10-26 21:04:33.917341+05:30	\N	\N	\N	\N	\N
fdc31d66-ab6d-48a1-9998-2260aee65c25	090507	Fims Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.919353+05:30	2026-10-26 21:04:33.919353+05:30	\N	\N	\N	\N	\N
0430414a-f4a5-4b67-8e69-ef95c38bdae9	090508	Borno Renaissance Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.922339+05:30	2026-10-26 21:04:33.922339+05:30	\N	\N	\N	\N	\N
5b163fa8-4178-4771-8609-92bc85815a71	090509	Capitalmetriq Swift Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.924353+05:30	2026-10-26 21:04:33.924353+05:30	\N	\N	\N	\N	\N
21c6bcbe-bc3b-4e25-a239-90b28ce520f8	090510	Umunnachi Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.932342+05:30	2026-10-26 21:04:33.932342+05:30	\N	\N	\N	\N	\N
0d27e646-eabb-44e3-849b-fc1620d043a9	090511	Cloverleaf  Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.934348+05:30	2026-10-26 21:04:33.934348+05:30	\N	\N	\N	\N	\N
ac620fe6-56aa-46a4-bcae-3dbde08f2a16	090512	Bubayero Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.936339+05:30	2026-10-26 21:04:33.936339+05:30	\N	\N	\N	\N	\N
119afef0-7762-433d-8263-058e727a77c1	090513	Seap Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.937338+05:30	2026-10-26 21:04:33.937338+05:30	\N	\N	\N	\N	\N
62558639-7f1e-44c0-ac94-4a371aa56cc4	090514	Umuchinemere Procredit Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.939352+05:30	2026-10-26 21:04:33.939352+05:30	\N	\N	\N	\N	\N
16fc274d-efa8-48b1-bfdb-0deb7c5e8daa	090515	Rima Growth Pathway Microfinance Bank 	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.940339+05:30	2026-10-26 21:04:33.940339+05:30	\N	\N	\N	\N	\N
e81cfde2-05fe-4a34-9ab9-98627f898b94	090516	Numo Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.94234+05:30	2026-10-26 21:04:33.94234+05:30	\N	\N	\N	\N	\N
7adccc33-6e80-474b-b1a4-5e206607bcc8	090517	Uhuru Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.945343+05:30	2026-10-26 21:04:33.945343+05:30	\N	\N	\N	\N	\N
2b9f7998-4ae2-437b-9ae0-0ba846aed857	090518	Afemai Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.94734+05:30	2026-10-26 21:04:33.94734+05:30	\N	\N	\N	\N	\N
eb35d1c2-2f8c-4688-a80e-6f363baeeaa2	090519	Ibom Fadama Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.948338+05:30	2026-10-26 21:04:33.948338+05:30	\N	\N	\N	\N	\N
36e4e48e-566f-46bd-9328-472eab9452c2	090520	Ic Globalmicrofinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.950339+05:30	2026-10-26 21:04:33.950339+05:30	\N	\N	\N	\N	\N
07a10ec4-bc24-4814-aef9-d686d78b51ad	090521	Foresight Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.951339+05:30	2026-10-26 21:04:33.951339+05:30	\N	\N	\N	\N	\N
e31bb6e9-796e-4d47-9b3f-4babde03828a	090523	Chase Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.95334+05:30	2026-10-26 21:04:33.95334+05:30	\N	\N	\N	\N	\N
1a57a20b-530e-4994-83cc-0cdbf56be291	090524	Solidrock Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.954347+05:30	2026-10-26 21:04:33.954347+05:30	\N	\N	\N	\N	\N
4aadfd16-0c4b-4259-8395-28186212d1c2	090525	Triple A Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.956339+05:30	2026-10-26 21:04:33.956339+05:30	\N	\N	\N	\N	\N
7032d10d-facd-4470-81c0-2b350b3b8275	090526	Crescent Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.957338+05:30	2026-10-26 21:04:33.957338+05:30	\N	\N	\N	\N	\N
bc2f6a23-2c82-4102-9d4e-6bccd02bf8fe	090527	Ojokoro Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.960344+05:30	2026-10-26 21:04:33.960344+05:30	\N	\N	\N	\N	\N
a0c326aa-d9c8-4fbc-90da-55fe4526e1f6	090528	Mgbidi Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.962341+05:30	2026-10-26 21:04:33.962341+05:30	\N	\N	\N	\N	\N
4795d9ea-d5dd-4816-a37d-1a196435ee4c	090529	Ampersand Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.963343+05:30	2026-10-26 21:04:33.963343+05:30	\N	\N	\N	\N	\N
d7ab6df7-4139-4ac0-b577-2d7d38079c83	090530	Confidence Microfinance Bank Ltd	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.965339+05:30	2026-10-26 21:04:33.965339+05:30	\N	\N	\N	\N	\N
86b774e8-3ef3-4e4f-a00e-e260c1d43a87	090531	Aku Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.96734+05:30	2026-10-26 21:04:33.96734+05:30	\N	\N	\N	\N	\N
309a1b2f-5300-48a2-ae19-6fab83ff68c7	090532	Ibolo Micorfinance Bank Ltd	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.968339+05:30	2026-10-26 21:04:33.968339+05:30	\N	\N	\N	\N	\N
c6d1b973-ca82-4ee5-a986-28a199036b9d	090534	Polyibadan Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.97034+05:30	2026-10-26 21:04:33.97034+05:30	\N	\N	\N	\N	\N
9f75e467-e007-400e-9c09-4fbe515176c9	090535	Nkpolu-Ust Microfinance	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.971339+05:30	2026-10-26 21:04:33.971339+05:30	\N	\N	\N	\N	\N
028a71bb-0984-4441-8278-cfe2f7c299c0	090536	Ikoyi-Osun Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.973339+05:30	2026-10-26 21:04:33.973339+05:30	\N	\N	\N	\N	\N
654228d5-40e1-46f5-8ea1-4d16559c6854	090537	Lobrem Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.976353+05:30	2026-10-26 21:04:33.976353+05:30	\N	\N	\N	\N	\N
4844570d-8a9c-4fc0-bcf5-970714184c24	090538	Blue Investments Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.978343+05:30	2026-10-26 21:04:33.978343+05:30	\N	\N	\N	\N	\N
1d32f5a4-2966-4595-ad61-ef260e261cfd	090539	Enrich Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.980342+05:30	2026-10-26 21:04:33.980342+05:30	\N	\N	\N	\N	\N
d2069a0c-81c6-4bab-9c9a-ffca5bc35048	090540	Aztec Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.981339+05:30	2026-10-26 21:04:33.981339+05:30	\N	\N	\N	\N	\N
78efc893-d3eb-4a0b-b064-1c2cba604329	090541	Excellent Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.98334+05:30	2026-10-26 21:04:33.98334+05:30	\N	\N	\N	\N	\N
509b2f51-cbd4-4fef-bf25-deb6ebfcb3fb	090542	Otuo Microfinance Bank Ltd	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.98534+05:30	2026-10-26 21:04:33.98534+05:30	\N	\N	\N	\N	\N
d3208afe-c1ef-4185-b3a3-04e6039f2b20	090543	Iwoama Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.98634+05:30	2026-10-26 21:04:33.98634+05:30	\N	\N	\N	\N	\N
a6e96928-031f-4e8a-b0a2-8ae4bdb697e5	090544	Aspire Microfinance Bank Ltd	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.988338+05:30	2026-10-26 21:04:33.988338+05:30	\N	\N	\N	\N	\N
6221b0fd-103b-4729-85f9-f04a95c0aeb0	090545	Abulesoro Microfinance Bank Ltd	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.990339+05:30	2026-10-26 21:04:33.990339+05:30	\N	\N	\N	\N	\N
630aaa1a-3e28-4ee4-9264-5a399a3ae3d6	090546	Ijebu-Ife Microfinance Bank Ltd	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.992341+05:30	2026-10-26 21:04:33.992341+05:30	\N	\N	\N	\N	\N
b33ad046-ff84-47ea-8745-7ed6a305a845	090547	Rockshield Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.995342+05:30	2026-10-26 21:04:33.995342+05:30	\N	\N	\N	\N	\N
6da72f22-4c4b-4cac-bf7e-b10175880f79	090548	Ally Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.997341+05:30	2026-10-26 21:04:33.997341+05:30	\N	\N	\N	\N	\N
259ab8f4-d411-4d5d-ae54-c5d6caf01f18	090549	Kc Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:33.999352+05:30	2026-10-26 21:04:33.999352+05:30	\N	\N	\N	\N	\N
4a1016c7-59da-422a-805b-e1c8c94d2abe	090550	Green Energy Microfinance Bank Ltd	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.000339+05:30	2026-10-26 21:04:34.000339+05:30	\N	\N	\N	\N	\N
c2f9fd25-ce6d-4945-9c5e-212d4144ad5c	090551	Fairmoney Microfinance Bank Ltd	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.00234+05:30	2026-10-26 21:04:34.00234+05:30	\N	\N	\N	\N	\N
60c07958-463f-46b2-9d86-1fc07d81d096	090552	Ekimogun Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.004353+05:30	2026-10-26 21:04:34.004353+05:30	\N	\N	\N	\N	\N
218b11c3-47cf-43cf-8618-5152f1c6a54f	090553	Consistent Trust Microfinance Bank Ltd	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.005338+05:30	2026-10-26 21:04:34.005338+05:30	\N	\N	\N	\N	\N
d2b039f6-5d38-4da6-936f-e0ccab87bb56	090554	Kayvee Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.007338+05:30	2026-10-26 21:04:34.007338+05:30	\N	\N	\N	\N	\N
3c5ca608-ae8c-4be0-a845-123dbab0f5e5	090555	Bishopgate Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.010342+05:30	2026-10-26 21:04:34.010342+05:30	\N	\N	\N	\N	\N
4f06628f-0846-4fe8-bdc9-f387c2858bf7	090556	Egwafin Microfinance Bank Ltd	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.01234+05:30	2026-10-26 21:04:34.01234+05:30	\N	\N	\N	\N	\N
397a72b0-e248-4dab-b9d6-0e0514fdf412	090557	Lifegate Microfinance Bank Ltd	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.014344+05:30	2026-10-26 21:04:34.014344+05:30	\N	\N	\N	\N	\N
59006dee-9edb-4bae-81e2-c11276133126	090558	Shongom Microfinance Bank Ltd	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.015339+05:30	2026-10-26 21:04:34.016339+05:30	\N	\N	\N	\N	\N
5989a187-8129-4ecb-9f79-12642768af04	090559	Shield Microfinance Bank Ltd	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.017338+05:30	2026-10-26 21:04:34.017338+05:30	\N	\N	\N	\N	\N
d41c5290-9e2e-4930-9de2-e516a56ac6da	090560	TANADI MFB (CRUST)	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.019349+05:30	2026-10-26 21:04:34.019349+05:30	\N	\N	\N	\N	\N
96b303eb-af36-49b0-acdb-033e60004655	090561	Akuchukwu Microfinance Bank Ltd	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.021338+05:30	2026-10-26 21:04:34.021338+05:30	\N	\N	\N	\N	\N
c55bca48-ed3b-402c-827a-89a07a11ec6b	090562	Cedar Microfinance Bank Ltd	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.022338+05:30	2026-10-26 21:04:34.022338+05:30	\N	\N	\N	\N	\N
be0f1f20-72a9-49e5-8357-9a173b79624b	090563	Balera Microfinance Bank Ltd	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.024345+05:30	2026-10-26 21:04:34.024345+05:30	\N	\N	\N	\N	\N
382e052b-b13b-4743-b0c3-ed06f0fd7f55	090564	Supreme Microfinance Bank Ltd	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.027344+05:30	2026-10-26 21:04:34.027344+05:30	\N	\N	\N	\N	\N
095a1414-4b19-4fb0-a63e-158980c254b0	090565	Oke-Aro Oredegbe Microfinance Bank Ltd	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.029366+05:30	2026-10-26 21:04:34.029366+05:30	\N	\N	\N	\N	\N
529b9105-ed12-4eef-bf64-15e4960d5e93	090566	Okuku Microfinance Bank Ltd	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.03134+05:30	2026-10-26 21:04:34.03134+05:30	\N	\N	\N	\N	\N
f7b8a654-6e09-4858-b27a-8b3f09801183	090568	Broadview Microfinance Bank Ltd	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.034348+05:30	2026-10-26 21:04:34.034348+05:30	\N	\N	\N	\N	\N
0dc8d703-bc4c-4980-86fc-78b851fad01b	090569	Qube Microfinance Bank Ltd	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.036339+05:30	2026-10-26 21:04:34.036339+05:30	\N	\N	\N	\N	\N
bebf3148-4c37-405e-bf8e-2f70c7c9ef55	090570	Iyamoye Microfinance Bank Ltd	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.037337+05:30	2026-10-26 21:04:34.037337+05:30	\N	\N	\N	\N	\N
3605c283-0429-4d97-b0d4-b9586325f587	090571	Ilaro Poly Microfinance Bank Ltd	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.039347+05:30	2026-10-26 21:04:34.039347+05:30	\N	\N	\N	\N	\N
a84a21c9-fb74-4ab4-bce4-36ade62928a6	090572	Ewt Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.041338+05:30	2026-10-26 21:04:34.041338+05:30	\N	\N	\N	\N	\N
0b2fa1df-c279-48af-8ab1-f138be5cdd30	090573	Snow Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.043349+05:30	2026-10-26 21:04:34.043349+05:30	\N	\N	\N	\N	\N
089f8149-a871-4bcf-a350-0c325895f611	090574	GOLDMAN MICROFINANCE BANK	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.045339+05:30	2026-10-26 21:04:34.045339+05:30	\N	\N	\N	\N	\N
3195f883-242c-45b7-8214-e5c65e1a3fb6	090575	Firstmidas Microfinance Bank Ltd	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.047339+05:30	2026-10-26 21:04:34.047339+05:30	\N	\N	\N	\N	\N
01a1d079-661f-47d5-ac04-a0c23c375a43	090576	Octopus Microfinance Bank Ltd	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.049347+05:30	2026-10-26 21:04:34.049347+05:30	\N	\N	\N	\N	\N
e269d8bd-8402-4c71-882e-f77d8e1541d9	090578	Iwade Microfinance Bank Ltd	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.051338+05:30	2026-10-26 21:04:34.051338+05:30	\N	\N	\N	\N	\N
a1d0664f-7d0a-4368-ba2d-a353e6978de3	090579	Gbede Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.053339+05:30	2026-10-26 21:04:34.053339+05:30	\N	\N	\N	\N	\N
2e200bfb-57d6-4c9b-a17d-1184d22bee2b	090580	Otech Microfinance Bank Ltd	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.05534+05:30	2026-10-26 21:04:34.05534+05:30	\N	\N	\N	\N	\N
7ff8e5e4-1852-4041-8727-058a58dc5905	090581	BANC CORP MICROFINANCE BANK	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.05834+05:30	2026-10-26 21:04:34.05834+05:30	\N	\N	\N	\N	\N
04256136-d8a1-402d-b3a8-faf10b052379	090583	STATESIDE MFB	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.061341+05:30	2026-10-26 21:04:34.061341+05:30	\N	\N	\N	\N	\N
42078d64-2535-4e27-9624-ba23febcece9	090584	ISLAND MICROFINANCE BANK 	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.063339+05:30	2026-10-26 21:04:34.063339+05:30	\N	\N	\N	\N	\N
dd70511c-54d4-4eab-922b-1d4c1d0f2d43	090586	GOMBE MICROFINANCE BANK LTD	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.06534+05:30	2026-10-26 21:04:34.06534+05:30	\N	\N	\N	\N	\N
bdb3ca0b-81cc-4958-a4d8-3c78216c7bee	090587	Microbiz Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.067338+05:30	2026-10-26 21:04:34.067338+05:30	\N	\N	\N	\N	\N
56742281-22bd-4a6f-8607-4f435d56da31	090588	Orisun MFB	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.068339+05:30	2026-10-26 21:04:34.068339+05:30	\N	\N	\N	\N	\N
39cd10d9-a62e-4de7-a9cf-4154ae03f93d	090589	Mercury MFB	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.070339+05:30	2026-10-26 21:04:34.070339+05:30	\N	\N	\N	\N	\N
21e9cd32-caac-422c-9c13-41f6e65a4017	090590	WAYA MICROFINANCE BANK LTD	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.071339+05:30	2026-10-26 21:04:34.071339+05:30	\N	\N	\N	\N	\N
bf22ed75-068c-43c6-8734-9e9d975cc3df	090591	Gabsyn Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.073341+05:30	2026-10-26 21:04:34.073341+05:30	\N	\N	\N	\N	\N
211f6c81-93a1-41d7-bd28-d96f326d0b2f	090592	KANO POLY MFB	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.076351+05:30	2026-10-26 21:04:34.076351+05:30	\N	\N	\N	\N	\N
cc9a3864-842b-4801-bed2-732ec8503a67	090593	TASUED MICROFINANCE BANK LTD	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.078341+05:30	2026-10-26 21:04:34.078341+05:30	\N	\N	\N	\N	\N
e6e716cc-7642-4770-8199-63852108966b	090598	IBA MFB 	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.080342+05:30	2026-10-26 21:04:34.080342+05:30	\N	\N	\N	\N	\N
15c579d5-3809-470c-b04d-64b7a38dc3a1	090599	Greenacres MFB	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.082341+05:30	2026-10-26 21:04:34.082341+05:30	\N	\N	\N	\N	\N
1e3dcf7c-2f95-413f-bf59-3810ccec444a	090600	AVE MARIA MICROFINANCE BANK LTD	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.083339+05:30	2026-10-26 21:04:34.083339+05:30	\N	\N	\N	\N	\N
e438dfb1-1a28-4849-9faf-b0403b3ba312	090602	KENECHUKWU MICROFINANCE BANK	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.085341+05:30	2026-10-26 21:04:34.085341+05:30	\N	\N	\N	\N	\N
1e43ea6f-d895-4cf3-a3b0-b15fe5c41792	090603 	Macrod MFB	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.086338+05:30	2026-10-26 21:04:34.086338+05:30	\N	\N	\N	\N	\N
775ce30c-b9a8-45c3-8f44-ab62965b2738	090606	KKU Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.088338+05:30	2026-10-26 21:04:34.088338+05:30	\N	\N	\N	\N	\N
2f42c695-2b07-4ed3-b30c-f26d4d25fddd	090608	Akpo Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.090341+05:30	2026-10-26 21:04:34.090341+05:30	\N	\N	\N	\N	\N
82d50167-f309-4184-a691-7c64508d712e	090609	Ummah Microfinance Bank 	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.092343+05:30	2026-10-26 21:04:34.092343+05:30	\N	\N	\N	\N	\N
47271660-591f-4fda-91ef-9f35c9c969d3	090610	AMOYE MICROFINANCE BANK	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.095341+05:30	2026-10-26 21:04:34.095341+05:30	\N	\N	\N	\N	\N
bd9ccc32-4a32-4a27-a4bd-fc201e144c3e	090611	Creditville Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.097342+05:30	2026-10-26 21:04:34.097342+05:30	\N	\N	\N	\N	\N
367c94c5-3877-4bf0-93ec-76a208632f13	090612	Medef Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.099372+05:30	2026-10-26 21:04:34.099372+05:30	\N	\N	\N	\N	\N
cfeef25b-9e78-4c59-8fe3-dc5a25e5a68f	090613	Total Trust Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.10134+05:30	2026-10-26 21:04:34.10134+05:30	\N	\N	\N	\N	\N
82a7bf2d-63f8-4ea4-b7a6-4401dc88d4cd	090614	FLOURISH MFB	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.10334+05:30	2026-10-26 21:04:34.10334+05:30	\N	\N	\N	\N	\N
75da5051-0c3f-4172-84b3-dc2d1ce54e54	090615	Beststar Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.105341+05:30	2026-10-26 21:04:34.105341+05:30	\N	\N	\N	\N	\N
c1503c0a-62e8-4e15-8eb6-29c179cd93cc	090616	RAYYAN Microfinance Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.107341+05:30	2026-10-26 21:04:34.107341+05:30	\N	\N	\N	\N	\N
f39b532d-4ced-419a-b131-41d201da2cbb	090620	Iyin Ekiti MFB	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.11034+05:30	2026-10-26 21:04:34.11034+05:30	\N	\N	\N	\N	\N
2b1e9ddf-d2c3-4960-95b5-7f56a4916511	090621	GIDAUNIYAR ALHERI MICROFINANCE BANK	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.114353+05:30	2026-10-26 21:04:34.114353+05:30	\N	\N	\N	\N	\N
9cdd585f-1dbd-4fc5-9068-ddc3931bedde	090623	Mab Allianz MFB	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.116341+05:30	2026-10-26 21:04:34.116341+05:30	\N	\N	\N	\N	\N
3acd10c5-7f21-44e3-9be4-e1c31c03afc6	100001	FET	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.11834+05:30	2026-10-26 21:04:34.11834+05:30	\N	\N	\N	\N	\N
a343f2b1-f66e-4c90-b250-4ba44573e590	100003	Parkway-ReadyCash	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.120339+05:30	2026-10-26 21:04:34.120339+05:30	\N	\N	\N	\N	\N
0a641a9d-0ce9-4cb5-b28d-9be117fb4b8c	100004	Opay	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.12234+05:30	2026-10-26 21:04:34.12234+05:30	\N	\N	\N	\N	\N
eab752bf-0428-4922-a0a2-594b932e0b70	100005	Cellulant	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.123339+05:30	2026-10-26 21:04:34.123339+05:30	\N	\N	\N	\N	\N
af0547c6-bce9-4233-8ecd-3bee1aa87f54	100006	eTranzact	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.125339+05:30	2026-10-26 21:04:34.125339+05:30	\N	\N	\N	\N	\N
5fb3b06c-c16e-4b61-9969-1938d32d32ba	100007	Stanbic IBTC @ease wallet	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.12734+05:30	2026-10-26 21:04:34.12734+05:30	\N	\N	\N	\N	\N
860adafb-06d6-4095-89b9-f260846565c7	100008	Ecobank Xpress Account	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.129352+05:30	2026-10-26 21:04:34.129352+05:30	\N	\N	\N	\N	\N
87498c72-c347-4ca2-8888-4ff7da58515b	100009	GTMobile	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.131338+05:30	2026-10-26 21:04:34.131338+05:30	\N	\N	\N	\N	\N
3d77387d-b3a2-48ee-bfec-3c3bbd04c258	100010	TeasyMobile	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.132339+05:30	2026-10-26 21:04:34.132339+05:30	\N	\N	\N	\N	\N
b201fd96-ea72-483b-9745-47d746fcfc1c	100011	Mkudi	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.134347+05:30	2026-10-26 21:04:34.134347+05:30	\N	\N	\N	\N	\N
0780377f-7902-4fb4-9310-19edc05853ef	100012	VTNetworks	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.135339+05:30	2026-10-26 21:04:34.135339+05:30	\N	\N	\N	\N	\N
7d522163-6c92-435b-a502-6d459c85b202	100013	AccessMobile	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.136337+05:30	2026-10-26 21:04:34.136337+05:30	\N	\N	\N	\N	\N
d172a2ef-3b3c-4f15-9663-f75cac3b0529	100014	FBNMobile	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.138339+05:30	2026-10-26 21:04:34.138339+05:30	\N	\N	\N	\N	\N
c7dd11d9-26ef-4aa6-9879-f3c69894962b	100015	Kegow	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.139343+05:30	2026-10-26 21:04:34.139343+05:30	\N	\N	\N	\N	\N
b849dfd8-b65f-4598-b1db-d8766fdcb6eb	100016	FortisMobile	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.141339+05:30	2026-10-26 21:04:34.141339+05:30	\N	\N	\N	\N	\N
1e098a9a-598d-41de-acb9-14ab6866867f	100017	Hedonmark	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.143345+05:30	2026-10-26 21:04:34.143345+05:30	\N	\N	\N	\N	\N
e275f86e-39c9-4187-bee9-ca767d06c7ef	100018	ZenithMobile	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.14534+05:30	2026-10-26 21:04:34.14534+05:30	\N	\N	\N	\N	\N
04bafc13-e7a0-4d39-9cc2-55e11d99766f	100019	Fidelity Mobile	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.147337+05:30	2026-10-26 21:04:34.147337+05:30	\N	\N	\N	\N	\N
2c2f1937-8ad2-4afb-9636-51ec94746f06	100020	MoneyBox	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.148338+05:30	2026-10-26 21:04:34.148338+05:30	\N	\N	\N	\N	\N
026e13ff-f5c2-4bfd-8493-db6ab5d6bc5d	100021	Eartholeum	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.150338+05:30	2026-10-26 21:04:34.150338+05:30	\N	\N	\N	\N	\N
9077cb4c-843d-4733-9f8a-a700d8a5abff	100022	GoMoney	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.151337+05:30	2026-10-26 21:04:34.151337+05:30	\N	\N	\N	\N	\N
f35b8088-899e-4caa-a102-06a46da43154	100023	TagPay	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.15334+05:30	2026-10-26 21:04:34.15334+05:30	\N	\N	\N	\N	\N
56a02a2b-af06-4cfe-ae89-ff464119f3ed	100024	Imperial Homes Mortgage Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.154348+05:30	2026-10-26 21:04:34.154348+05:30	\N	\N	\N	\N	\N
64ad7c36-f098-422f-923e-5456bc789243	100025	Zinternet Nigera Limited	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.155338+05:30	2026-10-26 21:04:34.155338+05:30	\N	\N	\N	\N	\N
227147b8-b129-4c01-b5ea-1a4af6e947fb	100026	One Finance	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.157338+05:30	2026-10-26 21:04:34.157338+05:30	\N	\N	\N	\N	\N
1990ee51-c037-4d99-a8ac-127a2dfbe36d	100027	Intellifin	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.160341+05:30	2026-10-26 21:04:34.160341+05:30	\N	\N	\N	\N	\N
0f599b1d-97ab-4530-930e-c8680ed17ccd	100028	AG Mortgage Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.162338+05:30	2026-10-26 21:04:34.163339+05:30	\N	\N	\N	\N	\N
1b25bfb9-88e6-4017-ab34-b3b31bfcb696	100029	Innovectives Kesh	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.16534+05:30	2026-10-26 21:04:34.16534+05:30	\N	\N	\N	\N	\N
e8a8f22b-c8cc-4d28-84e8-618f72abffeb	100030	EcoMobile	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.16834+05:30	2026-10-26 21:04:34.16834+05:30	\N	\N	\N	\N	\N
855d592a-eeb0-4b49-8a18-a8a5f9e6f53a	100031	FCMB Easy Account	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.170341+05:30	2026-10-26 21:04:34.170341+05:30	\N	\N	\N	\N	\N
e9d65374-33b9-494f-8622-c749b4e59422	100032	Contec Global Infotech Limited (NowNow)	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.172343+05:30	2026-10-26 21:04:34.172343+05:30	\N	\N	\N	\N	\N
9bdce48a-bbfe-493e-a65a-26b76cabe3b4	100033	PALMPAY	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.174359+05:30	2026-10-26 21:04:34.174359+05:30	\N	\N	\N	\N	\N
67cee403-42fd-4bf6-b066-289fbb71fdf3	100034	Zwallet	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.176349+05:30	2026-10-26 21:04:34.176349+05:30	\N	\N	\N	\N	\N
b4e2b24e-c74e-48fc-a886-3ddce234d067	100035	M36	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.17834+05:30	2026-10-26 21:04:34.17834+05:30	\N	\N	\N	\N	\N
80ed6e90-f82c-44c8-a34a-73097abb2828	100036	Kegow(Chamsmobile)	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.180339+05:30	2026-10-26 21:04:34.180339+05:30	\N	\N	\N	\N	\N
e59faa49-b63d-42f2-bd74-b129e43ec3c8	100039	Titan-Paystack	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.18234+05:30	2026-10-26 21:04:34.18234+05:30	\N	\N	\N	\N	\N
709d6e25-56ac-4668-a971-4501ddc90b42	100052	Beta-Access Yello	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.183338+05:30	2026-10-26 21:04:34.183338+05:30	\N	\N	\N	\N	\N
54ef1a90-7fdc-422f-8366-220913021d61	101	ProvidusBank PLC	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.18534+05:30	2026-10-26 21:04:34.18534+05:30	\N	\N	\N	\N	\N
9e373f11-3e04-42cc-95ab-34a8a421b0ef	110001	PayAttitude Online	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.186339+05:30	2026-10-26 21:04:34.186339+05:30	\N	\N	\N	\N	\N
edcd4cfc-1aab-4b4f-a559-bcef6142e349	110002	Flutterwave Technology Solutions Limited	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.187338+05:30	2026-10-26 21:04:34.187338+05:30	\N	\N	\N	\N	\N
7ab74e3a-8da0-40f5-904d-9b2e7638c963	110003	Interswitch Limited	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.189348+05:30	2026-10-26 21:04:34.189348+05:30	\N	\N	\N	\N	\N
847bd5f7-7758-47df-bad0-60ac80e65f8d	110004	First Apple Limited	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.190337+05:30	2026-10-26 21:04:34.190337+05:30	\N	\N	\N	\N	\N
25dbbdec-0548-4864-9941-5e51f2289038	110005	3Line Card Management Limited	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.192341+05:30	2026-10-26 21:04:34.192341+05:30	\N	\N	\N	\N	\N
fc407b9b-40ef-4cec-a373-18d8d6d8a7f1	110006	Paystack Payments Limited	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.19534+05:30	2026-10-26 21:04:34.19534+05:30	\N	\N	\N	\N	\N
b801af41-1f8a-48b2-900d-e9fa83efe132	110007	TeamApt	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.196339+05:30	2026-10-26 21:04:34.196339+05:30	\N	\N	\N	\N	\N
5622e338-6a88-4cdc-87f1-7c5d392803fc	110008	Kadick Integration Limited	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.198339+05:30	2026-10-26 21:04:34.198339+05:30	\N	\N	\N	\N	\N
2f6caa92-a7e5-4707-9726-e9d70d2b60ac	110009	Venture Garden Nigeria Limited	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.199343+05:30	2026-10-26 21:04:34.199343+05:30	\N	\N	\N	\N	\N
762a8ebf-a97f-4b26-a531-73234e20216a	110010	Interswitch Financial Inclusion Services (Ifis)	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.200339+05:30	2026-10-26 21:04:34.200339+05:30	\N	\N	\N	\N	\N
cfb97c8f-3b60-425b-a71f-86ffdfe37a7b	110011	Arca Payments	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.202338+05:30	2026-10-26 21:04:34.202338+05:30	\N	\N	\N	\N	\N
f52b5cbd-d0bc-40d4-88e0-0a4316cfc92c	110012	Cellulant Pssp	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.203338+05:30	2026-10-26 21:04:34.203338+05:30	\N	\N	\N	\N	\N
f515966a-8b88-4735-9a49-f0a7aef0651d	110013	Qr Payments	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.205338+05:30	2026-10-26 21:04:34.205338+05:30	\N	\N	\N	\N	\N
37e8445c-c1f9-400e-ab60-757cb8bb5b7e	110014	Cyberspace Limited	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.206339+05:30	2026-10-26 21:04:34.206339+05:30	\N	\N	\N	\N	\N
69e38b1c-6686-49ac-8867-8f803c25b284	110015	Vas2Nets Limited	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.208339+05:30	2026-10-26 21:04:34.208339+05:30	\N	\N	\N	\N	\N
e280f9e2-34dd-49ae-9c49-4da7656f5339	110017	Crowdforce	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.211339+05:30	2026-10-26 21:04:34.211339+05:30	\N	\N	\N	\N	\N
5ffef204-a115-47ba-9375-a9e019eadc4f	110018	Microsystems Investment And Development Limited	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.213341+05:30	2026-10-26 21:04:34.213341+05:30	\N	\N	\N	\N	\N
ed79cb3f-0192-40d9-bce3-d6b2c5f99b30	110019	Nibssussd Payments	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.214351+05:30	2026-10-26 21:04:34.214351+05:30	\N	\N	\N	\N	\N
84dd8b3e-2e90-4778-9e60-6fde95447859	110021	Bud Infrastructure Limited	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.216337+05:30	2026-10-26 21:04:34.216337+05:30	\N	\N	\N	\N	\N
99a70a6d-7bac-446a-b8ae-c3740a4073a5	110022	Koraypay	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.217339+05:30	2026-10-26 21:04:34.217339+05:30	\N	\N	\N	\N	\N
9e31ffea-6596-4403-90f1-306c14216644	110023	Capricorn Digital	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.218339+05:30	2026-10-26 21:04:34.218339+05:30	\N	\N	\N	\N	\N
cfd7c764-b91d-4fb1-bb50-e8576239e85a	110024	Resident Fintech Limited	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.220339+05:30	2026-10-26 21:04:34.220339+05:30	\N	\N	\N	\N	\N
17fe76f2-578d-4453-b01d-8e505fcbf5e7	110025	Netapps Technology Limited	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.22134+05:30	2026-10-26 21:04:34.22134+05:30	\N	\N	\N	\N	\N
2e739449-d5b3-4b74-b1b9-780ff6a9f765	110026	Spay Business	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.222339+05:30	2026-10-26 21:04:34.222339+05:30	\N	\N	\N	\N	\N
9db824e6-0908-4ec1-905b-fb313df22141	110027	Yello Digital Financial Services	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.224348+05:30	2026-10-26 21:04:34.224348+05:30	\N	\N	\N	\N	\N
100d01cb-040a-4aaf-bf0e-53bf9675f3c4	110028	Nomba Financial Services Limited	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.226347+05:30	2026-10-26 21:04:34.226347+05:30	\N	\N	\N	\N	\N
375ecd7a-299c-4965-9d0a-b74d7bb21452	110029	Woven Finance	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.228339+05:30	2026-10-26 21:04:34.228339+05:30	\N	\N	\N	\N	\N
b89f0db0-47d8-4aef-9364-a69d479322e6	110044	Leadremit Limited	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.230339+05:30	2026-10-26 21:04:34.230339+05:30	\N	\N	\N	\N	\N
834390fd-7f39-48a7-b8a5-8745de15006b	120001	9 Payment Service Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.231339+05:30	2026-10-26 21:04:34.231339+05:30	\N	\N	\N	\N	\N
29ed9459-a5a8-4a52-b0d7-b74328b2f6ec	120002	Hopepsb	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.232338+05:30	2026-10-26 21:04:34.232338+05:30	\N	\N	\N	\N	\N
995250e3-7b23-424e-8c03-8b3ecb420a95	120003	Momo Psb	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.233338+05:30	2026-10-26 21:04:34.233338+05:30	\N	\N	\N	\N	\N
bf30fe19-e38b-4ff5-87dd-71982dd85207	120004	Smartcash Payment Service Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.235339+05:30	2026-10-26 21:04:34.235339+05:30	\N	\N	\N	\N	\N
5da0a0b7-46ff-404f-acc2-410971ef687d	120005	Money Master Psb	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.236337+05:30	2026-10-26 21:04:34.236337+05:30	\N	\N	\N	\N	\N
b4de2fff-1d33-4a26-b8b4-91c32d0a5284	400001	FSDH Merchant Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.237338+05:30	2026-10-26 21:04:34.237338+05:30	\N	\N	\N	\N	\N
adb7e9b9-83ea-43ff-858d-94922e5e72ed	502	Rand merchant Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.238338+05:30	2026-10-26 21:04:34.238338+05:30	\N	\N	\N	\N	\N
05264768-1558-4988-8893-e3f951a80dac	608	FINATRUST MICROFINANCE BANK	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.24034+05:30	2026-10-26 21:04:34.24034+05:30	\N	\N	\N	\N	\N
5e3b98ab-f014-4fed-89aa-710eab6f591e	999001	CBN_TSA	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.241338+05:30	2026-10-26 21:04:34.241338+05:30	\N	\N	\N	\N	\N
c588ec26-07a6-4304-8742-91aad1783c2d	999999	NIP Virtual Bank	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.24335+05:30	2026-10-26 21:04:34.24335+05:30	\N	\N	\N	\N	\N
dea4641e-b03b-4c58-91c0-233cca1c6c2b	01	Kenya Commercial Bank Limited	FLUTTERWAVE	\N	KES	\N	\N	KE	\N	\N	\N	ACTIVE	2026-10-26 21:04:40.927347+05:30	2026-10-26 21:04:40.927347+05:30	\N	\N	\N	\N	\N
f3ae0bc3-fb94-408e-b987-3ce5f24acde9	11	Co-operative Bank of Kenya Limited	FLUTTERWAVE	\N	KES	\N	\N	KE	\N	\N	\N	ACTIVE	2026-10-26 21:04:40.929347+05:30	2026-10-26 21:04:40.929347+05:30	\N	\N	\N	\N	\N
ccd423da-0ac0-4e88-9437-2f4b426d98a3	31	CFC Stanbic Bank Kenya Limited	FLUTTERWAVE	\N	KES	\N	\N	KE	\N	\N	\N	ACTIVE	2026-10-26 21:04:40.931101+05:30	2026-10-26 21:04:40.931101+05:30	\N	\N	\N	\N	\N
076249c7-7de7-4de0-bd60-4c708073efd1	41	NIC Bank Limited	FLUTTERWAVE	\N	KES	\N	\N	KE	\N	\N	\N	ACTIVE	2026-10-26 21:04:40.933135+05:30	2026-10-26 21:04:40.933135+05:30	\N	\N	\N	\N	\N
14ab51be-e16e-419d-b325-ba7f72478875	61	Housing Finance Bank	FLUTTERWAVE	\N	KES	\N	\N	KE	\N	\N	\N	ACTIVE	2026-10-26 21:04:40.936147+05:30	2026-10-26 21:04:40.936147+05:30	\N	\N	\N	\N	\N
3293ce65-0f12-48c1-b294-3765e718046b	14	Oriental Commercial Bank Limited	FLUTTERWAVE	\N	KES	\N	\N	KE	\N	\N	\N	ACTIVE	2026-10-26 21:04:40.93824+05:30	2026-10-26 21:04:40.93824+05:30	\N	\N	\N	\N	\N
83ce2c84-4d1a-457e-bb1e-47abdac2f233	54	Victoria Commercial Bank Limited	FLUTTERWAVE	\N	KES	\N	\N	KE	\N	\N	\N	ACTIVE	2026-10-26 21:04:40.94024+05:30	2026-10-26 21:04:40.94024+05:30	\N	\N	\N	\N	\N
2c914b6c-7200-49ed-bc01-18e9753d7a72	07	Commercial Bank of Africa Limited	FLUTTERWAVE	\N	KES	\N	\N	KE	\N	\N	\N	ACTIVE	2026-10-26 21:04:40.942241+05:30	2026-10-26 21:04:40.942241+05:30	\N	\N	\N	\N	\N
4bb4e78f-ee92-4763-8670-e660b3475d39	49	Equatorial Commercial Bank Limited	FLUTTERWAVE	\N	KES	\N	\N	KE	\N	\N	\N	ACTIVE	2026-10-26 21:04:40.945243+05:30	2026-10-26 21:04:40.945243+05:30	\N	\N	\N	\N	\N
e519104e-c90b-4878-ac91-80338904da0c	57	Investments n Mortgages Bank Limited	FLUTTERWAVE	\N	KES	\N	\N	KE	\N	\N	\N	ACTIVE	2026-10-26 21:04:40.94724+05:30	2026-10-26 21:04:40.94724+05:30	\N	\N	\N	\N	\N
04581aac-4d0a-45e0-be2b-2aff7fa4f58b	39	Imperial Bank Limited	FLUTTERWAVE	\N	KES	\N	\N	KE	\N	\N	\N	ACTIVE	2026-10-26 21:04:40.949264+05:30	2026-10-26 21:04:40.949264+05:30	\N	\N	\N	\N	\N
b7b6e482-c369-4935-a467-084165f5a56b	12	National Bank of Kenya Limited	FLUTTERWAVE	\N	KES	\N	\N	KE	\N	\N	\N	ACTIVE	2026-10-26 21:04:40.95124+05:30	2026-10-26 21:04:40.95124+05:30	\N	\N	\N	\N	\N
a0aecdab-e720-4769-97ce-7b488cbb83df	72	Gulf African Bank Ltd	FLUTTERWAVE	\N	KES	\N	\N	KE	\N	\N	\N	ACTIVE	2026-10-26 21:04:40.953286+05:30	2026-10-26 21:04:40.953286+05:30	\N	\N	\N	\N	\N
254db42e-afc0-4afb-90ef-fcbb266544da	25	Credit Bank Limited	FLUTTERWAVE	\N	KES	\N	\N	KE	\N	\N	\N	ACTIVE	2026-10-26 21:04:40.956243+05:30	2026-10-26 21:04:40.956243+05:30	\N	\N	\N	\N	\N
48d277bd-38fa-491b-9300-f1c1bfcbb432	35	African Banking Corp. Bank Ltd	FLUTTERWAVE	\N	KES	\N	\N	KE	\N	\N	\N	ACTIVE	2026-10-26 21:04:40.958245+05:30	2026-10-26 21:04:40.958245+05:30	\N	\N	\N	\N	\N
a5d98dab-9274-40f6-ba1a-1879a299b120	55	Guardian Bank Limited	FLUTTERWAVE	\N	KES	\N	\N	KE	\N	\N	\N	ACTIVE	2026-10-26 21:04:40.96124+05:30	2026-10-26 21:04:40.96124+05:30	\N	\N	\N	\N	\N
839bdc20-cf9c-4f39-9c11-421adaff7800	10	Prime Bank Limited	FLUTTERWAVE	\N	KES	\N	\N	KE	\N	\N	\N	ACTIVE	2026-10-26 21:04:40.963241+05:30	2026-10-26 21:04:40.963241+05:30	\N	\N	\N	\N	\N
a6dec16c-f2d9-43b3-8511-9c944501586e	20	Dubai Bank Kenya Limited	FLUTTERWAVE	\N	KES	\N	\N	KE	\N	\N	\N	ACTIVE	2026-10-26 21:04:40.965602+05:30	2026-10-26 21:04:40.965602+05:30	\N	\N	\N	\N	\N
3e9d8f7e-7bf4-45a9-b819-7393b8411f95	30	Chase Bank Limited	FLUTTERWAVE	\N	KES	\N	\N	KE	\N	\N	\N	ACTIVE	2026-10-26 21:04:40.967606+05:30	2026-10-26 21:04:40.967606+05:30	\N	\N	\N	\N	\N
00a5985c-f8b6-46c6-b4be-82dff0ec51cf	50	Paramount Universal Bank Limited	FLUTTERWAVE	\N	KES	\N	\N	KE	\N	\N	\N	ACTIVE	2026-10-26 21:04:40.969604+05:30	2026-10-26 21:04:40.969604+05:30	\N	\N	\N	\N	\N
caa7ed3f-4386-48a5-8f13-385c3096253b	70	Family Bank Ltd	FLUTTERWAVE	\N	KES	\N	\N	KE	\N	\N	\N	ACTIVE	2026-10-26 21:04:40.971616+05:30	2026-10-26 21:04:40.971616+05:30	\N	\N	\N	\N	\N
6b11d871-39fe-40f7-8526-7e61a05b107f	23	Consolidated Bank of Kenya Limited	FLUTTERWAVE	\N	KES	\N	\N	KE	\N	\N	\N	ACTIVE	2026-10-26 21:04:40.973184+05:30	2026-10-26 21:04:40.973184+05:30	\N	\N	\N	\N	\N
81e4b87e-5f15-4eb5-bd2b-413926cf68d2	18	Middle East Bank Kenya Limited	FLUTTERWAVE	\N	KES	\N	\N	KE	\N	\N	\N	ACTIVE	2026-10-26 21:04:40.977234+05:30	2026-10-26 21:04:40.977234+05:30	\N	\N	\N	\N	\N
5384d0d6-4c1d-45e1-a58d-4218309e84ca	63	Diamond Trust Bank Limited	FLUTTERWAVE	\N	KES	\N	\N	KE	\N	\N	\N	ACTIVE	2026-10-26 21:04:40.979252+05:30	2026-10-26 21:04:40.979252+05:30	\N	\N	\N	\N	\N
fc6ab7a5-e445-4f73-bc04-f4cb5468c0c0	16	Citibank N.A.	FLUTTERWAVE	\N	KES	\N	\N	KE	\N	\N	\N	ACTIVE	2026-10-26 21:04:40.981233+05:30	2026-10-26 21:04:40.981233+05:30	\N	\N	\N	\N	\N
5eea5449-8773-4bc0-91cd-e259e6ae535d	26	Access Bank	FLUTTERWAVE	\N	KES	\N	\N	KE	\N	\N	\N	ACTIVE	2026-10-26 21:04:40.984268+05:30	2026-10-26 21:04:40.984268+05:30	\N	\N	\N	\N	\N
98e43fe7-dc85-41bb-be13-7034057ee8db	68	Equity Bank Limited	FLUTTERWAVE	\N	KES	\N	\N	KE	\N	\N	\N	ACTIVE	2026-10-26 21:04:40.986742+05:30	2026-10-26 21:04:40.986742+05:30	\N	\N	\N	\N	\N
e1526fa6-2710-4930-8524-48e81d938ad7	66	K-Rep Bank Limited	FLUTTERWAVE	\N	KES	\N	\N	KE	\N	\N	\N	ACTIVE	2026-10-26 21:04:40.988719+05:30	2026-10-26 21:04:40.988719+05:30	\N	\N	\N	\N	\N
6b899d30-7ff5-4783-bccc-e8eab6c8e191	76	UBA Kenya Bank Ltd	FLUTTERWAVE	\N	KES	\N	\N	KE	\N	\N	\N	ACTIVE	2026-10-26 21:04:40.990719+05:30	2026-10-26 21:04:40.990719+05:30	\N	\N	\N	\N	\N
89efbac1-2d0b-4788-95fa-a9ce5d0e4613	19	Bank of  Africa Kenya Limited	FLUTTERWAVE	\N	KES	\N	\N	KE	\N	\N	\N	ACTIVE	2026-10-26 21:04:40.993721+05:30	2026-10-26 21:04:40.993721+05:30	\N	\N	\N	\N	\N
5abaa99f-a701-427d-ade1-be1fdd918164	03	ABSA Bank Kenya PLC	FLUTTERWAVE	\N	KES	\N	\N	KE	\N	\N	\N	ACTIVE	2026-10-26 21:04:40.99572+05:30	2026-10-26 21:04:40.99572+05:30	\N	\N	\N	\N	\N
0215fb10-6cc0-4b93-a665-fd39eb80616e	MPS	MPESA	FLUTTERWAVE	\N	KES	\N	\N	KE	\N	\N	\N	ACTIVE	2026-10-26 21:04:40.99772+05:30	2026-10-26 21:04:40.99772+05:30	\N	\N	\N	\N	\N
ec3976fa-ca84-481f-b7ae-3e8c2f4d7b27	02	Standard Chartered Bank Limited	FLUTTERWAVE	\N	KES	\N	\N	KE	\N	\N	\N	ACTIVE	2026-10-26 21:04:41.000759+05:30	2026-10-26 21:04:41.000759+05:30	\N	\N	\N	\N	\N
c82e8f71-e935-4de5-8d97-87112ec35788	06	Bank of Baroda	FLUTTERWAVE	\N	KES	\N	\N	KE	\N	\N	\N	ACTIVE	2026-10-26 21:04:41.004979+05:30	2026-10-26 21:04:41.004979+05:30	\N	\N	\N	\N	\N
236f395b-f44e-4b65-86f8-23bc301f155b	05	Bank Of India	FLUTTERWAVE	\N	KES	\N	\N	KE	\N	\N	\N	ACTIVE	2026-10-26 21:04:41.006967+05:30	2026-10-26 21:04:41.006967+05:30	\N	\N	\N	\N	\N
4bba9798-503d-48ad-9cf6-cf2e43d1f55f	36	Choice Microfinance Bank	FLUTTERWAVE	\N	KES	\N	\N	KE	\N	\N	\N	ACTIVE	2026-10-26 21:04:41.009967+05:30	2026-10-26 21:04:41.009967+05:30	\N	\N	\N	\N	\N
fa6e706f-cc11-4103-806d-3d7ba7487d5a	75	DIB Bank	FLUTTERWAVE	\N	KES	\N	\N	KE	\N	\N	\N	ACTIVE	2026-10-26 21:04:41.011965+05:30	2026-10-26 21:04:41.011965+05:30	\N	\N	\N	\N	\N
f514f73c-94cd-4ee6-ab74-1e9fc533d908	43	Eco Bank	FLUTTERWAVE	\N	KES	\N	\N	KE	\N	\N	\N	ACTIVE	2026-10-26 21:04:41.013966+05:30	2026-10-26 21:04:41.013966+05:30	\N	\N	\N	\N	\N
a9db2972-0bd3-4a8b-aa65-aae617793159	53	GT Bank	FLUTTERWAVE	\N	KES	\N	\N	KE	\N	\N	\N	ACTIVE	2026-10-26 21:04:41.016007+05:30	2026-10-26 21:04:41.016007+05:30	\N	\N	\N	\N	\N
ad94a991-7be5-49a2-9b2a-6a190dd46b75	51	Kingdom Bank	FLUTTERWAVE	\N	KES	\N	\N	KE	\N	\N	\N	ACTIVE	2026-10-26 21:04:41.018966+05:30	2026-10-26 21:04:41.018966+05:30	\N	\N	\N	\N	\N
2a501ff0-0379-4200-a39b-5b0cdf27965e	78	KWFT Bank	FLUTTERWAVE	\N	KES	\N	\N	KE	\N	\N	\N	ACTIVE	2026-10-26 21:04:41.020965+05:30	2026-10-26 21:04:41.020965+05:30	\N	\N	\N	\N	\N
616436b4-97d2-42d0-99de-127de5cd5479	65	Mayfair Bank	FLUTTERWAVE	\N	KES	\N	\N	KE	\N	\N	\N	ACTIVE	2026-10-26 21:04:41.022965+05:30	2026-10-26 21:04:41.022965+05:30	\N	\N	\N	\N	\N
0a100d3b-1ee0-4668-a6b6-b8eae23a4c19	60	SBM	FLUTTERWAVE	\N	KES	\N	\N	KE	\N	\N	\N	ACTIVE	2026-10-26 21:04:41.024966+05:30	2026-10-26 21:04:41.024966+05:30	\N	\N	\N	\N	\N
38e23576-8d04-4466-844e-73c152cf6ee6	89	Stima Sacco	FLUTTERWAVE	\N	KES	\N	\N	KE	\N	\N	\N	ACTIVE	2026-10-26 21:04:41.027965+05:30	2026-10-26 21:04:41.027965+05:30	\N	\N	\N	\N	\N
76808f8a-e2f0-4192-8e2e-f5043bab2789	74	Premier Bank Kenya Limited	FLUTTERWAVE	\N	KES	\N	\N	KE	\N	\N	\N	ACTIVE	2026-10-26 21:04:41.029967+05:30	2026-10-26 21:04:41.029967+05:30	\N	\N	\N	\N	\N
dd6521ad-20c1-445f-a53c-ded19acbc561	T-Kash	T-KASH	FLUTTERWAVE	\N	KES	\N	\N	KE	\N	\N	\N	ACTIVE	2026-10-26 21:04:41.031966+05:30	2026-10-26 21:04:41.031966+05:30	\N	\N	\N	\N	\N
68a33136-0515-4246-8629-86ddb5a7fc98	Safaricom	SAFARICOM	FLUTTERWAVE	\N	KES	\N	\N	KE	\N	\N	\N	ACTIVE	2026-10-26 21:04:41.03498+05:30	2026-10-26 21:04:41.03498+05:30	\N	\N	\N	\N	\N
75e2a161-b29d-40b1-91a1-ceca403a8e91	11274858	TIB Corporate Bank Limited	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-10-26 21:04:45.945946+05:30	2026-10-26 21:04:45.945946+05:30	\N	\N	\N	\N	\N
16f4451b-9a4b-49ed-b3ab-43bf3da426fa	11288188	Canara Bank (Tanzania) Limited	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-10-26 21:04:45.947943+05:30	2026-10-26 21:04:45.947943+05:30	\N	\N	\N	\N	\N
fd862cc4-8d2b-4cbb-b22d-1afc2419cb8d	11288192	Tanzania Agricultural Development Bank	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-10-26 21:04:45.950944+05:30	2026-10-26 21:04:45.950944+05:30	\N	\N	\N	\N	\N
a63e159d-8918-4c3c-a4d5-20cbeaee35ad	11295332	FINCA Microfinance Bank Ltd	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-10-26 21:04:45.953941+05:30	2026-10-26 21:04:45.953941+05:30	\N	\N	\N	\N	\N
d95ba9a0-cd74-4528-a088-247cf03eff3f	11298200	Mwalimu Commercial Bank Plc	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-10-26 21:04:45.955943+05:30	2026-10-26 21:04:45.955943+05:30	\N	\N	\N	\N	\N
4ee1a613-f5f7-43e8-af10-ecf07a7eb9d7	11321840	Guaranty Trust Bank (Tanzania) Limited	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-10-26 21:04:45.958943+05:30	2026-10-26 21:04:45.958943+05:30	\N	\N	\N	\N	\N
81b68646-5ba3-47c2-ae62-515c585dd623	11335200	Yetu Microfinance Bank PLC	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-10-26 21:04:45.961808+05:30	2026-10-26 21:04:45.961808+05:30	\N	\N	\N	\N	\N
ffdbf112-be8f-47f4-8264-9395203876e9	20021376IK	TZWALLET	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-10-26 21:04:45.963933+05:30	2026-10-26 21:04:45.963933+05:30	\N	\N	\N	\N	\N
475a1fc0-b59f-4bca-b8e0-ff830d5c45cb	20638200	Bank of Tanzania	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-10-26 21:04:45.964932+05:30	2026-10-26 21:04:45.964932+05:30	\N	\N	\N	\N	\N
41cbb567-51de-41b4-bf82-56d4b435925c	20638300	CRDB Bank PLC	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-10-26 21:04:45.967938+05:30	2026-10-26 21:04:45.967938+05:30	\N	\N	\N	\N	\N
c8af5cb7-59bd-4b78-bc92-00d2a82ef062	20638400	National Bank of Commerce Ltd.	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-10-26 21:04:45.971934+05:30	2026-10-26 21:04:45.971934+05:30	\N	\N	\N	\N	\N
942875e5-8872-4530-be28-de180f0086e5	20638700	TIB Development Bank Ltd	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-10-26 21:04:45.973935+05:30	2026-10-26 21:04:45.973935+05:30	\N	\N	\N	\N	\N
a99bf11e-7d6a-4a1a-8072-fdded71c86fe	20638800	The People's Bank of Zanzibar Ltd.	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-10-26 21:04:45.975937+05:30	2026-10-26 21:04:45.975937+05:30	\N	\N	\N	\N	\N
d3031fae-e06d-47cc-9ebd-8188fb438143	22017470	TPB Bank Company Ltd	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-10-26 21:04:45.978932+05:30	2026-10-26 21:04:45.978932+05:30	\N	\N	\N	\N	\N
701f0190-2a4d-4ddc-8e07-83acb9eaa26e	25522602	Crown Finance And Leasing Limited	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-10-26 21:04:45.979932+05:30	2026-10-26 21:04:45.980932+05:30	\N	\N	\N	\N	\N
f0fdb50f-aaeb-477f-8695-933e3d64a238	25522604	Karadha Company Ltd	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-10-26 21:04:45.981932+05:30	2026-10-26 21:04:45.981932+05:30	\N	\N	\N	\N	\N
b6c9f70e-896a-446d-951b-54a70fff2bb7	25522606	National Bureau De Change Limited	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-10-26 21:04:45.984935+05:30	2026-10-26 21:04:45.984935+05:30	\N	\N	\N	\N	\N
b74758e5-3df2-4ab3-b0fc-6ce03248f8e7	25522608	The African Banking Corporation of Tanzania Limited	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-10-26 21:04:45.988931+05:30	2026-10-26 21:04:45.988931+05:30	\N	\N	\N	\N	\N
afa0e195-700a-4540-a7e1-aaefd0cc1878	25548988	Bank of Baroda (Tanzania) Ltd	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-10-26 21:04:45.990936+05:30	2026-10-26 21:04:45.990936+05:30	\N	\N	\N	\N	\N
a24facfa-a964-48e8-9a3e-6a0004dd090e	25562250	Twiga Bancorp Limited	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-10-26 21:04:45.993963+05:30	2026-10-26 21:04:45.993963+05:30	\N	\N	\N	\N	\N
6071ed18-b556-48e0-ace0-f10c18266769	25702616	Bank M Tanzania Public Limited Company	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-10-26 21:04:45.99593+05:30	2026-10-26 21:04:45.99593+05:30	\N	\N	\N	\N	\N
f1b9bf9d-df86-4cbe-8a22-974a02a24d34	25716848	Accessbank Tanzania Ltd	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-10-26 21:04:45.997931+05:30	2026-10-26 21:04:45.997931+05:30	\N	\N	\N	\N	\N
16af9f7e-c55c-4fe5-8195-d321a0c415eb	25894404	Bank Of India (Tanzania) Limited	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-10-26 21:04:45.999938+05:30	2026-10-26 21:04:45.999938+05:30	\N	\N	\N	\N	\N
e1ee8e00-4ea1-4e4a-95c8-2ad3adc0fc88	26187724	Orbit Securites Co Ltd	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-10-26 21:04:46.003947+05:30	2026-10-26 21:04:46.003947+05:30	\N	\N	\N	\N	\N
cb5ee5d0-1bf1-451f-bdbf-acd4ecb26e59	26194946	United Bank For Africa (Tanzania) Limited	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-10-26 21:04:46.005935+05:30	2026-10-26 21:04:46.005935+05:30	\N	\N	\N	\N	\N
19104a8a-8867-4487-b3f5-c6a1261302ec	26260012	Mkombozi Commercial Bank Ltd	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-10-26 21:04:46.006931+05:30	2026-10-26 21:04:46.006931+05:30	\N	\N	\N	\N	\N
780b13e3-7149-402e-a2b3-664500fdd37a	26262682	Tanzania Womens Bank Limited	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-10-26 21:04:46.009937+05:30	2026-10-26 21:04:46.009937+05:30	\N	\N	\N	\N	\N
9def28da-9a6a-4067-a58c-7272ca931e3f	26500306	First National Bank Tanzania Limited	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-10-26 21:04:46.011933+05:30	2026-10-26 21:04:46.011933+05:30	\N	\N	\N	\N	\N
b85819cb-d2e8-480e-a1d8-55c2df37740f	26545582	Tanzania Revenue Authority	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-10-26 21:04:46.013932+05:30	2026-10-26 21:04:46.013932+05:30	\N	\N	\N	\N	\N
0013f451-ed6e-4bfe-9441-4db1707a7635	26618356	Tanzania Housing Bank	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-10-26 21:04:46.014933+05:30	2026-10-26 21:04:46.014933+05:30	\N	\N	\N	\N	\N
82bb4d72-63dd-4d7a-8ebd-fb7c6cf42e4c	26695702	Amana Bank Limited	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-10-26 21:04:46.017934+05:30	2026-10-26 21:04:46.017934+05:30	\N	\N	\N	\N	\N
1a717a5e-6eb9-46a4-92c5-93294291e305	26702352	Equity Bank Tanzania Limited	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-10-26 21:04:46.020947+05:30	2026-10-26 21:04:46.020947+05:30	\N	\N	\N	\N	\N
1286d307-41de-4308-8184-bf0130633d36	26852058	Letshego Bank (T) Limited	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-10-26 21:04:46.022933+05:30	2026-10-26 21:04:46.022933+05:30	\N	\N	\N	\N	\N
90854d94-a0e4-4d74-a17f-57d89f1f45c2	26955990	SABMiller Tanzania	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-10-26 21:04:46.024932+05:30	2026-10-26 21:04:46.024932+05:30	\N	\N	\N	\N	\N
bed510e3-c35b-4338-958d-fe3480655f86	26965348	Covenant Bank For Women (Tanzania) Limited	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-10-26 21:04:46.027931+05:30	2026-10-26 21:04:46.027931+05:30	\N	\N	\N	\N	\N
d03944e4-df50-4e1c-8887-6a3ed94742c3	26965406	Mwanga Community Bank Ltd	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-10-26 21:04:46.028931+05:30	2026-10-26 21:04:46.028931+05:30	\N	\N	\N	\N	\N
6135da39-eea3-4e27-83ea-1c3f3934db5e	27121304	UBL Bank (Tanzania) Limited	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-10-26 21:04:46.030932+05:30	2026-10-26 21:04:46.030932+05:30	\N	\N	\N	\N	\N
f3e95950-c787-4171-a686-ae472b3ad186	27121334	Maendeleo Bank Ltd	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-10-26 21:04:46.032937+05:30	2026-10-26 21:04:46.032937+05:30	\N	\N	\N	\N	\N
c7a9b3a5-aefc-4ee6-a828-ef750357dced	27162738	Trust Bank (Tanzania) Limited	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-10-26 21:04:46.036931+05:30	2026-10-26 21:04:46.036931+05:30	\N	\N	\N	\N	\N
a3e683d1-e69f-4146-8cd4-242d7d190bf5	27187316	Dar Es Salaam Stock Exchange	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-10-26 21:04:46.038934+05:30	2026-10-26 21:04:46.038934+05:30	\N	\N	\N	\N	\N
44566a97-f8c7-4810-acc7-b315bd6128c7	27307960	China Commercial Bank Limited	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-10-26 21:04:46.039933+05:30	2026-10-26 21:04:46.039933+05:30	\N	\N	\N	\N	\N
02789cf5-7592-4f71-a34c-e4e2ebefa955	27357708	Mucoba Bank Plc	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-10-26 21:04:46.043968+05:30	2026-10-26 21:04:46.043968+05:30	\N	\N	\N	\N	\N
99b36c20-fe78-480b-b060-1afed4628e9b	27541834	First Housing Finance Tanzania Limited	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-10-26 21:04:46.045934+05:30	2026-10-26 21:04:46.045934+05:30	\N	\N	\N	\N	\N
43d85822-cba6-483c-9ef1-0739f51c8c0b	60000066	Stanbic Bank Tanzania Ltd	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-10-26 21:04:46.047932+05:30	2026-10-26 21:04:46.047932+05:30	\N	\N	\N	\N	\N
372452d1-d8f4-48b9-a655-203afc0fcfa1	97723612	National Microfinance Bank Ltd.	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-10-26 21:04:46.050934+05:30	2026-10-26 21:04:46.050934+05:30	\N	\N	\N	\N	\N
ff060313-caff-4506-878b-094dae031dc9	97723620	Citibank Tanzania Ltd.	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-10-26 21:04:46.053934+05:30	2026-10-26 21:04:46.053934+05:30	\N	\N	\N	\N	\N
b134d54e-0821-4458-8f8f-67fea24c6c75	97723632	Diamond Trust Bank Tanzania Limited	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-10-26 21:04:46.055932+05:30	2026-10-26 21:04:46.055932+05:30	\N	\N	\N	\N	\N
16b62b98-df9c-4bb0-a5d4-a2798d6ab706	97723634	Kilimanjaro Cooperative Bank Limited	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-10-26 21:04:46.057933+05:30	2026-10-26 21:04:46.057933+05:30	\N	\N	\N	\N	\N
184c2926-82b7-4cba-9c5d-118dbaaca043	97723710	KCB Bank Tanzania Ltd	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-10-26 21:04:46.060933+05:30	2026-10-26 21:04:46.060933+05:30	\N	\N	\N	\N	\N
5bce08b4-307f-4228-a0e6-89702ee32cfd	97723712	International Commercial Bank (Tanzania) Limited	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-10-26 21:04:46.061932+05:30	2026-10-26 21:04:46.061932+05:30	\N	\N	\N	\N	\N
689664d6-9ab8-4dc9-9fe8-e6abfbb3b34f	97723714	Habib African Bank Ltd.	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-10-26 21:04:46.062931+05:30	2026-10-26 21:04:46.062931+05:30	\N	\N	\N	\N	\N
948218d6-0a3b-40c2-9b8d-f49217b4a380	97723718	Barclays Bank (Tanzania) Ltd.	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-10-26 21:04:46.064933+05:30	2026-10-26 21:04:46.064933+05:30	\N	\N	\N	\N	\N
7d968bd7-a41f-4a81-ba7a-c70481a7baf9	97906794	Akiba Commercial Bank PLC	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-10-26 21:04:46.067936+05:30	2026-10-26 21:04:46.067936+05:30	\N	\N	\N	\N	\N
fbbfc347-0281-4afc-960d-f0295eaad620	98080262	Exim Bank (Tanzania) Limited	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-10-26 21:04:46.071934+05:30	2026-10-26 21:04:46.071934+05:30	\N	\N	\N	\N	\N
38b5279d-b28a-473d-a996-74c88aec303d	98116446	I and M Bank Tanzania Limited	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-10-26 21:04:46.072932+05:30	2026-10-26 21:04:46.072932+05:30	\N	\N	\N	\N	\N
0d2e04fa-efad-4500-b6cd-36e950210bdd	98116448	DCB Commercial Bank Plc	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-10-26 21:04:46.074933+05:30	2026-10-26 21:04:46.074933+05:30	\N	\N	\N	\N	\N
4c550c9d-8179-42d6-b579-a5d1969cbfe2	98116452	Azania Bank Limited	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-10-26 21:04:46.076958+05:30	2026-10-26 21:04:46.076958+05:30	\N	\N	\N	\N	\N
8a0b8033-79e0-4b7e-95f9-17ec3925ea19	98116456	NIC Bank Tanzania Limited	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-10-26 21:04:46.07893+05:30	2026-10-26 21:04:46.07893+05:30	\N	\N	\N	\N	\N
d1ece548-76fc-456e-879d-7a25f4c1c8b1	99055174	Uchumi Commercial Bank	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-10-26 21:04:46.079931+05:30	2026-10-26 21:04:46.079931+05:30	\N	\N	\N	\N	\N
494c6577-c7e8-4226-9bb7-5f8237c00e38	99055178	Commercial Bank of Africa (Tanzania) Limited	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-10-26 21:04:46.081933+05:30	2026-10-26 21:04:46.081933+05:30	\N	\N	\N	\N	\N
22f37be2-56ab-4609-ab3a-706d46a33577	99229218	Bank of Africa Tanzania Limited	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-10-26 21:04:46.082935+05:30	2026-10-26 21:04:46.082935+05:30	\N	\N	\N	\N	\N
fcc24aac-51fb-4024-b49b-748eb6be1c45	99354428	Standard Chartered Bank Tanzania Ltd.	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-10-26 21:04:46.084934+05:30	2026-10-26 21:04:46.084934+05:30	\N	\N	\N	\N	\N
ad3c1be8-6d94-473d-b95f-179294eca932	TZ674000	Ecobank Tanzania	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-10-26 21:04:46.085931+05:30	2026-10-26 21:04:46.085931+05:30	\N	\N	\N	\N	\N
886be0d5-584c-4c18-9f59-5019108325e7	MPS	Mobile Money	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-10-26 21:04:46.088932+05:30	2026-10-26 21:04:46.088932+05:30	\N	\N	\N	\N	\N
4e8f0277-2751-4dcb-a3ce-14332c01cff0	halopesa	Halopesa	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-10-26 21:04:46.089931+05:30	2026-10-26 21:04:46.089931+05:30	\N	\N	\N	\N	\N
dff6926f-d1fa-407e-bfd6-0b7ea4a08820	tigo	Tigo	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-10-26 21:04:46.090931+05:30	2026-10-26 21:04:46.090931+05:30	\N	\N	\N	\N	\N
9ecef2c5-c8d2-4c1d-b625-931d218d1829	vodacom	Vodacom	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-10-26 21:04:46.092934+05:30	2026-10-26 21:04:46.092934+05:30	\N	\N	\N	\N	\N
dd7c4b4e-8a10-4f8d-9e2e-3d7da1000fb2	MPS	Mobile Money	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.706397+05:30	2026-10-26 21:04:50.706397+05:30	\N	\N	\N	\N	\N
2abcb712-f393-4999-8149-e211e2e9b298	11125380	Finance Trust Bank Limited	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.7104+05:30	2026-10-26 21:04:50.7104+05:30	\N	\N	\N	\N	\N
430a6acf-9aee-4fdf-a522-fb742ec0b5eb	1908276CF9	MTN	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.712397+05:30	2026-10-26 21:04:50.712397+05:30	\N	\N	\N	\N	\N
24e52437-56a3-4ea8-a7b0-742ab219038d	1910236K50	ECOCBIBI	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.715403+05:30	2026-10-26 21:04:50.715403+05:30	\N	\N	\N	\N	\N
5cbd0c9f-0c95-4dd5-b1ae-61b2b3c0d082	20654100	Bank of Uganda	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.717399+05:30	2026-10-26 21:04:50.717399+05:30	\N	\N	\N	\N	\N
f0605f85-d923-4e4e-8a96-8654821479f0	20654200	Barclays Bank of Uganda Limited	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.7194+05:30	2026-10-26 21:04:50.7194+05:30	\N	\N	\N	\N	\N
2886f19e-07b8-4765-9a4c-be6ec5b98227	20654300	East African Development Bank	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.721397+05:30	2026-10-26 21:04:50.721397+05:30	\N	\N	\N	\N	\N
85abef63-4e45-4180-b6b8-4709c419223e	20654400	Tropical Bank Limited	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.724409+05:30	2026-10-26 21:04:50.724409+05:30	\N	\N	\N	\N	\N
ddcf6921-f40b-4607-a788-0958804645c2	20654600	Stanbic Bank Uganda Limited	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.727454+05:30	2026-10-26 21:04:50.727454+05:30	\N	\N	\N	\N	\N
47b854de-854f-4e93-8ab1-181039342caa	20654700	Standard Chartered Bank Uganda Limited	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.729491+05:30	2026-10-26 21:04:50.729491+05:30	\N	\N	\N	\N	\N
96a9d520-91cd-47f7-96ac-0606e90667a7	20831200	Bank of Baroda (Uganda) Limited	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.731489+05:30	2026-10-26 21:04:50.731489+05:30	\N	\N	\N	\N	\N
2ae9b283-01e0-40cb-b0f6-2e103b7b8d6b	20831300	Diamond Trust Bank Uganda Limited	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.733492+05:30	2026-10-26 21:04:50.733492+05:30	\N	\N	\N	\N	\N
b39b0066-5836-40db-bf15-99374ea8b027	21069000	Centenary Rural Development Bank Limited	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.73549+05:30	2026-10-26 21:04:50.73549+05:30	\N	\N	\N	\N	\N
50daa378-74df-4dab-aff1-a48a7b2164bf	21098200	Bank of Africa Uganda Ltd	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.738492+05:30	2026-10-26 21:04:50.738492+05:30	\N	\N	\N	\N	\N
0ac8ac17-443d-4c49-82c1-b5a2ec1be6b9	22017570	DFCU Bank Ltd.	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.740493+05:30	2026-10-26 21:04:50.740493+05:30	\N	\N	\N	\N	\N
4ae57ac6-1dd7-4535-a121-0df478ca98b2	22017590	Post Bank (Uganda) Ltd.	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.743494+05:30	2026-10-26 21:04:50.743494+05:30	\N	\N	\N	\N	\N
ae25197d-b9cb-47e5-93d7-13d21077ab3b	25020400	The Uganda Institute of Bankers	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.746491+05:30	2026-10-26 21:04:50.746491+05:30	\N	\N	\N	\N	\N
dd2af3ad-1d17-4278-8cc1-08792ff2673b	25548564	International Credit Bank Ltd.	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.74849+05:30	2026-10-26 21:04:50.74849+05:30	\N	\N	\N	\N	\N
70519c43-d477-4714-9db7-ab18c36723a2	25550354	Trans Africa Bank Ltd	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.751491+05:30	2026-10-26 21:04:50.751491+05:30	\N	\N	\N	\N	\N
456cf555-1595-4a1a-b752-784ad741bb23	25676062	Engiplan Consultants	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.753488+05:30	2026-10-26 21:04:50.753488+05:30	\N	\N	\N	\N	\N
1dfe51df-76ad-487a-828d-a71c584c7b80	25811842	ABC Capital Bank (Uganda) Limited	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.756491+05:30	2026-10-26 21:04:50.756491+05:30	\N	\N	\N	\N	\N
bbe828fb-3dde-4155-90ad-bc12c7072511	25811922	Housing Finance Bank Limited	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.759497+05:30	2026-10-26 21:04:50.759497+05:30	\N	\N	\N	\N	\N
814d63c9-0f90-4943-8dbe-8efcf4150dc0	25811954	KCB Bank Uganda Limited	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.76249+05:30	2026-10-26 21:04:50.76249+05:30	\N	\N	\N	\N	\N
0f1479c2-8254-414f-8551-cf28a869f2a4	25817334	United Bank for Africa Uganda Limited	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.764491+05:30	2026-10-26 21:04:50.764491+05:30	\N	\N	\N	\N	\N
f2de482a-54c6-4f3c-a0cc-9710152bfe5a	25892816	Guaranty Trust Bank Uganda Limited	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.76749+05:30	2026-10-26 21:04:50.76749+05:30	\N	\N	\N	\N	\N
04b1be28-3125-422d-ba36-e9badda56530	26146310	Mbea Brokerage Services (U) Limited	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.769491+05:30	2026-10-26 21:04:50.769491+05:30	\N	\N	\N	\N	\N
740c5522-4a81-4b7c-87af-7a78e3c901d9	26153412	Equity Bank Uganda Limited	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.77149+05:30	2026-10-26 21:04:50.77149+05:30	\N	\N	\N	\N	\N
fd8fce6d-0962-4b07-9f00-376f4baf0780	26617438	Co-Operative Bank Ltd.,the	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.77449+05:30	2026-10-26 21:04:50.77449+05:30	\N	\N	\N	\N	\N
2ac3f61e-02f6-47c6-8de8-bb9b89009c18	26618480	Trust Bank (Uganda) Limited	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.77749+05:30	2026-10-26 21:04:50.77749+05:30	\N	\N	\N	\N	\N
2218fb86-a9d9-4931-b6de-60d0cc9a5fcc	26620154	Exim Bank (Uganda) Limited	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.779489+05:30	2026-10-26 21:04:50.779489+05:30	\N	\N	\N	\N	\N
16b27ef7-6e55-456a-8693-0ca39f1e31b3	26852118	Equity Stock Brokers (U) Ltd	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.781491+05:30	2026-10-26 21:04:50.781491+05:30	\N	\N	\N	\N	\N
96f80a51-9d52-4c69-81e7-14780f0b8a18	26935178	Bank of India (Uganda) Limited	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.783493+05:30	2026-10-26 21:04:50.783493+05:30	\N	\N	\N	\N	\N
584892fd-b00b-4fc0-9805-628e17de855e	26951724	NC Bank Uganda Limited	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.786491+05:30	2026-10-26 21:04:50.786491+05:30	\N	\N	\N	\N	\N
fa38e382-cc23-49b2-bda6-d059feac6742	27121264	Sabmiller Uganda	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.788487+05:30	2026-10-26 21:04:50.788487+05:30	\N	\N	\N	\N	\N
efec4564-ec9b-4b88-b915-aca5b46d80a2	27131044	Crested Stocks And Securities Limited	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.790487+05:30	2026-10-26 21:04:50.790487+05:30	\N	\N	\N	\N	\N
3d12b5f8-2ab3-4d32-9137-b85f39e0a74b	27199362	British American Tobacco Uganda Ltd	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.79449+05:30	2026-10-26 21:04:50.79449+05:30	\N	\N	\N	\N	\N
66aeb032-04ab-4d79-9798-17fec761cb7d	27235418	Alt Xchange Limited.	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.796488+05:30	2026-10-26 21:04:50.796488+05:30	\N	\N	\N	\N	\N
3ccf3e8d-16be-42ab-8dda-188d685a94c4	27349488	Top Finance Bank Limited	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.799492+05:30	2026-10-26 21:04:50.799492+05:30	\N	\N	\N	\N	\N
22e9c6a0-e0bd-4e66-93ad-c89284495cc4	27541792	Crane Bank Ltd	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.801491+05:30	2026-10-26 21:04:50.801491+05:30	\N	\N	\N	\N	\N
ffce9721-07cd-444f-83ac-e0787ae5f80d	60001114	Orient Bank Limited	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.80349+05:30	2026-10-26 21:04:50.80349+05:30	\N	\N	\N	\N	\N
d75a9a6d-e85f-44d7-980f-171ef056c495	91807664	Commercial Bank of Africa Uganda Limited	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.806488+05:30	2026-10-26 21:04:50.806488+05:30	\N	\N	\N	\N	\N
c10272b9-79cc-4f0f-b422-e63321fd6938	97339112	Cairo International Bank Limited	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.807491+05:30	2026-10-26 21:04:50.807491+05:30	\N	\N	\N	\N	\N
dcb31dd0-d600-409c-845b-41a9acc05318	97339114	Citibank Uganda Limited	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.810505+05:30	2026-10-26 21:04:50.810505+05:30	\N	\N	\N	\N	\N
7e0cff0e-8004-4c60-b53b-f3a320827f8f	97339122	Mercantile Credit Bank Ltd	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.812487+05:30	2026-10-26 21:04:50.812487+05:30	\N	\N	\N	\N	\N
40cbd07a-dec6-4519-a7af-15cc38c3d593	98357640	UGANDA SECURITIES EXCHANGE	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.813488+05:30	2026-10-26 21:04:50.813488+05:30	\N	\N	\N	\N	\N
eb8f30ab-6c5a-4f9e-8751-36dd8051d5fb	UG029000	ECOBANK (U) LTD	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.815487+05:30	2026-10-26 21:04:50.815487+05:30	\N	\N	\N	\N	\N
64308c6f-320f-4202-be3b-3002e4d5ef73	UG01000	BARCLAYS BANK OF UGANDA  LIMITED	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.817492+05:30	2026-10-26 21:04:50.817492+05:30	\N	\N	\N	\N	\N
230ddc43-5f89-4531-8a1d-dde1efcf8074	UG02000	BANK OF BARODA	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.819488+05:30	2026-10-26 21:04:50.819488+05:30	\N	\N	\N	\N	\N
696b34aa-0d7c-4da3-af38-0b91a8ad19b3	UG031000	ABC CAPITAL BANK LIMITED	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.822491+05:30	2026-10-26 21:04:50.822491+05:30	\N	\N	\N	\N	\N
41e11210-f717-479f-b606-45df44e3100e	UG034000	Bank of India	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.824489+05:30	2026-10-26 21:04:50.824489+05:30	\N	\N	\N	\N	\N
6eb3dcf5-a6de-429a-a8ab-c7762e04e7ff	UG04000	STANBIC BANK LIMITED	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.826491+05:30	2026-10-26 21:04:50.826491+05:30	\N	\N	\N	\N	\N
107260c6-a5bb-43cb-89e2-e41c896e3ac8	UG05000	DFCU Bank	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.828489+05:30	2026-10-26 21:04:50.828489+05:30	\N	\N	\N	\N	\N
fccdb9f7-cf7a-42d9-962f-4fab9846a13f	UG053000	FINCA UGANDA LIMITED 1	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.829488+05:30	2026-10-26 21:04:50.829488+05:30	\N	\N	\N	\N	\N
dea361a7-b437-439c-9a5a-8681c1c31b5e	UG06000	TROPICAL BANK OF AFRICA	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.830487+05:30	2026-10-26 21:04:50.830487+05:30	\N	\N	\N	\N	\N
aaf921b6-dd65-48b1-b4d7-634bc059d24d	UG08000	STANDARD CHARTERED BANK	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.832488+05:30	2026-10-26 21:04:50.832488+05:30	\N	\N	\N	\N	\N
681dda06-a2eb-411d-b44a-7c0a9f246d3b	UG11000	ORIENT BANK	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.834491+05:30	2026-10-26 21:04:50.834491+05:30	\N	\N	\N	\N	\N
f18ed58f-3512-49c0-b22d-8122068174d3	UG13000	BANK OF AFRICA	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.83649+05:30	2026-10-26 21:04:50.83649+05:30	\N	\N	\N	\N	\N
44c3bf45-5a54-4d1f-aced-927b3f32be68	UG15000	NATIONAL BANK OF COMMERCE	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.83849+05:30	2026-10-26 21:04:50.83849+05:30	\N	\N	\N	\N	\N
255529f7-e048-41fe-a9e5-e8243dc5b356	UG16000	CENTENARY RURAL DEVELOPMENT	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.839488+05:30	2026-10-26 21:04:50.839488+05:30	\N	\N	\N	\N	\N
549c099a-9fdb-48b7-b27e-aad170334b16	UG17000	CRANE BANK	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.841488+05:30	2026-10-26 21:04:50.841488+05:30	\N	\N	\N	\N	\N
edfdb651-64f4-483f-851e-7763d630f0e0	UG18000	CAIRO INTERNATIONAL BANK	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.844491+05:30	2026-10-26 21:04:50.844491+05:30	\N	\N	\N	\N	\N
75b55398-b277-4358-a7cf-5d1ae61b0165	UG19000	DIAMOND TRUST BANK	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.846488+05:30	2026-10-26 21:04:50.846488+05:30	\N	\N	\N	\N	\N
83e8ece5-8550-4add-acea-f01bccedc324	UG22000	CITIBANK N.A.	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.847486+05:30	2026-10-26 21:04:50.847486+05:30	\N	\N	\N	\N	\N
775a52f5-2fa9-4751-8d08-f82ddeb1d297	UG23000	HOUSING FINANCE BANK	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.849492+05:30	2026-10-26 21:04:50.849492+05:30	\N	\N	\N	\N	\N
84dd3c9b-12f6-4d73-b954-6fbe1236fc43	UG24000	GLOBAL TRUST BANK	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.851491+05:30	2026-10-26 21:04:50.851491+05:30	\N	\N	\N	\N	\N
c9d29141-4cc1-4bec-ad18-db3667770e9a	UG25000	KCB BANK UGANDA LTD	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.853489+05:30	2026-10-26 21:04:50.853489+05:30	\N	\N	\N	\N	\N
e67a257d-4f1d-454f-b35f-e48b09dc6fb3	UG26000	UNITED BANK FOR AFRICA UG LTD	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.855492+05:30	2026-10-26 21:04:50.855492+05:30	\N	\N	\N	\N	\N
84bd80e6-3ed2-4975-9045-5202b23827e5	UG27000	GUARANTEE TRUST BANK	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.857488+05:30	2026-10-26 21:04:50.857488+05:30	\N	\N	\N	\N	\N
3296ae39-eb3e-400c-9152-015bb2c1fc67	UG30000	EQUITY BANK	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.859497+05:30	2026-10-26 21:04:50.859497+05:30	\N	\N	\N	\N	\N
1ba64354-33f4-46ac-8ec5-e7cfffdcd550	UG31000	ABC CAPITAL BANK LTD	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.861487+05:30	2026-10-26 21:04:50.861487+05:30	\N	\N	\N	\N	\N
cae83577-8a00-408d-8f7c-ebab1ebd548f	UG32000	EXIM BANK	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.862487+05:30	2026-10-26 21:04:50.862487+05:30	\N	\N	\N	\N	\N
cda5f484-a1c7-4053-9e2d-5a341aaacac2	UG35000	NC BANK UGANDA LIMITED	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.864488+05:30	2026-10-26 21:04:50.864488+05:30	\N	\N	\N	\N	\N
cb3bc6c8-1ae3-4a0f-9ddd-13e27c3ccc17	UG36000	COMMERCIAL BANK OF AFRICA UGANDA LIMITED	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.867513+05:30	2026-10-26 21:04:50.867513+05:30	\N	\N	\N	\N	\N
312c280b-040c-4092-83e0-16fd22bf8635	UG37000	FINANCE TRUST BANK	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.869495+05:30	2026-10-26 21:04:50.869495+05:30	\N	\N	\N	\N	\N
d6bc8d13-31e1-4443-bff2-29a0bfb08bb9	UG47000	BANK OF UGANDA	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.871489+05:30	2026-10-26 21:04:50.871489+05:30	\N	\N	\N	\N	\N
08108202-b58a-4483-97af-40a572d847a3	UG53000	FINCA UGANDA LIMITED	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.872503+05:30	2026-10-26 21:04:50.872503+05:30	\N	\N	\N	\N	\N
d95a877c-ea86-4f5a-b6f4-f5debd3193cf	UG56000	POST BANK UGANDA LIMITED	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.874499+05:30	2026-10-26 21:04:50.874499+05:30	\N	\N	\N	\N	\N
06d60c7d-54cb-4aeb-af39-21b4620c032b	UG57000	PRIDE MICROFINANCE LIMITED	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.87649+05:30	2026-10-26 21:04:50.87649+05:30	\N	\N	\N	\N	\N
c4f53381-ef83-445b-9313-23590018e31f	UG61000	OPPORTUNITY BANK UGNADA LIMITED	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.878488+05:30	2026-10-26 21:04:50.878488+05:30	\N	\N	\N	\N	\N
053419a7-0240-4cb3-b7d3-f9c4a279c00b	UG62000	Top Finance Bank Limited	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.879488+05:30	2026-10-26 21:04:50.879488+05:30	\N	\N	\N	\N	\N
2fc9cb7e-5c4b-494d-9338-44783c59c66a	UG99000	BANK OF UGANDA 1	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.880487+05:30	2026-10-26 21:04:50.880487+05:30	\N	\N	\N	\N	\N
1e04664b-d3d8-4f2d-ab99-cd8462d6a7f9	UGCOBEUR	COMMERZBANK - EUR	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.882487+05:30	2026-10-26 21:04:50.882487+05:30	\N	\N	\N	\N	\N
b68d3be8-fc2b-4180-8f0c-030227498c39	UGCOBGBP	COMMERZBANK - GBP	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.884493+05:30	2026-10-26 21:04:50.884493+05:30	\N	\N	\N	\N	\N
71d8add5-88b7-40d8-9e08-d24419fa09e0	UGCOBUSD	COMMERZBANK - USD	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.887492+05:30	2026-10-26 21:04:50.887492+05:30	\N	\N	\N	\N	\N
b038f5f0-bdfb-400f-809f-f5b10c229d9e	UGNEDZAR	NEDBANK	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.889489+05:30	2026-10-26 21:04:50.889489+05:30	\N	\N	\N	\N	\N
6d139738-436a-40b0-a979-2a13c8da35b8	Airtel	Airtel	FLUTTERWAVE	\N	UGX	\N	\N	UG	\N	\N	\N	ACTIVE	2026-10-26 21:04:50.890486+05:30	2026-10-26 21:04:50.890486+05:30	\N	\N	\N	\N	\N
50ea11fe-5f19-47f5-a5b1-aa60597b368d	MPS	Mobile Money	FLUTTERWAVE	\N	RWF	\N	\N	RW	\N	\N	\N	ACTIVE	2026-10-26 21:04:55.395487+05:30	2026-10-26 21:04:55.395487+05:30	\N	\N	\N	\N	\N
854b1d68-0dba-4bb3-ab9a-419d0473bbdc	RW208000	Agaseke Bank	FLUTTERWAVE	\N	RWF	\N	\N	RW	\N	\N	\N	ACTIVE	2026-10-26 21:04:55.397503+05:30	2026-10-26 21:04:55.397503+05:30	\N	\N	\N	\N	\N
dae0895b-d4f3-4200-8991-03ca92a1ab29	RW100000	Ecobank	FLUTTERWAVE	\N	RWF	\N	\N	RW	\N	\N	\N	ACTIVE	2026-10-26 21:04:55.399487+05:30	2026-10-26 21:04:55.399487+05:30	\N	\N	\N	\N	\N
309e4a0e-55bf-4778-8dbd-cff5af8523cd	27	copedu plc	FLUTTERWAVE	\N	RWF	\N	\N	RW	\N	\N	\N	ACTIVE	2026-10-26 21:04:55.401486+05:30	2026-10-26 21:04:55.401486+05:30	\N	\N	\N	\N	\N
65d4089e-1c2b-43cb-9c55-03d37c7b49d4	RW010000	I and M BANK LIMITED	FLUTTERWAVE	\N	RWF	\N	\N	RW	\N	\N	\N	ACTIVE	2026-10-26 21:04:55.40349+05:30	2026-10-26 21:04:55.40349+05:30	\N	\N	\N	\N	\N
10d9172d-27cb-4dca-acc4-7f27cd51d33f	RW000000	Banque Nationale du Rwanda	FLUTTERWAVE	\N	RWF	\N	\N	RW	\N	\N	\N	ACTIVE	2026-10-26 21:04:55.405486+05:30	2026-10-26 21:04:55.405486+05:30	\N	\N	\N	\N	\N
8d867628-489b-44f0-bc2c-5d3c87c153e9	078	MTN	FLUTTERWAVE	\N	RWF	\N	\N	RW	\N	\N	\N	ACTIVE	2026-10-26 21:04:55.407491+05:30	2026-10-26 21:04:55.407491+05:30	\N	\N	\N	\N	\N
e62340e3-3ef4-4c06-84eb-f63612d11ca1	073	AIRTEL	FLUTTERWAVE	\N	RWF	\N	\N	RW	\N	\N	\N	ACTIVE	2026-10-26 21:04:55.410492+05:30	2026-10-26 21:04:55.410492+05:30	\N	\N	\N	\N	\N
f4d4d07d-28ad-4198-9300-1a24620576a8	RW040000	BANQUE DE KIGALI	FLUTTERWAVE	\N	RWF	\N	\N	RW	\N	\N	\N	ACTIVE	2026-10-26 21:04:55.412489+05:30	2026-10-26 21:04:55.412489+05:30	\N	\N	\N	\N	\N
b6360224-5dba-48cb-8ae0-f96890b82bf8	RW070000	GT BANK	FLUTTERWAVE	\N	RWF	\N	\N	RW	\N	\N	\N	ACTIVE	2026-10-26 21:04:55.414493+05:30	2026-10-26 21:04:55.414493+05:30	\N	\N	\N	\N	\N
4a9a4c2b-fabb-49e1-b089-dcb8ea0ba609	RW115000	ACCESS RWANDA	FLUTTERWAVE	\N	RWF	\N	\N	RW	\N	\N	\N	ACTIVE	2026-10-26 21:04:55.416493+05:30	2026-10-26 21:04:55.416493+05:30	\N	\N	\N	\N	\N
9fe56332-269d-41a9-a10c-d9408e15e3a1	RW400000	Banque Populaire du Rwanda	FLUTTERWAVE	\N	RWF	\N	\N	RW	\N	\N	\N	ACTIVE	2026-10-26 21:04:55.418498+05:30	2026-10-26 21:04:55.418498+05:30	\N	\N	\N	\N	\N
5595a46a-7e10-4467-8010-f1e2a729b4ba	RW145000	Urwego Bank PLC	FLUTTERWAVE	\N	RWF	\N	\N	RW	\N	\N	\N	ACTIVE	2026-10-26 21:04:55.420487+05:30	2026-10-26 21:04:55.420487+05:30	\N	\N	\N	\N	\N
8a2b8de6-c21c-4d8f-b9e6-12e765b8f2d5	RW160000	Kenya Commercial Bank	FLUTTERWAVE	\N	RWF	\N	\N	RW	\N	\N	\N	ACTIVE	2026-10-26 21:04:55.422493+05:30	2026-10-26 21:04:55.422493+05:30	\N	\N	\N	\N	\N
161d21d4-7b02-4154-b289-22fa073feb38	RW800000	ZIGAMA CREDIT AND SAVINGS SCHEME	FLUTTERWAVE	\N	RWF	\N	\N	RW	\N	\N	\N	ACTIVE	2026-10-26 21:04:55.424488+05:30	2026-10-26 21:04:55.424488+05:30	\N	\N	\N	\N	\N
8f38b8b1-f719-4387-8931-f6cde8cf2a33	RW192000	EQUITY BANK	FLUTTERWAVE	\N	RWF	\N	\N	RW	\N	\N	\N	ACTIVE	2026-10-26 21:04:55.42749+05:30	2026-10-26 21:04:55.42749+05:30	\N	\N	\N	\N	\N
f6b4b5a2-5aca-4e2a-a8d6-df03d513d519	76	BANK OF AFRICA	FLUTTERWAVE	\N	RWF	\N	\N	RW	\N	\N	\N	ACTIVE	2026-10-26 21:04:55.429492+05:30	2026-10-26 21:04:55.429492+05:30	\N	\N	\N	\N	\N
4f79c3a7-f7fb-4aad-834a-087b83e6178d	RW224000	UNGUKA BANK	FLUTTERWAVE	\N	RWF	\N	\N	RW	\N	\N	\N	ACTIVE	2026-10-26 21:04:55.43149+05:30	2026-10-26 21:04:55.43149+05:30	\N	\N	\N	\N	\N
3674fad5-3a83-4fc4-a47b-d47edb996c4a	20	AB BANK	FLUTTERWAVE	\N	RWF	\N	\N	RW	\N	\N	\N	ACTIVE	2026-10-26 21:04:55.434487+05:30	2026-10-26 21:04:55.434487+05:30	\N	\N	\N	\N	\N
b65da08c-6efb-44b6-b0b3-d8c59538f7d2	25	NCBA Bank Rwanda PLC	FLUTTERWAVE	\N	RWF	\N	\N	RW	\N	\N	\N	ACTIVE	2026-10-26 21:04:55.43649+05:30	2026-10-26 21:04:55.43649+05:30	\N	\N	\N	\N	\N
8505b0d3-a58b-438a-a7e6-5fa6f3c24464	90	UMWALIMU SACCO	FLUTTERWAVE	\N	RWF	\N	\N	RW	\N	\N	\N	ACTIVE	2026-10-26 21:04:55.438491+05:30	2026-10-26 21:04:55.438491+05:30	\N	\N	\N	\N	\N
5c2de04f-1763-4e86-9cb1-21c7e9e6e894	RW750000	Banque Rwandaise de Developpement	FLUTTERWAVE	\N	RWF	\N	\N	RW	\N	\N	\N	ACTIVE	2026-10-26 21:04:55.440489+05:30	2026-10-26 21:04:55.440489+05:30	\N	\N	\N	\N	\N
5d1eef36-9d50-46e4-a51b-b22a50d863a6	RW130000	Cogebanque	FLUTTERWAVE	\N	RWF	\N	\N	RW	\N	\N	\N	ACTIVE	2026-10-26 21:04:55.443492+05:30	2026-10-26 21:04:55.443492+05:30	\N	\N	\N	\N	\N
f2fbb1c4-e97d-4e5c-b2a2-27bd92f37d7a	32	RIM Ltd	FLUTTERWAVE	\N	RWF	\N	\N	RW	\N	\N	\N	ACTIVE	2026-10-26 21:04:55.445493+05:30	2026-10-26 21:04:55.445493+05:30	\N	\N	\N	\N	\N
55519c2e-912c-42c4-9a72-fa13e13c4a5a	21	Letshego Rwanda Ltd	FLUTTERWAVE	\N	RWF	\N	\N	RW	\N	\N	\N	ACTIVE	2026-10-26 21:04:55.447489+05:30	2026-10-26 21:04:55.447489+05:30	\N	\N	\N	\N	\N
5aabb242-8c93-486f-b8d7-25ddc80dae7b	22	Atlantique Microfinance Plc	FLUTTERWAVE	\N	RWF	\N	\N	RW	\N	\N	\N	ACTIVE	2026-10-26 21:04:55.449502+05:30	2026-10-26 21:04:55.449502+05:30	\N	\N	\N	\N	\N
17f9fd90-0eec-4704-9924-bf785072bc79	23	Umutanguha Finance Company Plc	FLUTTERWAVE	\N	RWF	\N	\N	RW	\N	\N	\N	ACTIVE	2026-10-26 21:04:55.451489+05:30	2026-10-26 21:04:55.451489+05:30	\N	\N	\N	\N	\N
6e5d95be-7105-414a-9859-4e783f13f9f7	24	Duterimbere-IMF Plc	FLUTTERWAVE	\N	RWF	\N	\N	RW	\N	\N	\N	ACTIVE	2026-10-26 21:04:55.452488+05:30	2026-10-26 21:04:55.452488+05:30	\N	\N	\N	\N	\N
f54be7fb-1799-4599-8e32-59e7d2c7a568	26	Goshen Finance Plc	FLUTTERWAVE	\N	RWF	\N	\N	RW	\N	\N	\N	ACTIVE	2026-10-26 21:04:55.454488+05:30	2026-10-26 21:04:55.454488+05:30	\N	\N	\N	\N	\N
8e6fd6f0-ce0a-4be7-8bf8-4c692d3d3d35	28	Vision Fund Plc	FLUTTERWAVE	\N	RWF	\N	\N	RW	\N	\N	\N	ACTIVE	2026-10-26 21:04:55.456488+05:30	2026-10-26 21:04:55.456488+05:30	\N	\N	\N	\N	\N
2e1756c0-2926-4e30-b4e4-6016beee35cb	29	Financial Safety Co Plc	FLUTTERWAVE	\N	RWF	\N	\N	RW	\N	\N	\N	ACTIVE	2026-10-26 21:04:55.459494+05:30	2026-10-26 21:04:55.459494+05:30	\N	\N	\N	\N	\N
0784bae7-504d-4ea9-959e-f197ae0eae60	31	Inkunga Finance Plc	FLUTTERWAVE	\N	RWF	\N	\N	RW	\N	\N	\N	ACTIVE	2026-10-26 21:04:55.461489+05:30	2026-10-26 21:04:55.461489+05:30	\N	\N	\N	\N	\N
2aac74d3-f39c-483b-8ec2-11bd08191083	33	MUGANGA SACCO	FLUTTERWAVE	\N	RWF	\N	\N	RW	\N	\N	\N	ACTIVE	2026-10-26 21:04:55.464489+05:30	2026-10-26 21:04:55.464489+05:30	\N	\N	\N	\N	\N
75a6027f-de13-4989-b5fb-1bb01b50e1de	MTN	MTN	FLUTTERWAVE	\N	RWF	\N	\N	RW	\N	\N	\N	ACTIVE	2026-10-26 21:04:55.46649+05:30	2026-10-26 21:04:55.46649+05:30	\N	\N	\N	\N	\N
2b84aeff-8121-4af6-8069-bfa90cb221b6	FNB	First National Bank	FLUTTERWAVE	\N	ZAR	\N	\N	ZA	\N	\N	\N	ACTIVE	2026-10-26 21:05:00.184629+05:30	2026-10-26 21:05:00.184629+05:30	\N	\N	\N	\N	\N
ca13c941-6c47-4a5a-8e39-6ae63f70d554	NedBank	Nedbank Limited	FLUTTERWAVE	\N	ZAR	\N	\N	ZA	\N	\N	\N	ACTIVE	2026-10-26 21:05:00.186629+05:30	2026-10-26 21:05:00.186629+05:30	\N	\N	\N	\N	\N
89faaeed-d7b9-417a-ab59-534ab15a086b	ABSA	ABSA	FLUTTERWAVE	\N	ZAR	\N	\N	ZA	\N	\N	\N	ACTIVE	2026-10-26 21:05:00.188629+05:30	2026-10-26 21:05:00.188629+05:30	\N	\N	\N	\N	\N
937b0f07-b1e9-4762-946f-a7cfdb12a386	Access	Access	FLUTTERWAVE	\N	ZAR	\N	\N	ZA	\N	\N	\N	ACTIVE	2026-10-26 21:05:00.189631+05:30	2026-10-26 21:05:00.189631+05:30	\N	\N	\N	\N	\N
17bb35d6-bf88-477a-a2a6-38dab8935a6f	Standard	Standard Bank	FLUTTERWAVE	\N	ZAR	\N	\N	ZA	\N	\N	\N	ACTIVE	2026-10-26 21:05:00.193636+05:30	2026-10-26 21:05:00.193636+05:30	\N	\N	\N	\N	\N
a862c65e-aa0b-4fa8-af3d-956255c9411b	Capitec	Capitec Bank	FLUTTERWAVE	\N	ZAR	\N	\N	ZA	\N	\N	\N	ACTIVE	2026-10-26 21:05:00.195651+05:30	2026-10-26 21:05:00.195651+05:30	\N	\N	\N	\N	\N
37314343-3d59-4db4-9930-0e86286e0c94	Investec	Investec Bank	FLUTTERWAVE	\N	ZAR	\N	\N	ZA	\N	\N	\N	ACTIVE	2026-10-26 21:05:00.197632+05:30	2026-10-26 21:05:00.197632+05:30	\N	\N	\N	\N	\N
c30c04dd-7363-4c9b-a25f-6180b55efa05	AfricanBank	African Bank	FLUTTERWAVE	\N	ZAR	\N	\N	ZA	\N	\N	\N	ACTIVE	2026-10-26 21:05:00.19963+05:30	2026-10-26 21:05:00.19963+05:30	\N	\N	\N	\N	\N
63516052-aa55-46cb-9fde-d5106918501e	OldMutualMoney	Old Mutual Money Account	FLUTTERWAVE	\N	ZAR	\N	\N	ZA	\N	\N	\N	ACTIVE	2026-10-26 21:05:00.201629+05:30	2026-10-26 21:05:00.201629+05:30	\N	\N	\N	\N	\N
69dc2fd1-4711-4da8-8c94-3529f8fa40f2	Bidvest	Bidvest Bank	FLUTTERWAVE	\N	ZAR	\N	\N	ZA	\N	\N	\N	ACTIVE	2026-10-26 21:05:00.203628+05:30	2026-10-26 21:05:00.203628+05:30	\N	\N	\N	\N	\N
ddc22fce-fa1b-48db-b8cb-4993a8efafdd	DiscoveryBank	Discovery Bank	FLUTTERWAVE	\N	ZAR	\N	\N	ZA	\N	\N	\N	ACTIVE	2026-10-26 21:05:00.205636+05:30	2026-10-26 21:05:00.205636+05:30	\N	\N	\N	\N	\N
0cbafd3b-112e-4fc9-9b41-edcfde73bed2	BNY	The Bank of New York Mellon	FLUTTERWAVE	\N	ZAR	\N	\N	ZA	\N	\N	\N	ACTIVE	2026-10-26 21:05:00.206629+05:30	2026-10-26 21:05:00.206629+05:30	\N	\N	\N	\N	\N
9005137b-765a-47f4-88cf-e6883eef02f1	Tyme	TYME	FLUTTERWAVE	\N	ZAR	\N	\N	ZA	\N	\N	\N	ACTIVE	2026-10-26 21:05:00.209636+05:30	2026-10-26 21:05:00.209636+05:30	\N	\N	\N	\N	\N
e8d4acc1-a6a7-42fe-8c85-0b5dcfd3663c	Merchantile	Mercantile Bank	FLUTTERWAVE	\N	ZAR	\N	\N	ZA	\N	\N	\N	ACTIVE	2026-10-26 21:05:00.211631+05:30	2026-10-26 21:05:00.211631+05:30	\N	\N	\N	\N	\N
9d828f5d-48e1-42c7-ae27-ec9b6ca676ee	windhoek	Windhoek Bank	FLUTTERWAVE	\N	ZAR	\N	\N	ZA	\N	\N	\N	ACTIVE	2026-10-26 21:05:00.213631+05:30	2026-10-26 21:05:00.213631+05:30	\N	\N	\N	\N	\N
35eebe84-9843-466d-82e3-c6cf684e007a	Afribank	Afribank	FLUTTERWAVE	\N	ZAR	\N	\N	ZA	\N	\N	\N	ACTIVE	2026-10-26 21:05:00.215645+05:30	2026-10-26 21:05:00.215645+05:30	\N	\N	\N	\N	\N
c67b306f-4e44-4dbc-80f2-23b0d8d02f49	Grindrod	Grindrod	FLUTTERWAVE	\N	ZAR	\N	\N	ZA	\N	\N	\N	ACTIVE	2026-10-26 21:05:00.21763+05:30	2026-10-26 21:05:00.21763+05:30	\N	\N	\N	\N	\N
4f60ed7d-a0ad-4ab7-b5c1-59abdce5497a	Ubank	Ubank	FLUTTERWAVE	\N	ZAR	\N	\N	ZA	\N	\N	\N	ACTIVE	2026-10-26 21:05:00.219628+05:30	2026-10-26 21:05:00.219628+05:30	\N	\N	\N	\N	\N
d080ceb6-4d3c-4040-9615-ca87721b332d	Imperial	Imperial	FLUTTERWAVE	\N	ZAR	\N	\N	ZA	\N	\N	\N	ACTIVE	2026-10-26 21:05:00.220632+05:30	2026-10-26 21:05:00.220632+05:30	\N	\N	\N	\N	\N
a3d20f51-7c29-4099-b629-714b58d3ec56	HSBC	HSBC	FLUTTERWAVE	\N	ZAR	\N	\N	ZA	\N	\N	\N	ACTIVE	2026-10-26 21:05:00.222629+05:30	2026-10-26 21:05:00.222629+05:30	\N	\N	\N	\N	\N
40480f8f-c5d0-4abd-9b0e-8becfd9debb1	Sasfin	Sasfin	FLUTTERWAVE	\N	ZAR	\N	\N	ZA	\N	\N	\N	ACTIVE	2026-10-26 21:05:00.225633+05:30	2026-10-26 21:05:00.225633+05:30	\N	\N	\N	\N	\N
0748253b-65be-46b5-8845-7d810ce9eb64	CI106	AccSouth Sudan Bank	FLUTTERWAVE	\N	XOF	\N	\N	CI	\N	\N	\N	ACTIVE	2026-10-26 21:05:04.629402+05:30	2026-10-26 21:05:04.629402+05:30	\N	\N	\N	\N	\N
ebd6f23b-bb9c-431e-b5ce-438d87e5dbf7	CI034	BACI - Banque Atlantique Côte dIvoire	FLUTTERWAVE	\N	XOF	\N	\N	CI	\N	\N	\N	ACTIVE	2026-10-26 21:05:04.63141+05:30	2026-10-26 21:05:04.63141+05:30	\N	\N	\N	\N	\N
78d58583-dbdc-4974-ae2b-2fbc71c44838	CI032	Bank Of Africa	FLUTTERWAVE	\N	XOF	\N	\N	CI	\N	\N	\N	ACTIVE	2026-10-26 21:05:04.633404+05:30	2026-10-26 21:05:04.633404+05:30	\N	\N	\N	\N	\N
06d018be-0424-42cc-a205-b6af3f1469bc	CI180	BANQUE DE L UNION	FLUTTERWAVE	\N	XOF	\N	\N	CI	\N	\N	\N	ACTIVE	2026-10-26 21:05:04.635405+05:30	2026-10-26 21:05:04.635405+05:30	\N	\N	\N	\N	\N
90e1cddf-10e9-46f2-9e55-43ea7bd08815	CI650	BANQUE DU TRESOR COTE DIVOIRE	FLUTTERWAVE	\N	XOF	\N	\N	CI	\N	\N	\N	ACTIVE	2026-10-26 21:05:04.636892+05:30	2026-10-26 21:05:04.636892+05:30	\N	\N	\N	\N	\N
5027ff3e-0fbe-4800-85d4-85cdc4e823a9	CI148100	Banque Internat pour le Com et lInd de	FLUTTERWAVE	\N	XOF	\N	\N	CI	\N	\N	\N	ACTIVE	2026-10-26 21:05:04.63996+05:30	2026-10-26 21:05:04.63996+05:30	\N	\N	\N	\N	\N
067cae60-55ad-4ccd-ab56-b7789e7b1b93	CI188	BANQUE MALIENNE DE SOLIDARITE	FLUTTERWAVE	\N	XOF	\N	\N	CI	\N	\N	\N	ACTIVE	2026-10-26 21:05:04.641924+05:30	2026-10-26 21:05:04.641924+05:30	\N	\N	\N	\N	\N
98507172-1431-4007-95bc-082ab5850b1c	CI114	BFA - Banque Financement Agriculture	FLUTTERWAVE	\N	XOF	\N	\N	CI	\N	\N	\N	ACTIVE	2026-10-26 21:05:04.644927+05:30	2026-10-26 21:05:04.644927+05:30	\N	\N	\N	\N	\N
d9b78e68-6107-45d4-b1c6-4bd0561d0c41	CI162	BGFI BANK	FLUTTERWAVE	\N	XOF	\N	\N	CI	\N	\N	\N	ACTIVE	2026-10-26 21:05:04.646929+05:30	2026-10-26 21:05:04.646929+05:30	\N	\N	\N	\N	\N
b5ceda9c-f23e-4396-8190-e08bb8c61ecb	CI068	BHCI - Banque Habitat de Côte dIvoire	FLUTTERWAVE	\N	XOF	\N	\N	CI	\N	\N	\N	ACTIVE	2026-10-26 21:05:04.648938+05:30	2026-10-26 21:05:04.648938+05:30	\N	\N	\N	\N	\N
ab888707-bded-4fa7-aa1c-0ffb1d1be322	CI042	BIAO	FLUTTERWAVE	\N	XOF	\N	\N	CI	\N	\N	\N	ACTIVE	2026-10-26 21:05:04.650928+05:30	2026-10-26 21:05:04.650928+05:30	\N	\N	\N	\N	\N
3a15101c-a08d-4515-b127-77ddb71eabf5	CI006	BICICI	FLUTTERWAVE	\N	XOF	\N	\N	CI	\N	\N	\N	ACTIVE	2026-10-26 21:05:04.651924+05:30	2026-10-26 21:05:04.651924+05:30	\N	\N	\N	\N	\N
d409cd84-68a2-4f17-a8e8-847de7998d9f	CI092	BNI - Banque Nationale dInvestissement	FLUTTERWAVE	\N	XOF	\N	\N	CI	\N	\N	\N	ACTIVE	2026-10-26 21:05:04.653928+05:30	2026-10-26 21:05:04.653928+05:30	\N	\N	\N	\N	\N
42d99aa7-ad8a-4c93-9b98-c4036c835efe	CI131	Bridge Bank Group - Côte dIvoire	FLUTTERWAVE	\N	XOF	\N	\N	CI	\N	\N	\N	ACTIVE	2026-10-26 21:05:04.655927+05:30	2026-10-26 21:05:04.655927+05:30	\N	\N	\N	\N	\N
44be16ab-267b-4bc3-a7bc-ad73c8f30269	CI154	BSIC Bank	FLUTTERWAVE	\N	XOF	\N	\N	CI	\N	\N	\N	ACTIVE	2026-10-26 21:05:04.65877+05:30	2026-10-26 21:05:04.65877+05:30	\N	\N	\N	\N	\N
85916c19-15ee-4957-a17b-0b65d252b416	CI118	Citibank	FLUTTERWAVE	\N	XOF	\N	\N	CI	\N	\N	\N	ACTIVE	2026-10-26 21:05:04.660322+05:30	2026-10-26 21:05:04.660322+05:30	\N	\N	\N	\N	\N
9585ee82-bdcc-4ce7-a3fc-304f5cab7483	CI155	CNCE - Caisse Nat des Caisses Epargne	FLUTTERWAVE	\N	XOF	\N	\N	CI	\N	\N	\N	ACTIVE	2026-10-26 21:05:04.662362+05:30	2026-10-26 21:05:04.662362+05:30	\N	\N	\N	\N	\N
b667f87e-3cf1-467a-9627-330abecc1a99	CI071	COFIPA Investment Bank	FLUTTERWAVE	\N	XOF	\N	\N	CI	\N	\N	\N	ACTIVE	2026-10-26 21:05:04.664352+05:30	2026-10-26 21:05:04.664352+05:30	\N	\N	\N	\N	\N
a8031a96-55b1-4acf-b9f0-035ce2b7f782	CI166	CORIS BANK	FLUTTERWAVE	\N	XOF	\N	\N	CI	\N	\N	\N	ACTIVE	2026-10-26 21:05:04.666377+05:30	2026-10-26 21:05:04.666377+05:30	\N	\N	\N	\N	\N
0fd0ecdc-c543-40a1-9620-d11367e29208	CI158	Diamond Bank Côte dIvoire	FLUTTERWAVE	\N	XOF	\N	\N	CI	\N	\N	\N	ACTIVE	2026-10-26 21:05:04.668387+05:30	2026-10-26 21:05:04.668387+05:30	\N	\N	\N	\N	\N
3ddc11dd-26a6-4a40-a2a5-1b369ea0deef	CI059	Ecobank	FLUTTERWAVE	\N	XOF	\N	\N	CI	\N	\N	\N	ACTIVE	2026-10-26 21:05:04.671296+05:30	2026-10-26 21:05:04.671296+05:30	\N	\N	\N	\N	\N
a224aad2-6922-4f44-8f23-2168569a94e7	CI163	GT Bank Cote d Ivoire	FLUTTERWAVE	\N	XOF	\N	\N	CI	\N	\N	\N	ACTIVE	2026-10-26 21:05:04.673293+05:30	2026-10-26 21:05:04.673293+05:30	\N	\N	\N	\N	\N
adec86c6-013a-4768-83a0-4d0ddf6af7d4	CI121	ORABANK	FLUTTERWAVE	\N	XOF	\N	\N	CI	\N	\N	\N	ACTIVE	2026-10-26 21:05:04.674293+05:30	2026-10-26 21:05:04.674293+05:30	\N	\N	\N	\N	\N
898c67ce-7b62-4940-8d98-77edb7dee705	CI008	SGBCI-Societe Generale de Banques	FLUTTERWAVE	\N	XOF	\N	\N	CI	\N	\N	\N	ACTIVE	2026-10-26 21:05:04.676295+05:30	2026-10-26 21:05:04.676295+05:30	\N	\N	\N	\N	\N
7903c750-af2a-407d-8af1-61c37a163c4b	CI007	SIB - Société Ivoirienne de Banque	FLUTTERWAVE	\N	XOF	\N	\N	CI	\N	\N	\N	ACTIVE	2026-10-26 21:05:04.678293+05:30	2026-10-26 21:05:04.678293+05:30	\N	\N	\N	\N	\N
eb0d53ae-57a4-4b1a-a5ca-51234dff478d	CI097	Standard Chartered Bank	FLUTTERWAVE	\N	XOF	\N	\N	CI	\N	\N	\N	ACTIVE	2026-10-26 21:05:04.680292+05:30	2026-10-26 21:05:04.680292+05:30	\N	\N	\N	\N	\N
1cd3c76d-774d-4f96-98d9-65b08603ccac	CI150	United Bank of Africa	FLUTTERWAVE	\N	XOF	\N	\N	CI	\N	\N	\N	ACTIVE	2026-10-26 21:05:04.682296+05:30	2026-10-26 21:05:04.682296+05:30	\N	\N	\N	\N	\N
7beaf686-04ba-4abe-9ebe-a5bca68f46dd	CI112	Versus Bank	FLUTTERWAVE	\N	XOF	\N	\N	CI	\N	\N	\N	ACTIVE	2026-10-26 21:05:04.684295+05:30	2026-10-26 21:05:04.684295+05:30	\N	\N	\N	\N	\N
9de6d6e9-42a3-4f64-b24b-b89bbeaf6191	FMM	Mobile Money	FLUTTERWAVE	\N	XOF	\N	\N	CI	\N	\N	\N	ACTIVE	2026-10-26 21:05:04.685308+05:30	2026-10-26 21:05:04.685308+05:30	\N	\N	\N	\N	\N
e22c6d3f-33ff-462a-9c3c-72ce3083258d	wave	WAVE	FLUTTERWAVE	\N	XOF	\N	\N	CI	\N	\N	\N	ACTIVE	2026-10-26 21:05:04.687318+05:30	2026-10-26 21:05:04.687318+05:30	\N	\N	\N	\N	\N
814bc143-d24c-4f36-bbe5-1799c1e7d60f	SN100	Bank Of Africa	FLUTTERWAVE	\N	XOF	\N	\N	SN	\N	\N	\N	ACTIVE	2026-10-26 21:05:10.731154+05:30	2026-10-26 21:05:10.731154+05:30	\N	\N	\N	\N	\N
65cf926e-e575-4356-98ef-076c606d9cc9	SN191	BANQUE DE DAKAR	FLUTTERWAVE	\N	XOF	\N	\N	SN	\N	\N	\N	ACTIVE	2026-10-26 21:05:10.733156+05:30	2026-10-26 21:05:10.733156+05:30	\N	\N	\N	\N	\N
3910bb78-e792-42a6-bee7-1321a416e73d	SN039	BHS	FLUTTERWAVE	\N	XOF	\N	\N	SN	\N	\N	\N	ACTIVE	2026-10-26 21:05:10.735156+05:30	2026-10-26 21:05:10.735156+05:30	\N	\N	\N	\N	\N
12167db1-76d0-4947-8559-21cc17192efb	SN010	BICIS	FLUTTERWAVE	\N	XOF	\N	\N	SN	\N	\N	\N	ACTIVE	2026-10-26 21:05:10.737164+05:30	2026-10-26 21:05:10.737164+05:30	\N	\N	\N	\N	\N
6868afc4-5212-41c3-aa4e-839b97c73928	SN117	BIMAO	FLUTTERWAVE	\N	XOF	\N	\N	SN	\N	\N	\N	ACTIVE	2026-10-26 21:05:10.740155+05:30	2026-10-26 21:05:10.740155+05:30	\N	\N	\N	\N	\N
8440d474-a715-4f95-bd03-927e3d2e45dd	SN169	BNDE SNigeriaabonL	FLUTTERWAVE	\N	XOF	\N	\N	SN	\N	\N	\N	ACTIVE	2026-10-26 21:05:10.741154+05:30	2026-10-26 21:05:10.741154+05:30	\N	\N	\N	\N	\N
ab5e1556-2be0-48af-9628-381f6b2e94bf	SN144	BRM	FLUTTERWAVE	\N	XOF	\N	\N	SN	\N	\N	\N	ACTIVE	2026-10-26 21:05:10.744157+05:30	2026-10-26 21:05:10.744157+05:30	\N	\N	\N	\N	\N
c4831ef5-40a2-45d0-a327-74ee9061d433	SN125	BRS	FLUTTERWAVE	\N	XOF	\N	\N	SN	\N	\N	\N	ACTIVE	2026-10-26 21:05:10.746155+05:30	2026-10-26 21:05:10.746155+05:30	\N	\N	\N	\N	\N
f203f663-b045-467b-b39c-3dd6bad4da2e	SN111	BSIC Bank	FLUTTERWAVE	\N	XOF	\N	\N	SN	\N	\N	\N	ACTIVE	2026-10-26 21:05:10.748156+05:30	2026-10-26 21:05:10.748156+05:30	\N	\N	\N	\N	\N
577fbac6-cdc8-4d1e-9a92-ec9ffd577c02	SN012	CBAO Bank	FLUTTERWAVE	\N	XOF	\N	\N	SN	\N	\N	\N	ACTIVE	2026-10-26 21:05:10.750154+05:30	2026-10-26 21:05:10.750154+05:30	\N	\N	\N	\N	\N
0506be74-879a-4897-9e6c-237edf0f1f69	SN107	CCP	FLUTTERWAVE	\N	XOF	\N	\N	SN	\N	\N	\N	ACTIVE	2026-10-26 21:05:10.752184+05:30	2026-10-26 21:05:10.752184+05:30	\N	\N	\N	\N	\N
345f8c32-0a01-453b-a15f-a3dc5085188e	SN060	CLS	FLUTTERWAVE	\N	XOF	\N	\N	SN	\N	\N	\N	ACTIVE	2026-10-26 21:05:10.754153+05:30	2026-10-26 21:05:10.754153+05:30	\N	\N	\N	\N	\N
9f37f997-6e86-4739-aa6d-727381309732	SN048	CNCAS	FLUTTERWAVE	\N	XOF	\N	\N	SN	\N	\N	\N	ACTIVE	2026-10-26 21:05:10.756153+05:30	2026-10-26 21:05:10.756153+05:30	\N	\N	\N	\N	\N
3c525d5b-476a-4ea1-8efd-329ae2b694d2	SN156	Crédit International du Sénégal	FLUTTERWAVE	\N	XOF	\N	\N	SN	\N	\N	\N	ACTIVE	2026-10-26 21:05:10.758154+05:30	2026-10-26 21:05:10.758154+05:30	\N	\N	\N	\N	\N
c9a13565-9f65-472a-b4de-445ea22f58a2	SN159	Diamond Bank	FLUTTERWAVE	\N	XOF	\N	\N	SN	\N	\N	\N	ACTIVE	2026-10-26 21:05:10.76116+05:30	2026-10-26 21:05:10.76116+05:30	\N	\N	\N	\N	\N
21996719-c2ed-49e9-88ad-ed5e58b037be	SN094000	Ecobank	FLUTTERWAVE	\N	XOF	\N	\N	SN	\N	\N	\N	ACTIVE	2026-10-26 21:05:10.763163+05:30	2026-10-26 21:05:10.763163+05:30	\N	\N	\N	\N	\N
3e5e12a8-8d6d-4f89-ab96-aaba0e8b1597	SN140	ICB	FLUTTERWAVE	\N	XOF	\N	\N	SN	\N	\N	\N	ACTIVE	2026-10-26 21:05:10.765154+05:30	2026-10-26 21:05:10.765154+05:30	\N	\N	\N	\N	\N
f00b7bce-bde6-4083-b595-2c68671e61c8	SN175	ORABANK SNigeriaabonL	FLUTTERWAVE	\N	XOF	\N	\N	SN	\N	\N	\N	ACTIVE	2026-10-26 21:05:10.767169+05:30	2026-10-26 21:05:10.767169+05:30	\N	\N	\N	\N	\N
750f7aa5-1d8e-4c14-8993-98743043921b	SN011	SGBS	FLUTTERWAVE	\N	XOF	\N	\N	SN	\N	\N	\N	ACTIVE	2026-10-26 21:05:10.769153+05:30	2026-10-26 21:05:10.769153+05:30	\N	\N	\N	\N	\N
233e3942-206f-49c6-a846-73fc4b4756d0	SN153	United Bank of Africa	FLUTTERWAVE	\N	XOF	\N	\N	SN	\N	\N	\N	ACTIVE	2026-10-26 21:05:10.772177+05:30	2026-10-26 21:05:10.772177+05:30	\N	\N	\N	\N	\N
b8831da0-b13f-4b63-b1a2-c339b787a115	ORANGEMONEY	Orange Money	FLUTTERWAVE	\N	XOF	\N	\N	SN	\N	\N	\N	ACTIVE	2026-10-26 21:05:10.774154+05:30	2026-10-26 21:05:10.774154+05:30	\N	\N	\N	\N	\N
a32a1902-e73a-4736-a4c0-aeba78319db5	EMONEY	E-Money	FLUTTERWAVE	\N	XOF	\N	\N	SN	\N	\N	\N	ACTIVE	2026-10-26 21:05:10.777176+05:30	2026-10-26 21:05:10.778153+05:30	\N	\N	\N	\N	\N
c3aee5c4-1319-4d01-8dba-999f6a92fdb7	FREEMONEY	Free-Money	FLUTTERWAVE	\N	XOF	\N	\N	SN	\N	\N	\N	ACTIVE	2026-10-26 21:05:10.781153+05:30	2026-10-26 21:05:10.781153+05:30	\N	\N	\N	\N	\N
9c5bdbe1-20de-401e-abff-7a0d0f7515ef	WAVE	WAVE	FLUTTERWAVE	\N	XOF	\N	\N	SN	\N	\N	\N	ACTIVE	2026-10-26 21:05:10.783155+05:30	2026-10-26 21:05:10.783155+05:30	\N	\N	\N	\N	\N
09c2c70a-9666-461c-88f6-1170eda7fa63	20548600	CBAO Groupe Attijariwafa Bank	FLUTTERWAVE	\N	XOF	\N	\N	SN	\N	\N	\N	ACTIVE	2026-10-26 21:05:10.785154+05:30	2026-10-26 21:05:10.785154+05:30	\N	\N	\N	\N	\N
aae5e889-bf5b-4494-afb0-e3ddecbc40e2	CM10005	AFRILAND FIRST BANK	FLUTTERWAVE	\N	XAF	\N	\N	CM	\N	\N	\N	ACTIVE	2026-10-26 21:05:14.871046+05:30	2026-10-26 21:05:14.871046+05:30	\N	\N	\N	\N	\N
c8dfcc29-4b55-4463-b9dc-39d58c06624d	CM10034	BANQUE ATLANTIQUE DU CAMEROUN	FLUTTERWAVE	\N	XAF	\N	\N	CM	\N	\N	\N	ACTIVE	2026-10-26 21:05:14.873044+05:30	2026-10-26 21:05:14.873044+05:30	\N	\N	\N	\N	\N
413cee2e-6b5a-48f4-a02b-6db66ab4c3f0	CM10036	BANQUE DES PME	FLUTTERWAVE	\N	XAF	\N	\N	CM	\N	\N	\N	ACTIVE	2026-10-26 21:05:14.877045+05:30	2026-10-26 21:05:14.877045+05:30	\N	\N	\N	\N	\N
fcf888ef-26b7-4ca1-87a3-c4da140df014	CM10001	BANQUE INTERNATIONALE DU CAMEROUN POUR L'EPARGNE ET LE CREDIT	FLUTTERWAVE	\N	XAF	\N	\N	CM	\N	\N	\N	ACTIVE	2026-10-26 21:05:14.879047+05:30	2026-10-26 21:05:14.879047+05:30	\N	\N	\N	\N	\N
ad58a956-5363-4f52-89d8-a78a43c8f5bb	CM10035	BGFI BANK CAMEROUN	FLUTTERWAVE	\N	XAF	\N	\N	CM	\N	\N	\N	ACTIVE	2026-10-26 21:05:14.881047+05:30	2026-10-26 21:05:14.881047+05:30	\N	\N	\N	\N	\N
324d7b3e-403a-4dd8-804d-4b72c0546dcb	CM10007	CITIBANK	FLUTTERWAVE	\N	XAF	\N	\N	CM	\N	\N	\N	ACTIVE	2026-10-26 21:05:14.883051+05:30	2026-10-26 21:05:14.883051+05:30	\N	\N	\N	\N	\N
b30a9c24-78b9-4a80-bafb-b27fea6495d8	CM10008	COMMERCIAL BANK CAMEROUN	FLUTTERWAVE	\N	XAF	\N	\N	CM	\N	\N	\N	ACTIVE	2026-10-26 21:05:14.885047+05:30	2026-10-26 21:05:14.885047+05:30	\N	\N	\N	\N	\N
4947bb0d-41cb-4a7c-b27c-8363f3a45034	CM10019	CREDIT FONCIER DU CAMEROUN	FLUTTERWAVE	\N	XAF	\N	\N	CM	\N	\N	\N	ACTIVE	2026-10-26 21:05:14.887045+05:30	2026-10-26 21:05:14.887045+05:30	\N	\N	\N	\N	\N
ba1f3c49-7a0d-4879-b1bf-2756b4bac5a0	CM029000	ECOBANK CAMEROUN	FLUTTERWAVE	\N	XAF	\N	\N	CM	\N	\N	\N	ACTIVE	2026-10-26 21:05:14.889047+05:30	2026-10-26 21:05:14.889047+05:30	\N	\N	\N	\N	\N
bd91b3a5-6f8d-4620-ad9f-c01319706ba3	CM10025	NATIONAL FINANCIAL CREDIT BANK	FLUTTERWAVE	\N	XAF	\N	\N	CM	\N	\N	\N	ACTIVE	2026-10-26 21:05:14.891047+05:30	2026-10-26 21:05:14.891047+05:30	\N	\N	\N	\N	\N
2eb9c744-f03f-4803-bf50-9cb3c891ce03	CM10004	STANDARD CHARTERED BANK	FLUTTERWAVE	\N	XAF	\N	\N	CM	\N	\N	\N	ACTIVE	2026-10-26 21:05:14.894047+05:30	2026-10-26 21:05:14.894047+05:30	\N	\N	\N	\N	\N
24590986-ded5-4b3d-ab03-84795f4722e7	CM10023	UNION BANK CAMEROUN	FLUTTERWAVE	\N	XAF	\N	\N	CM	\N	\N	\N	ACTIVE	2026-10-26 21:05:14.896045+05:30	2026-10-26 21:05:14.896045+05:30	\N	\N	\N	\N	\N
af926f85-bcf6-453e-8932-25ae80cc6078	CM10033	UNITED BANK OF AFRICA	FLUTTERWAVE	\N	XAF	\N	\N	CM	\N	\N	\N	ACTIVE	2026-10-26 21:05:14.898048+05:30	2026-10-26 21:05:14.898048+05:30	\N	\N	\N	\N	\N
71e13233-76a8-4605-ac65-145e2ef3c33a	EUMOBILE	EUMOBILE	FLUTTERWAVE	\N	XAF	\N	\N	CM	\N	\N	\N	ACTIVE	2026-10-26 21:05:14.900045+05:30	2026-10-26 21:05:14.900045+05:30	\N	\N	\N	\N	\N
04de20f5-5c0d-442c-be4c-aa93fed139f8	orangemoney	Orange Money	FLUTTERWAVE	\N	XAF	\N	\N	CM	\N	\N	\N	ACTIVE	2026-10-26 21:05:14.902049+05:30	2026-10-26 21:05:14.902049+05:30	\N	\N	\N	\N	\N
390e88c3-7335-4a43-8f7e-934a30ac6c15	MTN	MTN	FLUTTERWAVE	\N	XAF	\N	\N	CM	\N	\N	\N	ACTIVE	2026-10-26 21:05:14.904046+05:30	2026-10-26 21:05:14.904046+05:30	\N	\N	\N	\N	\N
0ca41cf6-8d03-4eb3-81ae-1f006dc31cea	YUP	YUP	FLUTTERWAVE	\N	XAF	\N	\N	CM	\N	\N	\N	ACTIVE	2026-10-26 21:05:14.906046+05:30	2026-10-26 21:05:14.906046+05:30	\N	\N	\N	\N	\N
18b7a0f5-8865-44a7-b682-72fa71b5f206	BICEC	BICEC	FLUTTERWAVE	\N	XAF	\N	\N	CM	\N	\N	\N	ACTIVE	2026-10-26 21:05:14.908047+05:30	2026-10-26 21:05:14.908047+05:30	\N	\N	\N	\N	\N
6e699ae2-e169-4f60-9a7e-5c7205844045	CBC	CBC	FLUTTERWAVE	\N	XAF	\N	\N	CM	\N	\N	\N	ACTIVE	2026-10-26 21:05:14.910049+05:30	2026-10-26 21:05:14.910049+05:30	\N	\N	\N	\N	\N
ecf7ad29-6a53-4861-8745-151db20e00a1	CCA	CCA	FLUTTERWAVE	\N	XAF	\N	\N	CM	\N	\N	\N	ACTIVE	2026-10-26 21:05:14.912046+05:30	2026-10-26 21:05:14.912046+05:30	\N	\N	\N	\N	\N
7c344765-60c3-4fd7-be8d-9772da59147c	UBC	UBC	FLUTTERWAVE	\N	XAF	\N	\N	CM	\N	\N	\N	ACTIVE	2026-10-26 21:05:14.914046+05:30	2026-10-26 21:05:14.914046+05:30	\N	\N	\N	\N	\N
2020edcb-1bd6-45f2-91f2-92c6d186da5e	LAREGIONALE	LAREGIONALE	FLUTTERWAVE	\N	XAF	\N	\N	CM	\N	\N	\N	ACTIVE	2026-10-26 21:05:14.916048+05:30	2026-10-26 21:05:14.916048+05:30	\N	\N	\N	\N	\N
272fefa9-3ee3-462b-8bf7-fc8e85ea7228	040100	GCB Bank Limited	PAYSTACK	\N	GHS	f	\N	GH	Ghana	\N	ghipss	ACTIVE	2026-11-01 05:08:17.109917+05:30	2026-11-01 05:08:17.109917+05:30	\N	\N	\N	\N	\N
0544a322-b170-406b-a252-ae2dfa3c8086	MTN	MTN	PAYSTACK	\N	GHS	f	\N	GH	Ghana	\N	mobile_money	ACTIVE	2026-11-01 05:08:17.124917+05:30	2026-11-01 05:08:17.124917+05:30	\N	\N	\N	\N	\N
e18208df-5422-4b54-956d-9ec6a2a939b7	050100	National Investment Bank Limited	PAYSTACK	\N	GHS	f	\N	GH	Ghana	\N	ghipss	ACTIVE	2026-11-01 05:08:17.127917+05:30	2026-11-01 05:08:17.127917+05:30	\N	\N	\N	\N	\N
17ceef73-82ed-44d1-8c5d-b4b28d390f44	300457	Paystack Limited	PAYSTACK	\N	GHS	f	\N	GH	Ghana	\N	ghipss	ACTIVE	2026-11-01 05:08:17.139916+05:30	2026-11-01 05:08:17.139916+05:30	\N	\N	\N	\N	\N
7e332497-cd7e-4a2a-a504-440049e2d559	090567	Flutterwave MFB	FLUTTERWAVE	\N	NGN	\N	\N	NG	\N	\N	\N	ACTIVE	2026-10-26 21:04:34.032339+05:30	2026-11-29 16:17:39.062811+05:30	\N	\N	\N	\N	\N
16dcf3d2-385f-4342-9f91-f926a330052a	300341	Affinity Ghana Savings and Loans	PAYSTACK	\N	GHS	f	\N	GH	Ghana	\N	ghipss	ACTIVE	2026-11-01 05:08:16.992919+05:30	2026-11-01 05:08:16.992919+05:30	\N	\N	\N	\N	\N
b791c1cb-f505-48c3-ae43-34b9b0815f00	ATL	AirtelTigo	PAYSTACK	\N	GHS	f	\N	GH	Ghana	\N	mobile_money	ACTIVE	2026-11-01 05:08:17.00793+05:30	2026-11-01 05:08:17.008919+05:30	\N	\N	\N	\N	\N
ee1ba0a1-3fd2-41e7-a910-7b7f4db520e9	070101	ARB Apex Bank	PAYSTACK	\N	GHS	f	\N	GH	Ghana	\N	ghipss	ACTIVE	2026-11-01 05:08:17.014922+05:30	2026-11-01 05:08:17.014922+05:30	\N	\N	\N	\N	\N
b66c7a78-dd95-4ba8-b874-23092a708e5a	010100	Bank of Ghana	PAYSTACK	\N	GHS	f	\N	GH	Ghana	\N	ghipss	ACTIVE	2026-11-01 05:08:17.031919+05:30	2026-11-01 05:08:17.031919+05:30	\N	\N	\N	\N	\N
83022f3b-c243-4a01-9597-061d60ccedd3	300335	Best Point Savings & Loans	PAYSTACK	\N	GHS	f	\N	GH	Ghana	\N	ghipss	ACTIVE	2026-11-01 05:08:17.03692+05:30	2026-11-01 05:08:17.03692+05:30	\N	\N	\N	\N	\N
3416da14-0df0-47f4-9846-b5a160722237	300361	Services Integrity Savings and Loans	PAYSTACK	\N	GHS	f	\N	GH	Ghana	\N	ghipss	ACTIVE	2026-11-01 05:08:17.162945+05:30	2026-11-01 05:08:17.163919+05:30	\N	\N	\N	\N	\N
b227c377-ed3b-4958-b292-dc069933156c	100100	Universal Merchant Bank Ghana Limited	PAYSTACK	\N	GHS	f	\N	GH	Ghana	\N	ghipss	ACTIVE	2026-11-01 05:08:17.255936+05:30	2026-11-01 05:08:17.255936+05:30	\N	\N	\N	\N	\N
cbfd149b-0ed9-44a7-9b0f-97f806192331	VOD	Vodafone	PAYSTACK	\N	GHS	f	\N	GH	Ghana	\N	mobile_money	ACTIVE	2026-11-01 05:08:17.259918+05:30	2026-11-01 05:08:17.259918+05:30	\N	\N	\N	\N	\N
6ac26057-8d50-4085-8574-0f3f465961c7	GH_ECOBANK	Ecobank Ghana	PAYSTACK	\N	GHS	t	ECOCGHAC	GH	Ghana	130100	BANK	SUSPENDED	2026-10-23 14:22:17.693286+05:30	2026-10-23 14:22:17.693286+05:30	\N	\N	\N	\N	\N
bee9c056-955a-4162-8736-8a14ef8a4c1e	51455	5TT MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.316568+05:30	2026-11-01 05:08:37.316568+05:30	\N	\N	\N	\N	\N
59f0f293-d3ba-49d4-8bdd-57cbed84c210	40195	78 Finance Company Ltd	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.321573+05:30	2026-11-01 05:08:37.321573+05:30	\N	\N	\N	\N	\N
3ad53005-0480-4132-a666-557b89d06975	090629	9jaPay Microfinance Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.324564+05:30	2026-11-01 05:08:37.324564+05:30	\N	\N	\N	\N	\N
5738331a-fa4f-4794-b607-684849046a19	120001	9mobile 9Payment Service Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.328562+05:30	2026-11-01 05:08:37.328562+05:30	\N	\N	\N	\N	\N
dfb0502c-52ce-4e80-9de2-dcb99ad4c62a	404	Abbey Mortgage Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.331565+05:30	2026-11-01 05:08:37.331565+05:30	\N	\N	\N	\N	\N
a2ce14ec-9ad9-4b47-9552-44584f4f5ed5	51204	Above Only MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.334565+05:30	2026-11-01 05:08:37.334565+05:30	\N	\N	\N	\N	\N
bfd1d305-3641-4380-baa7-590cf1e47d1b	51312	Abulesoro MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.337565+05:30	2026-11-01 05:08:37.337565+05:30	\N	\N	\N	\N	\N
a2955528-6c86-4692-b713-a2a15fd78fd4	044	Access Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.343565+05:30	2026-11-01 05:08:37.343565+05:30	\N	\N	\N	\N	\N
0c77b7c8-8ce1-4101-847a-3df9ea760560	063	Access Bank (Diamond)	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.346564+05:30	2026-11-01 05:08:37.346564+05:30	\N	\N	\N	\N	\N
b4bbdcf0-cfca-4c39-b3b7-23ce84b5b0d8	602	Accion Microfinance Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.349565+05:30	2026-11-01 05:08:37.349565+05:30	\N	\N	\N	\N	\N
00c0e7c1-ce84-43f0-b937-08b29e8c7c78	90102	Adamawa Mortgage Bank Limited	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.353563+05:30	2026-11-01 05:08:37.353563+05:30	\N	\N	\N	\N	\N
e5a3886c-3ff7-4e0a-b04a-45308eb79271	090759	Advancly MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.356564+05:30	2026-11-01 05:08:37.356564+05:30	\N	\N	\N	\N	\N
c61af4c8-07c3-49c5-af21-67f801260b9d	50315	Aella MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.359563+05:30	2026-11-01 05:08:37.359563+05:30	\N	\N	\N	\N	\N
1ec656dd-6260-41c8-a5dc-8db55e4b5a3d	90077	AG Mortgage Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.362563+05:30	2026-11-01 05:08:37.362563+05:30	\N	\N	\N	\N	\N
e09122fd-8d49-4b9b-a56c-5e0ed5a09614	50036	Ahmadu Bello University Microfinance Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.365564+05:30	2026-11-01 05:08:37.365564+05:30	\N	\N	\N	\N	\N
085a4127-9c6d-4070-9eb2-9cdeb5991fa7	120004	Airtel Smartcash PSB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.368566+05:30	2026-11-01 05:08:37.368566+05:30	\N	\N	\N	\N	\N
b5aea0fa-9ac0-4957-8d8f-d9477aa0ab3c	51336	AKU Microfinance Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.371567+05:30	2026-11-01 05:08:37.371567+05:30	\N	\N	\N	\N	\N
3318d228-0561-410e-8a5e-40d1d1c036d0	090561	Akuchukwu Microfinance Bank Limited	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.374565+05:30	2026-11-01 05:08:37.374565+05:30	\N	\N	\N	\N	\N
a0a5f1ea-7de4-4a02-b358-74cbc113bcf0	50055	Al-Barakah Microfinance Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.377565+05:30	2026-11-01 05:08:37.377565+05:30	\N	\N	\N	\N	\N
997761cb-5896-4e5c-bede-4e2c8f68ea9b	035A	ALAT by WEMA	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.380565+05:30	2026-11-01 05:08:37.380565+05:30	\N	\N	\N	\N	\N
878420d8-a8e0-4c59-a3d9-caf6746b1efc	51074	Alert MFB 	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.384565+05:30	2026-11-01 05:08:37.384565+05:30	\N	\N	\N	\N	\N
63522cfc-38d9-4222-adde-bac66ae1a850	280100	Access Bank (Ghana) Plc	PAYSTACK	\N	USD	f	\N	GH	Ghana	\N	ghipss	ACTIVE	2026-11-01 05:08:16.959919+05:30	2026-11-29 16:17:29.438212+05:30	\N	\N	\N	\N	\N
5bbbb5a1-f7c0-4d8e-8e85-20fb37229740	080100	Agricultural Development Bank Plc	PAYSTACK	\N	USD	f	\N	GH	Ghana	\N	ghipss	ACTIVE	2026-11-01 05:08:16.972918+05:30	2026-11-29 16:17:29.498207+05:30	\N	\N	\N	\N	\N
658be952-69be-46bd-ae47-34b832a34592	210100	Bank of Africa Ghana Limited	PAYSTACK	\N	USD	f	\N	GH	Ghana	\N	ghipss	ACTIVE	2026-11-01 05:08:17.020918+05:30	2026-11-29 16:17:29.539208+05:30	\N	\N	\N	\N	\N
5bed09f1-7031-4604-81e0-00f5b6e8faef	140100	CalBank PLC	PAYSTACK	\N	USD	f	\N	GH	Ghana	\N	ghipss	ACTIVE	2026-11-01 05:08:17.042918+05:30	2026-11-29 16:17:29.577207+05:30	\N	\N	\N	\N	\N
3025ae36-b15a-4382-8d68-ad114eb704e1	340100	Consolidated Bank Ghana Limited	PAYSTACK	\N	USD	f	\N	GH	Ghana	\N	ghipss	ACTIVE	2026-11-01 05:08:17.052916+05:30	2026-11-29 16:17:29.608207+05:30	\N	\N	\N	\N	\N
5bcb6a31-1f9d-4eb1-95b5-1d59788c9628	130100	Ecobank Ghana Plc	PAYSTACK	\N	USD	f	\N	GH	Ghana	\N	ghipss	ACTIVE	2026-11-01 05:08:17.065917+05:30	2026-11-29 16:17:29.642207+05:30	\N	\N	\N	\N	\N
5ad60ac2-e68c-4fc8-833f-da98aba3cd67	200100	FBNBank Ghana Limited	PAYSTACK	\N	GHS	f	\N	GH	Ghana	\N	ghipss	ACTIVE	2026-11-01 05:08:17.074917+05:30	2026-11-29 16:17:29.667208+05:30	\N	\N	\N	\N	\N
e8c3a5d1-8add-47ab-aec1-734d567f297a	240100	Fidelity Bank Ghana Limited	PAYSTACK	\N	GHS	f	\N	GH	Ghana	\N	ghipss	ACTIVE	2026-11-01 05:08:17.082918+05:30	2026-11-29 16:17:29.69121+05:30	\N	\N	\N	\N	\N
ae6113cc-99ce-4685-ab30-90441a4b04e3	170100	First Atlantic Bank Limited	PAYSTACK	\N	GHS	f	\N	GH	Ghana	\N	ghipss	ACTIVE	2026-11-01 05:08:17.093918+05:30	2026-11-29 16:17:29.709207+05:30	\N	\N	\N	\N	\N
104f2ae2-95a7-4b43-9e58-34c905caa4f9	330100	First National Bank Ghana Limited	PAYSTACK	\N	GHS	f	\N	GH	Ghana	\N	ghipss	ACTIVE	2026-11-01 05:08:17.101917+05:30	2026-11-29 16:17:29.734208+05:30	\N	\N	\N	\N	\N
3891983c-18f7-4a28-ae63-920f1f87d8cc	230100	Guaranty Trust Bank (Ghana) Limited	PAYSTACK	\N	GHS	f	\N	GH	Ghana	\N	ghipss	ACTIVE	2026-11-01 05:08:17.114917+05:30	2026-11-29 16:17:29.775209+05:30	\N	\N	\N	\N	\N
87eac36d-484b-48c1-b53f-ee89985d3950	360100	OmniBSIC Bank Ghana Limited	PAYSTACK	\N	USD	f	\N	GH	Ghana	\N	ghipss	ACTIVE	2026-11-01 05:08:17.130921+05:30	2026-11-29 16:17:29.804211+05:30	\N	\N	\N	\N	\N
f5aeadb6-4f88-4349-9b8f-e2862f63ad94	180100	Prudential Bank Limited	PAYSTACK	\N	GHS	f	\N	GH	Ghana	\N	ghipss	ACTIVE	2026-11-01 05:08:17.143917+05:30	2026-11-29 16:17:29.834211+05:30	\N	\N	\N	\N	\N
032a26e5-492f-4b6e-83d3-14415aaadfa3	110100	Republic Bank (Ghana) PLC	PAYSTACK	\N	USD	f	\N	GH	Ghana	\N	ghipss	ACTIVE	2026-11-01 05:08:17.151917+05:30	2026-11-29 16:17:29.861207+05:30	\N	\N	\N	\N	\N
8d58d98f-ae06-4b78-9ed5-6813d0a7b004	240092	Sinapi ABA Savings And Loans	PAYSTACK	\N	USD	f	\N	GH	Ghana	\N	ghipss	ACTIVE	2026-11-01 05:08:17.166918+05:30	2026-11-29 16:17:29.920209+05:30	\N	\N	\N	\N	\N
e21a7e1d-085a-4c99-867b-75c34c2da599	090100	Société Générale Ghana Plc	PAYSTACK	\N	USD	f	\N	GH	Ghana	\N	ghipss	ACTIVE	2026-11-01 05:08:17.178918+05:30	2026-11-29 16:17:29.942208+05:30	\N	\N	\N	\N	\N
6eebb244-06cd-4f74-8f8b-9fd9d8aa040d	190100	Stanbic Bank Ghana Limited	PAYSTACK	\N	USD	f	\N	GH	Ghana	\N	ghipss	ACTIVE	2026-11-01 05:08:17.186917+05:30	2026-11-29 16:17:29.96421+05:30	\N	\N	\N	\N	\N
bdb337d4-7a1a-485b-842c-de4c216e47bd	020100	Standard Chartered Bank Ghana Plc	PAYSTACK	\N	USD	f	\N	GH	Ghana	\N	ghipss	ACTIVE	2026-11-01 05:08:17.197916+05:30	2026-11-29 16:17:29.987212+05:30	\N	\N	\N	\N	\N
213f945c-64aa-4d1c-b35a-e4138bb9619d	060100	United Bank for Africa Ghana Limited	PAYSTACK	\N	GHS	f	\N	GH	Ghana	\N	ghipss	ACTIVE	2026-11-01 05:08:17.208918+05:30	2026-11-29 16:17:30.01021+05:30	\N	\N	\N	\N	\N
0869a00f-c2cf-4a2c-b845-07811d2b9d78	120100	Zenith Bank Ghana	PAYSTACK	\N	GHS	f	\N	GH	Ghana	\N	ghipss	ACTIVE	2026-11-01 05:08:17.262942+05:30	2026-11-29 16:17:30.056215+05:30	\N	\N	\N	\N	\N
c3130798-028c-4431-b9d6-feaaaea512b9	50059	ALLWORKERS MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.387566+05:30	2026-11-01 05:08:37.387566+05:30	\N	\N	\N	\N	\N
8180e5ba-4640-41f8-9157-1a69a68f8583	108	Alpha Morgan Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.390563+05:30	2026-11-01 05:08:37.390563+05:30	\N	\N	\N	\N	\N
0d431786-95cd-4b62-82ed-546539c24ece	000304	Alternative bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.395565+05:30	2026-11-01 05:08:37.395565+05:30	\N	\N	\N	\N	\N
ec5ef8b6-3288-4e6b-8284-eca87755a834	40207	Amaanah Non-Interest Finance Company	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.399562+05:30	2026-11-01 05:08:37.399562+05:30	\N	\N	\N	\N	\N
048a31fd-6665-4f8f-bfe0-61eb8c905e5e	50926	Amju Unique MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.402565+05:30	2026-11-01 05:08:37.402565+05:30	\N	\N	\N	\N	\N
be770e86-2973-4cfd-892c-f0279df479ea	50083	Aramoko MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.405565+05:30	2026-11-01 05:08:37.405565+05:30	\N	\N	\N	\N	\N
0dffa403-5190-4382-af29-128ee38c23e6	401	ASO Savings and Loans	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.408565+05:30	2026-11-01 05:08:37.408565+05:30	\N	\N	\N	\N	\N
53f5e5d6-c33e-458d-98ca-e42b1de591b2	90287	ASSET MATRIX MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.410564+05:30	2026-11-01 05:08:37.410564+05:30	\N	\N	\N	\N	\N
1dd7ff00-a643-4aa8-bdf1-50e2ffb24f28	50092	Assets Microfinance Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.413565+05:30	2026-11-01 05:08:37.413565+05:30	\N	\N	\N	\N	\N
a8b4234e-4f8a-4bbe-a271-1624094c2ba3	MFB50094	Astrapolaris MFB LTD	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.416566+05:30	2026-11-01 05:08:37.416566+05:30	\N	\N	\N	\N	\N
276699f5-7ecc-41fa-a4b2-c1cee8efb761	90451	ATBU MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.418565+05:30	2026-11-01 05:08:37.418565+05:30	\N	\N	\N	\N	\N
e15785b7-b95c-4fdc-b2d4-30bff53a7611	090478	AVUENEGBE MICROFINANCE BANK	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.421566+05:30	2026-11-01 05:08:37.421566+05:30	\N	\N	\N	\N	\N
99e98eb5-71f8-41ed-94fb-5ab7a36154be	51351	AWACASH MICROFINANCE BANK	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.424564+05:30	2026-11-01 05:08:37.424564+05:30	\N	\N	\N	\N	\N
919a792d-c5a5-4e7b-a63f-7eb224069155	51337	AZTEC MICROFINANCE BANK LIMITED	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.427564+05:30	2026-11-01 05:08:37.427564+05:30	\N	\N	\N	\N	\N
a0d1d967-7423-4e4c-981e-8811d3dddae8	51229	Bainescredit MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.430565+05:30	2026-11-01 05:08:37.430565+05:30	\N	\N	\N	\N	\N
0072751e-4a99-401c-a2e6-28401aaab2c9	50117	Banc Corp Microfinance Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.432563+05:30	2026-11-01 05:08:37.432563+05:30	\N	\N	\N	\N	\N
8a7d865f-48cc-40e9-a752-dcbb2d1e0e42	90367	BANK OF AGRICULTURE	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.435564+05:30	2026-11-01 05:08:37.435564+05:30	\N	\N	\N	\N	\N
740fde05-4d80-49dc-857f-adc0dfc92360	11072	Bank78 Microfinance Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.439563+05:30	2026-11-01 05:08:37.439563+05:30	\N	\N	\N	\N	\N
f42afef5-eea7-43a5-9810-6b1e20ac4ef4	51341	BANKLY MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.449562+05:30	2026-11-01 05:08:37.449562+05:30	\N	\N	\N	\N	\N
3112d97c-c9e0-4202-81a2-8be3520fb7a2	MFB50992	Baobab Microfinance Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.452563+05:30	2026-11-01 05:08:37.452563+05:30	\N	\N	\N	\N	\N
67ea58b7-f25d-4f73-a688-17464e7a026b	51212	BC Kash Microfinance Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.458564+05:30	2026-11-01 05:08:37.458564+05:30	\N	\N	\N	\N	\N
a9288e4b-6626-4c80-9cf7-594da82a7281	51100	BellBank Microfinance Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.462565+05:30	2026-11-01 05:08:37.462565+05:30	\N	\N	\N	\N	\N
2ce3bfb9-42db-459e-bb69-fe48fef4dc19	51267	Benysta Microfinance Bank Limited	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.465564+05:30	2026-11-01 05:08:37.465564+05:30	\N	\N	\N	\N	\N
5f6c4893-93b2-4b06-aae3-479ef005734d	50122	Berachah Microfinance Bank Ltd.	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.468564+05:30	2026-11-01 05:08:37.468564+05:30	\N	\N	\N	\N	\N
56eec536-055a-4a48-b85c-5a93786c8adf	50123	Beststar Microfinance Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.471565+05:30	2026-11-01 05:08:37.471565+05:30	\N	\N	\N	\N	\N
bc5702bf-40f1-4142-80b5-0638ad735c5a	51411	BLOC MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.474564+05:30	2026-11-01 05:08:37.474564+05:30	\N	\N	\N	\N	\N
bc77e0dd-9580-4fa8-911f-93c085334ee1	50725	BOLD MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.477564+05:30	2026-11-01 05:08:37.477564+05:30	\N	\N	\N	\N	\N
246e9447-457f-42ab-81bd-e5ca445c5ae0	51449	Boost Microfinance Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.480563+05:30	2026-11-01 05:08:37.480563+05:30	\N	\N	\N	\N	\N
97821ce4-f27f-4361-a714-70dc349c9af8	650	Bosak Microfinance Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.483563+05:30	2026-11-01 05:08:37.483563+05:30	\N	\N	\N	\N	\N
856b9561-1089-42be-8124-db36fb8cd763	50931	Bowen Microfinance Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.485563+05:30	2026-11-01 05:08:37.485563+05:30	\N	\N	\N	\N	\N
c09b9128-2027-4ddd-8569-3446d34df8fd	FC40163	Branch International Finance Company Limited	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.488562+05:30	2026-11-01 05:08:37.488562+05:30	\N	\N	\N	\N	\N
b2563914-eea6-42b7-89b6-2e5dfaa5438a	90070	Brent Mortgage bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.491563+05:30	2026-11-01 05:08:37.491563+05:30	\N	\N	\N	\N	\N
c76c6364-7083-4b72-9d26-94c1a04c8d76	50645	BuyPower MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.494566+05:30	2026-11-01 05:08:37.494566+05:30	\N	\N	\N	\N	\N
8e5ae334-1798-46f0-9d6c-6d33d6a70401	90774	BWAY MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.497564+05:30	2026-11-01 05:08:37.497564+05:30	\N	\N	\N	\N	\N
54ab70c8-8870-4ab3-92ec-3b349d4c4ac4	565	Carbon	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.500564+05:30	2026-11-01 05:08:37.500564+05:30	\N	\N	\N	\N	\N
e047f1d1-d745-46ca-ac9d-bef60f8a6fdd	51353	Cashbridge Microfinance Bank Limited	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.503566+05:30	2026-11-01 05:08:37.503566+05:30	\N	\N	\N	\N	\N
b875e614-19aa-4351-b8c5-9ffd4dc1ed76	865	CASHCONNECT MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.505564+05:30	2026-11-01 05:08:37.505564+05:30	\N	\N	\N	\N	\N
9cd59c4d-8d34-4305-8026-4cda42cff81e	51437	Cedrus MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.508563+05:30	2026-11-01 05:08:37.508563+05:30	\N	\N	\N	\N	\N
a4638ea9-46e4-4ee1-b995-bc61ab60a778	50823	CEMCS Microfinance Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.515563+05:30	2026-11-01 05:08:37.515563+05:30	\N	\N	\N	\N	\N
22969c7d-6b70-4cf4-958b-949277631fed	050032	Centrum Finance	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.518564+05:30	2026-11-01 05:08:37.518564+05:30	\N	\N	\N	\N	\N
9e0ece29-8b1a-4d49-acd9-c051cbacad10	100036	CHAMS MOBILE MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.521565+05:30	2026-11-01 05:08:37.521565+05:30	\N	\N	\N	\N	\N
dd9508ba-6c0b-4800-b57c-4267b685a6ed	50171	Chanelle Microfinance Bank Limited	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.524564+05:30	2026-11-01 05:08:37.524564+05:30	\N	\N	\N	\N	\N
e5bbf9ac-9847-4cae-a0ed-dba90dd3c9d9	312	Chikum Microfinance bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.526566+05:30	2026-11-01 05:08:37.526566+05:30	\N	\N	\N	\N	\N
6497f576-0c37-4836-a76c-483769ce0219	023	Citibank Nigeria	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.530084+05:30	2026-11-01 05:08:37.530084+05:30	\N	\N	\N	\N	\N
d0973d2f-874d-43d0-af70-338ad3f5e29d	070027	CITYCODE MORTAGE BANK	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.562085+05:30	2026-11-01 05:08:37.562085+05:30	\N	\N	\N	\N	\N
73ba83ab-cc73-48e6-a43f-6d7714327f46	50186	Civic Microfinance Bank Limited	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.566083+05:30	2026-11-01 05:08:37.566083+05:30	\N	\N	\N	\N	\N
0a3bbdbf-f3c8-45a7-abee-4ba30918860c	50910	Consumer Microfinance Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.569085+05:30	2026-11-01 05:08:37.569085+05:30	\N	\N	\N	\N	\N
4545c45d-2352-427c-a77c-25341b6a8f54	51458	Cool Microfinance Bank Limited	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.571085+05:30	2026-11-01 05:08:37.571085+05:30	\N	\N	\N	\N	\N
fbc9b26d-4829-48f2-88b8-d4e459363d80	90089	Cooperative Mortgage Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.574083+05:30	2026-11-01 05:08:37.575084+05:30	\N	\N	\N	\N	\N
26b681b4-36ff-48d8-b437-88b6b53084bb	50204	Corestep MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.577083+05:30	2026-11-01 05:08:37.577083+05:30	\N	\N	\N	\N	\N
a02ef9ee-2777-41fb-b9ae-52127801fff3	559	Coronation Merchant Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.580084+05:30	2026-11-01 05:08:37.580084+05:30	\N	\N	\N	\N	\N
214b57ef-ee0b-494e-b605-c04666cd270e	FC40128	County Finance Limited	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.583084+05:30	2026-11-01 05:08:37.583084+05:30	\N	\N	\N	\N	\N
178845cd-7132-4b2d-b1ce-21723b35dcac	40119	Credit Direct Limited	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.586084+05:30	2026-11-01 05:08:37.586084+05:30	\N	\N	\N	\N	\N
0d459108-d47f-41e2-9fea-829b5f7c5a09	51297	Crescent MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.590085+05:30	2026-11-01 05:08:37.590085+05:30	\N	\N	\N	\N	\N
4ea3fb38-987d-4e1f-b194-249b8c565262	090560	Crust Microfinance Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.593084+05:30	2026-11-01 05:08:37.593084+05:30	\N	\N	\N	\N	\N
be5cbc8a-fce6-42ff-8b55-c50ce7cc4f6b	50216	CRUTECH MICROFINANCE BANK LTD	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.596083+05:30	2026-11-01 05:08:37.596083+05:30	\N	\N	\N	\N	\N
b29472b6-0dc1-445c-ab08-5cd6ac40bf03	51368	Dash Microfinance Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.598083+05:30	2026-11-01 05:08:37.598083+05:30	\N	\N	\N	\N	\N
b608a3d0-bf85-4015-9ab6-40a072a1e3e6	51334	Davenport MICROFINANCE BANK	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.600084+05:30	2026-11-01 05:08:37.600084+05:30	\N	\N	\N	\N	\N
3e50a31f-6f26-40e1-b683-ca86453bbc2c	51450	Dillon Microfinance Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.603086+05:30	2026-11-01 05:08:37.603086+05:30	\N	\N	\N	\N	\N
ba0ae9c4-e557-4765-9f91-2ef28d0c9bdb	50162	Dot Microfinance Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.605083+05:30	2026-11-01 05:08:37.605083+05:30	\N	\N	\N	\N	\N
70342bb7-15b7-4679-827e-853319e00d43	50922	EBSU Microfinance Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.608083+05:30	2026-11-01 05:08:37.608083+05:30	\N	\N	\N	\N	\N
c92caaf5-5c0c-4131-befa-34a3ad095188	050	Ecobank Nigeria	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.610084+05:30	2026-11-01 05:08:37.611086+05:30	\N	\N	\N	\N	\N
fb60a7b9-112e-4f96-8b53-08a6043abc8a	50263	Ekimogun MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.613083+05:30	2026-11-01 05:08:37.613083+05:30	\N	\N	\N	\N	\N
19c5199d-2fdb-407d-ac0a-6866311c3634	098	Ekondo Microfinance Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.616083+05:30	2026-11-01 05:08:37.616083+05:30	\N	\N	\N	\N	\N
3de4145b-b2ad-4b36-93a4-e51bb0ee3121	50280	ESO-E MICROFINANCE BANK LIMITED	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.619082+05:30	2026-11-01 05:08:37.619082+05:30	\N	\N	\N	\N	\N
eaca43e3-c65f-48e7-814a-89229a3a09ab	51475	Ethica MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.621085+05:30	2026-11-01 05:08:37.621085+05:30	\N	\N	\N	\N	\N
e385d704-7594-4303-a1ac-89f0ad94de92	090678	EXCEL FINANCE BANK	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.624085+05:30	2026-11-01 05:08:37.624085+05:30	\N	\N	\N	\N	\N
5ca14d89-66a2-45c4-b4fe-297ca17d86c4	50126	Eyowo	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.626085+05:30	2026-11-01 05:08:37.626085+05:30	\N	\N	\N	\N	\N
9368d412-26ac-47f7-9d8f-c2291bec6712	51318	Fairmoney Microfinance Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.629084+05:30	2026-11-01 05:08:37.629084+05:30	\N	\N	\N	\N	\N
6a14c4cf-4665-4f96-8bfb-49f583f79400	51241	FCMB MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.631084+05:30	2026-11-01 05:08:37.631084+05:30	\N	\N	\N	\N	\N
8571fbbf-1cfb-4b93-995a-da4e1e442faf	50298	Fedeth MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.634083+05:30	2026-11-01 05:08:37.634083+05:30	\N	\N	\N	\N	\N
150ea34a-0860-48ca-a31a-b477b716fe94	050002	Fewchore Finance Company Limited	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.639082+05:30	2026-11-01 05:08:37.639082+05:30	\N	\N	\N	\N	\N
6864a2bb-0e34-4221-9703-ee65274a9900	51110	FFS Microfinance Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.642084+05:30	2026-11-01 05:08:37.642084+05:30	\N	\N	\N	\N	\N
76113e6c-7354-43fc-847d-a59c7948de86	070	Fidelity Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.656084+05:30	2026-11-01 05:08:37.656084+05:30	\N	\N	\N	\N	\N
8e9ed743-02ba-48bd-975a-995969eb3e5d	51314	Firmus MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.659085+05:30	2026-11-01 05:08:37.659085+05:30	\N	\N	\N	\N	\N
8fc3318d-b49b-4120-8bb0-3e9ccef92e30	011	First Bank of Nigeria	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.662083+05:30	2026-11-01 05:08:37.662083+05:30	\N	\N	\N	\N	\N
641bb890-ec28-44ae-8ae9-5a40cf6eedc1	214	First City Monument Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.664082+05:30	2026-11-01 05:08:37.664082+05:30	\N	\N	\N	\N	\N
4953ea66-bf6e-456c-93ce-c0d9b54509bf	50934	First Option MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.667087+05:30	2026-11-01 05:08:37.667087+05:30	\N	\N	\N	\N	\N
28932bfa-53d9-4d5a-97fe-e41d9d93d312	090164	FIRST ROYAL MICROFINANCE BANK	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.669083+05:30	2026-11-01 05:08:37.669083+05:30	\N	\N	\N	\N	\N
5f362a11-268e-4d00-98f8-6d5aebcaff11	51333	FIRSTMIDAS MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.672086+05:30	2026-11-01 05:08:37.672086+05:30	\N	\N	\N	\N	\N
87da1035-0036-48dd-a006-98d397ed119b	413	FirstTrust Mortgage Bank Nigeria	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.674083+05:30	2026-11-01 05:08:37.674083+05:30	\N	\N	\N	\N	\N
5040800b-74d7-4e6d-9cc0-cfb0fc19930a	090567	Flutterwave MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.677084+05:30	2026-11-01 05:08:37.677084+05:30	\N	\N	\N	\N	\N
91f32215-bece-45f0-8960-90f3dcfd99c6	D53	Fortress MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.680085+05:30	2026-11-01 05:08:37.680085+05:30	\N	\N	\N	\N	\N
dc07c522-da1b-4548-ad13-47bd4e22d08d	501	FSDH Merchant Bank Limited	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.684084+05:30	2026-11-01 05:08:37.684084+05:30	\N	\N	\N	\N	\N
cf937c59-6a50-4546-b284-02443a22c5f4	832	FUTMINNA MICROFINANCE BANK	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.690083+05:30	2026-11-01 05:08:37.691083+05:30	\N	\N	\N	\N	\N
22e953c0-3c2d-47b1-94f6-2e66e8fb7d14	MFB51093	Garun Mallam MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.694084+05:30	2026-11-01 05:08:37.694084+05:30	\N	\N	\N	\N	\N
6e6713d9-65ea-4855-bcd2-7700b0ce761c	812	Gateway Mortgage Bank LTD	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.696083+05:30	2026-11-01 05:08:37.696083+05:30	\N	\N	\N	\N	\N
c2c7906c-0595-4631-aaf8-b6107f555b4d	00103	Globus Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.698082+05:30	2026-11-01 05:08:37.698082+05:30	\N	\N	\N	\N	\N
faebcffe-6dc7-41d5-9a6e-c75fc775d0ee	90278	GLORY MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.701086+05:30	2026-11-01 05:08:37.701086+05:30	\N	\N	\N	\N	\N
af6eaf65-8c8a-40bd-b9bd-366824c937dd	090574	Goldman MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.703084+05:30	2026-11-01 05:08:37.703084+05:30	\N	\N	\N	\N	\N
f7aed864-3b49-45a6-adac-d34123bf438a	90586	GOMBE MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.706085+05:30	2026-11-01 05:08:37.706085+05:30	\N	\N	\N	\N	\N
1bc37a36-e9e1-4370-a92c-2bb31a3756d5	100022	GoMoney	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.709085+05:30	2026-11-01 05:08:37.709085+05:30	\N	\N	\N	\N	\N
6cf32b51-0ad7-4581-a143-696f89f38c34	090664	GOOD SHEPHERD MICROFINANCE BANK	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.712084+05:30	2026-11-01 05:08:37.712084+05:30	\N	\N	\N	\N	\N
76420d7e-63fe-4685-86ee-e8a392e3adc7	90335	GRANTS MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.716082+05:30	2026-11-01 05:08:37.716082+05:30	\N	\N	\N	\N	\N
0ab95990-0f27-43b8-a29d-288e0c5fe166	562	Greenwich Merchant Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.722083+05:30	2026-11-01 05:08:37.722083+05:30	\N	\N	\N	\N	\N
0055b08e-d348-4f0a-8f17-8d3b71426fe3	51276	GROOMING MICROFINANCE BANK	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.726086+05:30	2026-11-01 05:08:37.726086+05:30	\N	\N	\N	\N	\N
9cea4b09-2550-4339-9462-19e23181c39a	50368	GTI MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.728082+05:30	2026-11-01 05:08:37.728082+05:30	\N	\N	\N	\N	\N
279a829e-b1cf-4651-b6bc-c239dc9baac4	058	Guaranty Trust Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.730085+05:30	2026-11-01 05:08:37.730085+05:30	\N	\N	\N	\N	\N
479126a0-67ee-497b-b1a5-840eef3cfea2	51251	Hackman Microfinance Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.733083+05:30	2026-11-01 05:08:37.733083+05:30	\N	\N	\N	\N	\N
2404535e-a042-42e8-87f5-6defe0c3501c	90065	Haggai Mortgage Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.735084+05:30	2026-11-01 05:08:37.735084+05:30	\N	\N	\N	\N	\N
4e2e29ac-7388-45d3-a38e-5accfbd0df3f	50383	Hasal Microfinance Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.737085+05:30	2026-11-01 05:08:37.737085+05:30	\N	\N	\N	\N	\N
eea7fd8a-f5c4-429e-8f74-f21aa20a1929	51364	Hayat Trust MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.740085+05:30	2026-11-01 05:08:37.740085+05:30	\N	\N	\N	\N	\N
a9710c9d-9b84-434f-88a9-98ef9270ccd1	120002	HopePSB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.742083+05:30	2026-11-01 05:08:37.742083+05:30	\N	\N	\N	\N	\N
98ee09ab-c730-4355-84f1-cee523e3dea1	51211	IBANK Microfinance Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.744085+05:30	2026-11-01 05:08:37.744085+05:30	\N	\N	\N	\N	\N
6ad5c3f4-780c-47ba-a126-28fbbb0e8a01	51279	IBBU MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.747087+05:30	2026-11-01 05:08:37.747087+05:30	\N	\N	\N	\N	\N
efd569a4-aabb-41b0-8f89-8960b2fac421	51244	Ibile Microfinance Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.750086+05:30	2026-11-01 05:08:37.750086+05:30	\N	\N	\N	\N	\N
cc0d0fce-bea8-41d8-8170-830672f18b11	90012	Ibom Mortgage Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.752084+05:30	2026-11-01 05:08:37.752084+05:30	\N	\N	\N	\N	\N
2ddab60f-9d39-431e-802f-196947c568e5	50439	Ikoyi Osun MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.754083+05:30	2026-11-01 05:08:37.754083+05:30	\N	\N	\N	\N	\N
8b4f4790-605a-40c5-a126-8e85319a66dc	50442	Ilaro Poly Microfinance Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.757091+05:30	2026-11-01 05:08:37.757091+05:30	\N	\N	\N	\N	\N
5db829cc-ea8f-45fc-bb15-82e4f6725431	50453	Imowo MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.759081+05:30	2026-11-01 05:08:37.759081+05:30	\N	\N	\N	\N	\N
aed7ba20-b2b9-46ee-b9a7-c9e9b45924d9	415	IMPERIAL HOMES MORTAGE BANK	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.762084+05:30	2026-11-01 05:08:37.762084+05:30	\N	\N	\N	\N	\N
de0a46da-2286-4395-9345-a0262e1b3073	51462	INEBA GOGO MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.764083+05:30	2026-11-01 05:08:37.764083+05:30	\N	\N	\N	\N	\N
ee258b68-0387-49f1-868c-4bdc039ad6f9	50457	Infinity MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.767086+05:30	2026-11-01 05:08:37.767086+05:30	\N	\N	\N	\N	\N
478c26f2-d789-46cb-831d-0db221ac3b6a	070016	Infinity trust  Mortgage Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.769086+05:30	2026-11-01 05:08:37.769086+05:30	\N	\N	\N	\N	\N
186d90e2-d41d-4b91-ac73-f541810aea6d	090701	ISUA MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.771085+05:30	2026-11-01 05:08:37.771085+05:30	\N	\N	\N	\N	\N
7acbbba7-3448-42ea-821e-02cd10230182	301	Jaiz Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.774083+05:30	2026-11-01 05:08:37.774083+05:30	\N	\N	\N	\N	\N
752add4d-660f-46d9-b340-95e6dc912606	402	Jubilee Life Mortgage Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.778084+05:30	2026-11-01 05:08:37.778084+05:30	\N	\N	\N	\N	\N
437eeae8-56e8-4683-80e4-f693476f2359	50502	Kadpoly MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.780084+05:30	2026-11-01 05:08:37.780084+05:30	\N	\N	\N	\N	\N
1b658620-55c9-4b1e-9e0d-e4cd5573d617	51308	KANOPOLY MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.783086+05:30	2026-11-01 05:08:37.783086+05:30	\N	\N	\N	\N	\N
a6fa2cc3-baf7-4a2a-8135-d72c05272fbe	5129	Kayvee Microfinance Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.787083+05:30	2026-11-01 05:08:37.787083+05:30	\N	\N	\N	\N	\N
00540ea5-608f-4c33-9f68-dbe4a32395cf	90028	Kebbi Homes Savings and Loans Limited	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.790084+05:30	2026-11-01 05:08:37.790084+05:30	\N	\N	\N	\N	\N
1d8210b0-2366-4cb3-860f-0eb4b2bed92c	00719	Kegow (Chamsmobile)	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.792086+05:30	2026-11-01 05:08:37.792086+05:30	\N	\N	\N	\N	\N
004ce855-70a8-4ebd-bf7e-d2e9e6117d59	082	Keystone Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.794082+05:30	2026-11-01 05:08:37.794082+05:30	\N	\N	\N	\N	\N
317984c8-5713-4ecc-b3cf-881d9edfd018	899	Kolomoni MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.797084+05:30	2026-11-01 05:08:37.797084+05:30	\N	\N	\N	\N	\N
20d4a695-ffbd-459a-8d58-da1e8a7b8eed	50200	Kredi Money MFB LTD	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.807082+05:30	2026-11-01 05:08:37.807082+05:30	\N	\N	\N	\N	\N
ded18bca-8cf4-40b4-9f75-adaa1e69b292	50211	Kuda Bank	PAYSTACK	\N	NGN	t	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.810087+05:30	2026-11-01 05:08:37.810087+05:30	\N	\N	\N	\N	\N
eceb2d58-1563-4834-9064-97dbd14f09c5	90052	Lagos Building Investment Company Plc.	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.812085+05:30	2026-11-01 05:08:37.812085+05:30	\N	\N	\N	\N	\N
76d82435-4a64-4f50-aad2-2083ef372ae0	091003	Lemmy MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.815083+05:30	2026-11-01 05:08:37.815083+05:30	\N	\N	\N	\N	\N
84b8e676-912b-4a9c-b734-31f366058176	090420	Letshego Microfinance Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.819084+05:30	2026-11-01 05:08:37.819084+05:30	\N	\N	\N	\N	\N
077c929b-5623-4279-bd02-63a98709e878	50549	Links MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.822085+05:30	2026-11-01 05:08:37.822085+05:30	\N	\N	\N	\N	\N
6e32d169-e275-4095-af29-3c8492dc8748	031	Living Trust Mortgage Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.824084+05:30	2026-11-01 05:08:37.824084+05:30	\N	\N	\N	\N	\N
313f3dc0-3f80-473c-9cd6-30b9be086880	50491	LOMA MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.828082+05:30	2026-11-01 05:08:37.828082+05:30	\N	\N	\N	\N	\N
e12570c5-d3b5-4738-947e-a4e3bfced959	303	Lotus Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.831084+05:30	2026-11-01 05:08:37.831084+05:30	\N	\N	\N	\N	\N
f42aa026-62d6-4628-8db8-791bd7c6491c	51444	Maal MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.833084+05:30	2026-11-01 05:08:37.833084+05:30	\N	\N	\N	\N	\N
6eb4ffce-b0e7-4f7e-9a7d-e76e4d12d727	90825	MAHFUZ MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.836085+05:30	2026-11-01 05:08:37.836085+05:30	\N	\N	\N	\N	\N
b1ff537b-3e7e-4c9d-8dda-b9d57c7e5427	090171	MAINSTREET MICROFINANCE BANK	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.839084+05:30	2026-11-01 05:08:37.839084+05:30	\N	\N	\N	\N	\N
84d735cd-b6cd-494c-b711-d9cffce624cb	51474	Mayden Microfinance Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.841083+05:30	2026-11-01 05:08:37.841083+05:30	\N	\N	\N	\N	\N
cd4e9522-f0f8-4f14-91d7-1ce4cd4b37f7	50563	Mayfair MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.844083+05:30	2026-11-01 05:08:37.844083+05:30	\N	\N	\N	\N	\N
5e26dec7-5b9f-493c-a4ee-2a47d8d9d8b1	90003	Mayfresh Mortgage Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.847084+05:30	2026-11-01 05:08:37.847084+05:30	\N	\N	\N	\N	\N
dfe8620f-2fc0-4982-859a-7103e633512f	50570	Mega Microfinance Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.850086+05:30	2026-11-01 05:08:37.850086+05:30	\N	\N	\N	\N	\N
8bdb80fc-475e-40dc-8558-c2c120122326	MFB51116M	Michael Okpara UniAgric Microfinance Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.853085+05:30	2026-11-01 05:08:37.853085+05:30	\N	\N	\N	\N	\N
25f28bb5-001b-4664-976a-3a717eb97a57	50304	Mint MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.856084+05:30	2026-11-01 05:08:37.856084+05:30	\N	\N	\N	\N	\N
7b9c4c9f-c041-496a-b7c7-8bb83050853f	09	MINT-FINEX MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.858082+05:30	2026-11-01 05:08:37.858082+05:30	\N	\N	\N	\N	\N
df143da1-2714-4fc7-a7a3-d668a3fc72bd	946	Money Master PSB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.861084+05:30	2026-11-01 05:08:37.861084+05:30	\N	\N	\N	\N	\N
402da994-7ab2-4749-abe7-31e9d0e80114	50515	Moniepoint MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.865083+05:30	2026-11-01 05:08:37.865083+05:30	\N	\N	\N	\N	\N
9e9e2827-1b39-4ef4-bdbe-d4f3edbac84c	90979	MOVASCO MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.868083+05:30	2026-11-01 05:08:37.868083+05:30	\N	\N	\N	\N	\N
a1622250-abb4-4edc-9452-f52e08323be8	120003	MTN Momo PSB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.871085+05:30	2026-11-01 05:08:37.871085+05:30	\N	\N	\N	\N	\N
decc4a32-0c0f-4107-9afa-9745b283bc5f	090190	MUTUAL BENEFITS MICROFINANCE BANK	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.873085+05:30	2026-11-01 05:08:37.873085+05:30	\N	\N	\N	\N	\N
b4202bd6-58bf-40b7-b1ab-2ea88be53ceb	090679	NDCC MICROFINANCE BANK	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.876086+05:30	2026-11-01 05:08:37.876086+05:30	\N	\N	\N	\N	\N
e304b905-2fbe-41cd-a26a-c67685ed7836	51361	NET MICROFINANCE BANK	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.879084+05:30	2026-11-01 05:08:37.879084+05:30	\N	\N	\N	\N	\N
22fb92af-380d-4972-bfa6-3da82e983c7d	51142	Nigerian Navy Microfinance Bank Limited	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.883084+05:30	2026-11-01 05:08:37.883084+05:30	\N	\N	\N	\N	\N
b31bd112-23f8-456d-a09c-95d669b65d36	51304	NIRSAL MICROFINANCE	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.886085+05:30	2026-11-01 05:08:37.886085+05:30	\N	\N	\N	\N	\N
d2ae6ca2-0be7-4aa4-ab23-8d35d7ea8c59	50072	Nombank MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.892083+05:30	2026-11-01 05:08:37.892083+05:30	\N	\N	\N	\N	\N
fdab6930-b092-4f54-8b29-524b95de5cd6	561	NOVA BANK	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.894083+05:30	2026-11-01 05:08:37.894083+05:30	\N	\N	\N	\N	\N
e907c700-b4f9-4c12-a548-29dc85d1440a	51371	Novus MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.896082+05:30	2026-11-01 05:08:37.896082+05:30	\N	\N	\N	\N	\N
d2eb6156-4d98-4b67-b6b9-012f3f9481fd	50629	NPF MICROFINANCE BANK	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.898082+05:30	2026-11-01 05:08:37.898082+05:30	\N	\N	\N	\N	\N
a218ccef-3021-4a3c-8940-668c4ad309a5	51261	NSUK MICROFINANACE BANK	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.900082+05:30	2026-11-01 05:08:37.900082+05:30	\N	\N	\N	\N	\N
13d43302-3905-42ea-bf14-f06729092b5d	51392	NUVION MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.902083+05:30	2026-11-01 05:08:37.902083+05:30	\N	\N	\N	\N	\N
7be485fc-c26d-4a02-b5d2-f567af49915a	50689	Olabisi Onabanjo University Microfinance Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.904083+05:30	2026-11-01 05:08:37.904083+05:30	\N	\N	\N	\N	\N
b87ba549-4cc1-478a-b8b9-10daa1b6bfdd	50697	OLUCHUKWU MICROFINANCE BANK LTD	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.906082+05:30	2026-11-01 05:08:37.906082+05:30	\N	\N	\N	\N	\N
64d6397f-035f-40c9-957d-f2290de2a3d9	999992	OPay Digital Services Limited (OPay)	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.908086+05:30	2026-11-01 05:08:37.908086+05:30	\N	\N	\N	\N	\N
80f6c6e3-246e-486c-b8c3-054eec64a650	107	Optimus Bank Limited	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.911084+05:30	2026-11-01 05:08:37.911084+05:30	\N	\N	\N	\N	\N
3c17b4fd-9e3c-41a9-8dac-a66d203f9526	51477	Pact Microfinance Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.913084+05:30	2026-11-01 05:08:37.913084+05:30	\N	\N	\N	\N	\N
fdeda8d0-373c-4fa4-bbc9-5c4af59123a8	100002	Paga	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.915084+05:30	2026-11-01 05:08:37.915084+05:30	\N	\N	\N	\N	\N
8b1e2519-2989-448e-9242-67c059a6f982	999991	PalmPay	PAYSTACK	\N	NGN	t	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.918083+05:30	2026-11-01 05:08:37.918083+05:30	\N	\N	\N	\N	\N
91a218f6-889b-4f65-b2e4-85a892f5aac0	104	Parallex Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.920085+05:30	2026-11-01 05:08:37.920085+05:30	\N	\N	\N	\N	\N
041e422b-39b7-443f-b6b8-b7d7d7f04061	311	Parkway - ReadyCash	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.922085+05:30	2026-11-01 05:08:37.922085+05:30	\N	\N	\N	\N	\N
9b00bb6a-0597-4935-b037-1554aa4ac62c	090680	PATHFINDER MICROFINANCE BANK LIMITED	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.924085+05:30	2026-11-01 05:08:37.924085+05:30	\N	\N	\N	\N	\N
0873fa03-8ed8-4b4b-a011-0741be00b486	90317	PATRICKGOLD MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.926085+05:30	2026-11-01 05:08:37.926085+05:30	\N	\N	\N	\N	\N
b70db2e6-ab5a-43e1-9454-c37d797e339d	51457	Paystack MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.928082+05:30	2026-11-01 05:08:37.928082+05:30	\N	\N	\N	\N	\N
3ffe28ce-2742-49d8-84f1-9e1d4d469648	100039	Paystack-Titan	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.930085+05:30	2026-11-01 05:08:37.930085+05:30	\N	\N	\N	\N	\N
7492df96-da06-4da3-89b6-476a8a895eaa	50743	Peace Microfinance Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.933083+05:30	2026-11-01 05:08:37.933083+05:30	\N	\N	\N	\N	\N
1f010ff8-293f-4050-82eb-d519a86f984a	51226	PECANTRUST MICROFINANCE BANK LIMITED	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.936083+05:30	2026-11-01 05:08:37.936083+05:30	\N	\N	\N	\N	\N
54263e60-1ad6-4534-adef-bfc031cc21ea	51146	Personal Trust MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.938082+05:30	2026-11-01 05:08:37.938082+05:30	\N	\N	\N	\N	\N
ca54f34b-5079-4f3a-9d10-e73153be9f60	50746	Petra Mircofinance Bank Plc	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.941082+05:30	2026-11-01 05:08:37.941082+05:30	\N	\N	\N	\N	\N
0d7ea3eb-30e6-46e6-b6ba-9b6b90784508	MFB51452	Pettysave MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.943085+05:30	2026-11-01 05:08:37.943085+05:30	\N	\N	\N	\N	\N
d0fbbfbb-8032-4784-991f-12c49fcd2ab2	050021	PFI FINANCE COMPANY LIMITED	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.945082+05:30	2026-11-01 05:08:37.945082+05:30	\N	\N	\N	\N	\N
7963efca-e9a8-4f6e-8469-146af3148526	268	Platinum Mortgage Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.947086+05:30	2026-11-01 05:08:37.947086+05:30	\N	\N	\N	\N	\N
a37aa698-a0b3-4dbc-9198-267086b85a0b	00716	Pocket App	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.949085+05:30	2026-11-01 05:08:37.949085+05:30	\N	\N	\N	\N	\N
699e0b0a-7ddb-497e-9124-ff08c5d415a1	076	Polaris Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.951084+05:30	2026-11-01 05:08:37.951084+05:30	\N	\N	\N	\N	\N
65e5bf13-e5ab-4775-945c-057f49467905	50864	Polyunwana MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.953083+05:30	2026-11-01 05:08:37.953083+05:30	\N	\N	\N	\N	\N
edba7189-f40a-4b64-9170-2db5ea544cb5	105	PremiumTrust Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.955085+05:30	2026-11-01 05:08:37.955085+05:30	\N	\N	\N	\N	\N
2be1b20c-c7b1-4acd-98df-f93b734fb75e	050023	PROSPERIS FINANCE LIMITED	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.961085+05:30	2026-11-01 05:08:37.961085+05:30	\N	\N	\N	\N	\N
c00e39bd-fe15-45ed-8303-6c93721727a1	101	Providus Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.963083+05:30	2026-11-01 05:08:37.963083+05:30	\N	\N	\N	\N	\N
19e03541-af5a-4aed-81a2-a4505397e4fd	51293	QuickFund MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.965085+05:30	2026-11-01 05:08:37.965085+05:30	\N	\N	\N	\N	\N
439abc9e-bf85-4537-bd43-c0849a695e93	502	Rand Merchant Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.967083+05:30	2026-11-01 05:08:37.967083+05:30	\N	\N	\N	\N	\N
b1742d79-dc7d-498a-8792-b8ce9d2e2317	090496	RANDALPHA MICROFINANCE BANK	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.969083+05:30	2026-11-01 05:08:37.969083+05:30	\N	\N	\N	\N	\N
72155608-1e87-454f-9afb-64e75a151029	50130	Rank MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.971084+05:30	2026-11-01 05:08:37.971084+05:30	\N	\N	\N	\N	\N
aebed84d-16d2-47eb-a876-bfc38e5ca9ec	90067	Refuge Mortgage Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.973083+05:30	2026-11-01 05:08:37.973083+05:30	\N	\N	\N	\N	\N
8fae6ac4-b747-4442-872e-7d12aae25eb9	50761	REHOBOTH MICROFINANCE BANK	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.975083+05:30	2026-11-01 05:08:37.975083+05:30	\N	\N	\N	\N	\N
e23d3cd9-4e82-42e8-a967-747c727b645b	51049	RenMoney Microfinance Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.977086+05:30	2026-11-01 05:08:37.977086+05:30	\N	\N	\N	\N	\N
45eaf824-248f-4e6b-94ef-fdbb4ffa2367	50994	Rephidim Microfinance Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.979084+05:30	2026-11-01 05:08:37.979084+05:30	\N	\N	\N	\N	\N
3fdcbec1-7317-43b2-886e-5b48a0f1b880	51375	Retrust Mfb	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.981085+05:30	2026-11-01 05:08:37.981085+05:30	\N	\N	\N	\N	\N
3a1499fb-ea5a-4059-917c-842827220c95	51108	Rex Microfinance Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.983083+05:30	2026-11-01 05:08:37.983083+05:30	\N	\N	\N	\N	\N
24f93f2a-868e-4172-aac8-f79d20db4a67	51286	Rigo Microfinance Bank Limited	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.985083+05:30	2026-11-01 05:08:37.985083+05:30	\N	\N	\N	\N	\N
11a20496-456a-430e-ba5c-f2c2f280437c	50767	ROCKSHIELD MICROFINANCE BANK	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.987083+05:30	2026-11-01 05:08:37.987083+05:30	\N	\N	\N	\N	\N
f941d50d-b58a-447b-8810-08c6f4c8a7b5	50622	RSU MICROFINANCE BANK	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.992083+05:30	2026-11-01 05:08:37.992083+05:30	\N	\N	\N	\N	\N
0c118595-ff00-45fc-bba1-da0b43cc1e77	125	Rubies MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.995087+05:30	2026-11-01 05:08:37.995087+05:30	\N	\N	\N	\N	\N
038cd4e0-681c-43e4-bbad-ef8a46ea752e	51113	Safe Haven MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.997084+05:30	2026-11-01 05:08:37.997084+05:30	\N	\N	\N	\N	\N
db176796-0725-4e26-8068-93e76e37d0dc	40165	SAGE GREY FINANCE LIMITED	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.999083+05:30	2026-11-01 05:08:37.999083+05:30	\N	\N	\N	\N	\N
29b491a8-018f-4c8d-8eea-b01cb648f32d	50789	Shepherd Trust Microfinance Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:38.001083+05:30	2026-11-01 05:08:38.001083+05:30	\N	\N	\N	\N	\N
950e48e7-a59d-438d-8cbc-575e9c772026	50582	Shield MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:38.003083+05:30	2026-11-01 05:08:38.003083+05:30	\N	\N	\N	\N	\N
0b91357c-fc72-455e-943e-59cba6d70d37	106	Signature Bank Ltd	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:38.005087+05:30	2026-11-01 05:08:38.005087+05:30	\N	\N	\N	\N	\N
360a7051-173c-4ad1-8aee-ce7eae6e61c9	51062	Solid Allianze MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:38.007083+05:30	2026-11-01 05:08:38.007083+05:30	\N	\N	\N	\N	\N
f74179e0-8452-4294-a773-5561b7fff7e8	50800	Solid Rock MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:38.009083+05:30	2026-11-01 05:08:38.009083+05:30	\N	\N	\N	\N	\N
7b69a989-461c-4965-86db-7e0c895c8d76	90641	SOURCE MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:38.011085+05:30	2026-11-01 05:08:38.011085+05:30	\N	\N	\N	\N	\N
a8d64461-4a6a-4da1-940e-73d3b07acce7	51310	Sparkle Microfinance Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:38.015081+05:30	2026-11-01 05:08:38.015081+05:30	\N	\N	\N	\N	\N
621d377c-5848-4669-88ee-180320a5eab5	50756	SPECTRUM MFB LTD	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:38.019083+05:30	2026-11-01 05:08:38.019083+05:30	\N	\N	\N	\N	\N
968c244a-83ff-4854-9723-d01eb61d2829	51429	Springfield Microfinance Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:38.023085+05:30	2026-11-01 05:08:38.023085+05:30	\N	\N	\N	\N	\N
323911a9-50c2-4b21-bec1-96b103503bed	51395	Springville MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:38.025085+05:30	2026-11-01 05:08:38.025085+05:30	\N	\N	\N	\N	\N
794bbca5-730f-481d-9cb2-3a9fb85f1240	221	Stanbic IBTC Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:38.027083+05:30	2026-11-01 05:08:38.027083+05:30	\N	\N	\N	\N	\N
c24bf8c1-2904-4ee9-8513-9870ce7ea546	068	Standard Chartered Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:38.028086+05:30	2026-11-01 05:08:38.028086+05:30	\N	\N	\N	\N	\N
b697fc19-cb4d-4ea1-9a60-a05f385a9bfb	090162	STANFORD MICROFINANCE BANK	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:38.030083+05:30	2026-11-01 05:08:38.030083+05:30	\N	\N	\N	\N	\N
78ce8308-065e-44fb-a8b8-636085954768	50809	STATESIDE MICROFINANCE BANK	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:38.033085+05:30	2026-11-01 05:08:38.033085+05:30	\N	\N	\N	\N	\N
433c3081-568f-4c19-9982-edc344e305cb	070022	STB Mortgage Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:38.035083+05:30	2026-11-01 05:08:38.035083+05:30	\N	\N	\N	\N	\N
7bb84d96-3eff-4832-b12d-577b8c310f1b	232	Sterling Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:38.038082+05:30	2026-11-01 05:08:38.038082+05:30	\N	\N	\N	\N	\N
64cb87de-5225-4adc-b68b-628545976b0e	00305	Summit Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:38.040085+05:30	2026-11-01 05:08:38.040085+05:30	\N	\N	\N	\N	\N
8b14d5f6-fc3d-4266-b70e-c506c30f60a3	100	Suntrust Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:38.042083+05:30	2026-11-01 05:08:38.042083+05:30	\N	\N	\N	\N	\N
4060ba03-e205-442c-bfa3-82832512d079	50968	Supreme MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:38.044082+05:30	2026-11-01 05:08:38.044082+05:30	\N	\N	\N	\N	\N
719c8859-c905-49e0-b1c0-0d6a68713ef4	51056	Sycamore Microfinance Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:38.046086+05:30	2026-11-01 05:08:38.046086+05:30	\N	\N	\N	\N	\N
cb130fc8-89be-4ffb-98ea-a1ab64f06932	302	TAJ Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:38.048083+05:30	2026-11-01 05:08:38.048083+05:30	\N	\N	\N	\N	\N
7ade4117-f6aa-4a8a-a4cb-09767b6ced01	51269	Tangerine Money	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:38.050086+05:30	2026-11-01 05:08:38.050086+05:30	\N	\N	\N	\N	\N
27f59634-eeb5-4cfb-8a96-1d3e3e77d988	109	Tatum Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:38.051082+05:30	2026-11-01 05:08:38.051082+05:30	\N	\N	\N	\N	\N
c2ef612a-5104-4d5c-aaa0-80fcc8a4ba22	00109	Tatum Bank Ltd	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:38.053082+05:30	2026-11-01 05:08:38.053082+05:30	\N	\N	\N	\N	\N
184902b4-6bcf-464c-b9ba-7d83f7deb7a5	51403	TENN	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:38.056085+05:30	2026-11-01 05:08:38.056085+05:30	\N	\N	\N	\N	\N
5dfdaa14-6897-4280-972c-88d430036ac6	677	Think Finance Microfinance Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:38.058083+05:30	2026-11-01 05:08:38.058083+05:30	\N	\N	\N	\N	\N
773fa241-4a5f-4fa0-bccc-9bbd39abc4f3	102	Titan Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:38.060082+05:30	2026-11-01 05:08:38.060082+05:30	\N	\N	\N	\N	\N
768aa911-a554-430b-838a-426464d0cdb8	90801	TOPRATE MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:38.062085+05:30	2026-11-01 05:08:38.062085+05:30	\N	\N	\N	\N	\N
34edaeb7-32d5-4b28-8a02-2c5397cae106	090708	TransPay MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:38.063083+05:30	2026-11-01 05:08:38.063083+05:30	\N	\N	\N	\N	\N
9837cdff-1d67-45fa-a20c-97f5e5453c22	51118	TRUSTBANC J6 MICROFINANCE BANK	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:38.065084+05:30	2026-11-01 05:08:38.066084+05:30	\N	\N	\N	\N	\N
d0914f6e-47b7-4cf3-a62d-d49e37e32c89	51396	UBJ Microfinance Bank Limited	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:38.085086+05:30	2026-11-01 05:08:38.085086+05:30	\N	\N	\N	\N	\N
820c25ef-850c-4fd9-90ee-0a9062d29639	090706	UCEE MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:38.087084+05:30	2026-11-01 05:08:38.087084+05:30	\N	\N	\N	\N	\N
e528d5e9-5542-46e1-94bd-1c4d54dec9a1	51322	Uhuru MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:38.089083+05:30	2026-11-01 05:08:38.089083+05:30	\N	\N	\N	\N	\N
d43ccc4a-6092-41f3-b767-6739e698bdb5	51080	Ultraviolet Microfinance Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:38.090082+05:30	2026-11-01 05:08:38.090082+05:30	\N	\N	\N	\N	\N
7af72590-42b0-489d-ab01-200b0412d06e	51097	Umunnachi Microfinance Bank Ltd	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:38.092082+05:30	2026-11-01 05:08:38.092082+05:30	\N	\N	\N	\N	\N
9e263224-e9cf-447d-9861-3b1644ec9ffa	50870	Unaab Microfinance Bank Limited	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:38.094082+05:30	2026-11-01 05:08:38.094082+05:30	\N	\N	\N	\N	\N
340c0bc0-dc61-4e5a-8784-7bc1ef12f7a8	51447	UNIABUJA MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:38.096082+05:30	2026-11-01 05:08:38.096082+05:30	\N	\N	\N	\N	\N
cbe9e017-b49e-4f8d-94cf-36bf46406198	50871	Unical MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:38.098083+05:30	2026-11-01 05:08:38.098083+05:30	\N	\N	\N	\N	\N
e3fd8302-3130-49cb-b402-1180719aa439	51316	Unilag Microfinance Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:38.100083+05:30	2026-11-01 05:08:38.100083+05:30	\N	\N	\N	\N	\N
e8781a07-5007-482c-b6ce-8f8086dd11b6	50875	UNIMAID MICROFINANCE BANK	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:38.102083+05:30	2026-11-01 05:08:38.102083+05:30	\N	\N	\N	\N	\N
be7b999d-9210-47ca-a734-4ea500dd21e7	032	Union Bank of Nigeria	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:38.103084+05:30	2026-11-01 05:08:38.103084+05:30	\N	\N	\N	\N	\N
099e3ef6-4015-4e37-ba4e-6c3bb99a5623	033	United Bank For Africa	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:38.105084+05:30	2026-11-01 05:08:38.105084+05:30	\N	\N	\N	\N	\N
fcc90824-5201-4ed3-991b-c53516261bb8	215	Unity Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:38.107082+05:30	2026-11-01 05:08:38.107082+05:30	\N	\N	\N	\N	\N
58f99a68-0ab8-4b4f-a061-afff1f83583c	50880	UNIUYO Microfinance Bank Ltd	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:38.109083+05:30	2026-11-01 05:08:38.109083+05:30	\N	\N	\N	\N	\N
21eae78c-297c-408d-86b8-0ed3a072320e	50894	Uzondu Microfinance Bank Awka Anambra State	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:38.110082+05:30	2026-11-01 05:08:38.110082+05:30	\N	\N	\N	\N	\N
cc413ecb-b861-4dcf-9104-55c3790d90b1	050020	Vale Finance Limited	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:38.113083+05:30	2026-11-01 05:08:38.113083+05:30	\N	\N	\N	\N	\N
3f0a39af-b45f-4e1d-99a3-3b660923e7b2	566	VFD Microfinance Bank Limited	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:38.115083+05:30	2026-11-01 05:08:38.115083+05:30	\N	\N	\N	\N	\N
cdc7f8df-79fc-4b6d-a849-52f4eb703040	51085	Victory MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:38.117083+05:30	2026-11-01 05:08:38.117083+05:30	\N	\N	\N	\N	\N
252b102f-2564-430e-aba7-1a5749bc43e8	90787	VISTA MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:38.119085+05:30	2026-11-01 05:08:38.119085+05:30	\N	\N	\N	\N	\N
9bacba00-c9a0-4a07-b693-003a72b85f6d	100023	Visual ICT Limited (TagPay)	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:38.121085+05:30	2026-11-01 05:08:38.121085+05:30	\N	\N	\N	\N	\N
a981a4d6-a874-486f-aafb-de893c6d0dcb	C08	VTNetworks	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:38.123084+05:30	2026-11-01 05:08:38.123084+05:30	\N	\N	\N	\N	\N
7d80ef7d-00ab-463a-8dae-2f02aa089142	51355	Waya Microfinance Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:38.125083+05:30	2026-11-01 05:08:38.125083+05:30	\N	\N	\N	\N	\N
a89ad2e1-c507-4642-ae71-41ea0e8c3d9e	035	Wema Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:38.128084+05:30	2026-11-01 05:08:38.128084+05:30	\N	\N	\N	\N	\N
a1c79fff-d339-45c9-a439-3f8b72f1a954	51386	Weston Charis MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:38.131084+05:30	2026-11-01 05:08:38.131084+05:30	\N	\N	\N	\N	\N
9906114e-ec07-4efb-bb7d-952d230051e3	402001	Whitecrust Finance Company	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:38.133084+05:30	2026-11-01 05:08:38.133084+05:30	\N	\N	\N	\N	\N
965c493c-c609-4985-a7fe-aac073334d67	100040	Xpress Wallet	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:38.136084+05:30	2026-11-01 05:08:38.136084+05:30	\N	\N	\N	\N	\N
951ee1ec-84f5-4763-9843-91dc1bd7a438	594	Yes MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:38.140084+05:30	2026-11-01 05:08:38.140084+05:30	\N	\N	\N	\N	\N
b3c46804-36ec-4405-a8a6-f01924c38500	00zap	Zap	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:38.142085+05:30	2026-11-01 05:08:38.142085+05:30	\N	\N	\N	\N	\N
cafc5110-df0f-4a5e-aa57-7435e05a85e1	51373	Zitra MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:38.148083+05:30	2026-11-01 05:08:38.148083+05:30	\N	\N	\N	\N	\N
7fa5af3f-7604-40b8-85a0-1218f094bede	ATL_KE	Airtel Kenya	PAYSTACK	\N	KES	f	\N	KE	Kenya	\N	mobile_money	ACTIVE	2026-11-01 05:08:57.841676+05:30	2026-11-01 05:08:57.841676+05:30	\N	\N	\N	\N	\N
32cd8a8d-1591-4931-b5f3-ea2f4f2f37d6	48	Caritas Microfinance Bank	PAYSTACK	\N	KES	f	\N	KE	Kenya	\N	kepss	ACTIVE	2026-11-01 05:08:57.865676+05:30	2026-11-01 05:08:57.865676+05:30	\N	\N	\N	\N	\N
a2579243-f32d-4936-ae66-4815573803f8	80	Caritas Microfinance Bank	PAYSTACK	\N	USD	f	\N	KE	Kenya	\N	kepss	ACTIVE	2026-11-01 05:08:57.868678+05:30	2026-11-01 05:08:57.868678+05:30	\N	\N	\N	\N	\N
73576440-6322-4737-8564-e8995dd6fc8b	MPESA	M-PESA	PAYSTACK	\N	KES	f	\N	KE	Kenya	\N	mobile_money	ACTIVE	2026-11-01 05:08:58.149678+05:30	2026-11-01 05:08:58.149678+05:30	\N	\N	\N	\N	\N
b3082d9f-f895-490b-bbfe-573adf39f0b3	MPPAYBILL	M-PESA Paybill	PAYSTACK	\N	KES	f	\N	KE	Kenya	\N	mobile_money_business	ACTIVE	2026-11-01 05:08:58.156679+05:30	2026-11-01 05:08:58.15768+05:30	\N	\N	\N	\N	\N
5af5e225-8fcb-4aed-86ab-b0efca4a5789	MPTILL	M-PESA Till	PAYSTACK	\N	KES	f	\N	KE	Kenya	\N	mobile_money_business	ACTIVE	2026-11-01 05:08:58.162685+05:30	2026-11-01 05:08:58.162685+05:30	\N	\N	\N	\N	\N
78ba314e-6f38-4501-9ee7-730fdca7e323	06	Bank of Baroda Kenya Limited	PAYSTACK	\N	KES	f	\N	KE	Kenya	\N	kepss	ACTIVE	2026-11-01 05:08:57.849677+05:30	2026-11-29 16:17:43.995849+05:30	\N	\N	\N	\N	\N
9b22c2fe-8829-4e34-8bb5-ec643bb444a9	057	Zenith Bank	PAYSTACK	\N	USD	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:38.144083+05:30	2026-11-29 16:17:36.725768+05:30	\N	\N	\N	\N	\N
c3dbefa0-1a2a-418a-a40d-a96684a30130	03	Absa Bank Kenya Plc	PAYSTACK	\N	USD	f	\N	KE	Kenya	\N	kepss	ACTIVE	2026-11-01 05:08:57.82068+05:30	2026-11-29 16:17:43.926845+05:30	\N	\N	\N	\N	\N
4b3ab36d-c868-4cbe-a99e-f0796858e801	26	Access Bank Kenya	PAYSTACK	\N	KES	f	\N	KE	Kenya	\N	kepss	ACTIVE	2026-11-01 05:08:57.826674+05:30	2026-11-29 16:17:43.942846+05:30	\N	\N	\N	\N	\N
97c89a3c-a48c-4fe4-bda2-c1010ecddcef	35	African BankingCorporation Ltd	PAYSTACK	\N	KES	f	\N	KE	Kenya	\N	kepss	ACTIVE	2026-11-01 05:08:57.831674+05:30	2026-11-29 16:17:43.954852+05:30	\N	\N	\N	\N	\N
161f2004-ce41-47bb-a193-50478f05e837	19	Bank of Africa Kenya Ltd	PAYSTACK	\N	KES	f	\N	KE	Kenya	\N	kepss	ACTIVE	2026-11-01 05:08:57.844676+05:30	2026-11-29 16:17:43.978848+05:30	\N	\N	\N	\N	\N
8c6028e9-aff0-4a76-8cca-bd597206b5a0	05	Bank of India	PAYSTACK	\N	USD	f	\N	KE	Kenya	\N	kepss	ACTIVE	2026-11-01 05:08:57.854676+05:30	2026-11-29 16:17:44.009846+05:30	\N	\N	\N	\N	\N
2a58452a-5f8f-4b0b-ba65-63d673d23759	50	Paramount Universal Bank Ltd	PAYSTACK	\N	KES	f	\N	KE	Kenya	\N	kepss	ACTIVE	2026-11-01 05:08:58.236678+05:30	2026-11-29 16:17:44.525844+05:30	\N	\N	\N	\N	\N
32c557d7-8283-457f-aab9-b390dd8c5596	16	Citibank NA 	PAYSTACK	\N	USD	f	\N	KE	Kenya	\N	kepss	ACTIVE	2026-11-01 05:08:57.875678+05:30	2026-11-29 16:17:44.050846+05:30	\N	\N	\N	\N	\N
7097811a-4101-4c46-84ba-2471f3588cde	25	Credit Bank Limited	PAYSTACK	\N	KES	f	\N	KE	Kenya	\N	kepss	ACTIVE	2026-11-01 05:08:57.898675+05:30	2026-11-29 16:17:44.102846+05:30	\N	\N	\N	\N	\N
b09393f5-b763-480c-a8a8-6494b319a61c	23	Consolidated Bank of Kenya Ltd	PAYSTACK	\N	KES	f	\N	KE	Kenya	\N	kepss	ACTIVE	2026-11-01 05:08:57.892679+05:30	2026-11-29 16:17:44.088852+05:30	\N	\N	\N	\N	\N
04106222-0fb5-4992-9f51-c0f81e907d1b	43	Ecobank Kenya Limited	PAYSTACK	\N	USD	f	\N	KE	Kenya	\N	kepss	ACTIVE	2026-11-01 05:08:57.925675+05:30	2026-11-29 16:17:44.177846+05:30	\N	\N	\N	\N	\N
bb64a379-16ea-4dca-bfe0-a5a048d8be04	59	Development Bank of Kenya Ltd	PAYSTACK	\N	KES	f	\N	KE	Kenya	\N	kepss	ACTIVE	2026-11-01 05:08:57.903676+05:30	2026-11-29 16:17:44.117847+05:30	\N	\N	\N	\N	\N
484d9882-58ba-4443-90ce-ff9d30d5d883	63	Diamond Trust Bank Ltd	PAYSTACK	\N	USD	f	\N	KE	Kenya	\N	kepss	ACTIVE	2026-11-01 05:08:57.908676+05:30	2026-11-29 16:17:44.142848+05:30	\N	\N	\N	\N	\N
b53a7097-105b-4342-901e-e7c9e06931f9	75	Dubai Islamic Bank Ltd	PAYSTACK	\N	KES	f	\N	KE	Kenya	\N	kepss	ACTIVE	2026-11-01 05:08:57.915675+05:30	2026-11-29 16:17:44.161846+05:30	\N	\N	\N	\N	\N
03e9097f-667d-4dc7-bd11-f776281e8ca5	79	Faulu Microfinance Bank	PAYSTACK	\N	KES	f	\N	KE	Kenya	\N	kepss	ACTIVE	2026-11-01 05:08:57.968677+05:30	2026-11-29 16:17:44.231846+05:30	\N	\N	\N	\N	\N
126c3ae0-b20b-4e92-9d97-14a3ef94c243	68	Equity Bank ltd	PAYSTACK	\N	USD	f	\N	KE	Kenya	\N	kepss	ACTIVE	2026-11-01 05:08:57.936678+05:30	2026-11-29 16:17:44.196846+05:30	\N	\N	\N	\N	\N
756e7cb2-6145-4763-b847-d9fa44baa36f	70	Family Bank Ltd	PAYSTACK	\N	USD	f	\N	KE	Kenya	\N	kepss	ACTIVE	2026-11-01 05:08:57.952678+05:30	2026-11-29 16:17:44.216848+05:30	\N	\N	\N	\N	\N
0ee37837-17de-4a66-b637-8278efef4885	55	Guardian Bank Ltd	PAYSTACK	\N	KES	f	\N	KE	Kenya	\N	kepss	ACTIVE	2026-11-01 05:08:58.002676+05:30	2026-11-29 16:17:44.267846+05:30	\N	\N	\N	\N	\N
10a7bdc8-c8b9-4da6-b0f6-a198c9cb7450	53	Guaranty Trust Bank Kenya	PAYSTACK	\N	KES	f	\N	KE	Kenya	\N	kepss	ACTIVE	2026-11-01 05:08:57.985677+05:30	2026-11-29 16:17:44.249845+05:30	\N	\N	\N	\N	\N
ffd0348f-53f4-4f88-ab03-f0585c210d91	78	Kenya Women Microfinance Bank	PAYSTACK	\N	KES	f	\N	KE	Kenya	\N	kepss	ACTIVE	2026-11-01 05:08:58.099678+05:30	2026-11-29 16:17:44.387847+05:30	\N	\N	\N	\N	\N
9da85f4a-5c7e-4cba-8338-d3941ba19f20	72	Gulf African Bank Ltd	PAYSTACK	\N	USD	f	\N	KE	Kenya	\N	kepss	ACTIVE	2026-11-01 05:08:58.018677+05:30	2026-11-29 16:17:44.292844+05:30	\N	\N	\N	\N	\N
3b94c6db-e459-404f-8c3d-fabe28eff3b2	17	Habib Bank Limited	PAYSTACK	\N	USD	f	\N	KE	Kenya	\N	kepss	ACTIVE	2026-11-01 05:08:58.042679+05:30	2026-11-29 16:17:44.308849+05:30	\N	\N	\N	\N	\N
14e20e36-ae84-43d8-8e9f-a320417972cf	61	Housing Finance Corporation (HFC Bank)	PAYSTACK	\N	USD	f	\N	KE	Kenya	\N	kepss	ACTIVE	2026-11-01 05:08:58.053676+05:30	2026-11-29 16:17:44.32485+05:30	\N	\N	\N	\N	\N
096e0145-0c42-4def-9b56-aa3b39b349ed	57	I & M Bank Ltd	PAYSTACK	\N	USD	f	\N	KE	Kenya	\N	kepss	ACTIVE	2026-11-01 05:08:58.067679+05:30	2026-11-29 16:17:44.341845+05:30	\N	\N	\N	\N	\N
5998352c-c52b-4a01-b5f6-ac2aaa7b6ce4	01	Kenya Commercial Bank Limited	PAYSTACK	\N	USD	f	\N	KE	Kenya	\N	kepss	ACTIVE	2026-11-01 05:08:58.084676+05:30	2026-11-29 16:17:44.371847+05:30	\N	\N	\N	\N	\N
90dffdb5-fa48-412e-96b0-9777ec850434	51	Kingdom Bank	PAYSTACK	\N	USD	f	\N	KE	Kenya	\N	kepss	ACTIVE	2026-11-01 05:08:58.116678+05:30	2026-11-29 16:17:44.410848+05:30	\N	\N	\N	\N	\N
1a436320-f756-4ba3-b71b-a892cba95d56	14	M-Oriental Bank Ltd	PAYSTACK	\N	USD	f	\N	KE	Kenya	\N	kepss	ACTIVE	2026-11-01 05:08:58.132678+05:30	2026-11-29 16:17:44.423846+05:30	\N	\N	\N	\N	\N
121362d0-6228-42a2-88b0-3258a446b6db	65	Mayfair Bank	PAYSTACK	\N	USD	f	\N	KE	Kenya	\N	kepss	ACTIVE	2026-11-01 05:08:57.887677+05:30	2026-11-29 16:17:44.450847+05:30	\N	\N	\N	\N	\N
05cbc440-d055-4b11-aa22-1b58d9e3eb0a	62	PostBank Kenya	PAYSTACK	\N	KES	f	\N	KE	Kenya	\N	kepss	ACTIVE	2026-11-01 05:08:58.251678+05:30	2026-11-29 16:17:44.559845+05:30	\N	\N	\N	\N	\N
6c496680-2c8a-45a4-9b68-1ea3f08aec2c	138	NCBA Loop	PAYSTACK	\N	KES	f	\N	KE	Kenya	\N	kepss	ACTIVE	2026-11-01 05:08:58.227677+05:30	2026-11-01 05:08:58.227677+05:30	\N	\N	\N	\N	\N
39796ba5-2495-4403-8e22-a0516c7c4095	60	SBM Bank Kenya	PAYSTACK	\N	KES	f	\N	KE	Kenya	\N	kepss	ACTIVE	2026-11-01 05:08:58.303675+05:30	2026-11-01 05:08:58.303675+05:30	\N	\N	\N	\N	\N
7d9d21ad-a412-4621-a012-a1098a117667	30	SBM Bank Kenya	PAYSTACK	\N	USD	f	\N	KE	Kenya	\N	kepss	ACTIVE	2026-11-01 05:08:58.30868+05:30	2026-11-01 05:08:58.30868+05:30	\N	\N	\N	\N	\N
4d0328a3-e710-4a05-87db-6faf42201440	97	Telkom Kenya	PAYSTACK	\N	KES	f	\N	KE	Kenya	\N	mobile_money	ACTIVE	2026-11-01 05:08:58.378677+05:30	2026-11-01 05:08:58.378677+05:30	\N	\N	\N	\N	\N
58296456-d609-41ce-adce-83ea8a78edc4	67	UMBA Microfinance Bank	PAYSTACK	\N	KES	f	\N	KE	Kenya	\N	kepss	ACTIVE	2026-11-01 05:08:58.401678+05:30	2026-11-01 05:08:58.401678+05:30	\N	\N	\N	\N	\N
fbce16a0-b998-4a8a-aff4-936530e77aa5	32	Unaitas Sacco	PAYSTACK	\N	KES	f	\N	KE	Kenya	\N	kepss	ACTIVE	2026-11-01 05:08:58.406677+05:30	2026-11-01 05:08:58.406677+05:30	\N	\N	\N	\N	\N
1ad358e9-0113-4867-98a5-faabf8e629da	93	Vooma	PAYSTACK	\N	KES	f	\N	KE	Kenya	\N	kepss	ACTIVE	2026-11-01 05:08:58.434678+05:30	2026-11-01 05:08:58.434678+05:30	\N	\N	\N	\N	\N
79d6a1aa-4277-44c3-bfe4-8c2ed84eb171	632005	Absa Bank Limited, South Africa	PAYSTACK	\N	ZAR	f	\N	ZA	South Africa	\N	basa	ACTIVE	2026-11-01 05:10:23.437533+05:30	2026-11-01 05:10:23.437533+05:30	\N	\N	\N	\N	\N
afba8a38-de35-4b38-ae9e-18f830e0c862	410506	Access Bank South Africa	PAYSTACK	\N	ZAR	f	\N	ZA	South Africa	\N	basa	ACTIVE	2026-11-01 05:10:23.440532+05:30	2026-11-01 05:10:23.440532+05:30	\N	\N	\N	\N	\N
6fae1206-3186-4a15-859e-4e516b2997c3	430000	African Bank Limited	PAYSTACK	\N	ZAR	f	\N	ZA	South Africa	\N	basa	ACTIVE	2026-11-01 05:10:23.442533+05:30	2026-11-01 05:10:23.442533+05:30	\N	\N	\N	\N	\N
715a82aa-2638-4a02-9264-4f4dc0362e14	584000	African Business Bank	PAYSTACK	\N	ZAR	f	\N	ZA	South Africa	\N	basa	ACTIVE	2026-11-01 05:10:23.445531+05:30	2026-11-01 05:10:23.445531+05:30	\N	\N	\N	\N	\N
b48b4684-c313-4ef4-9ba4-7a82d2b25c09	800000	Albaraka Bank	PAYSTACK	\N	ZAR	f	\N	ZA	South Africa	\N	basa	ACTIVE	2026-11-01 05:10:23.447533+05:30	2026-11-01 05:10:23.447533+05:30	\N	\N	\N	\N	\N
8e224227-d30f-4705-9a89-6008a029f63c	686000	Bank of China	PAYSTACK	\N	ZAR	f	\N	ZA	South Africa	\N	basa	ACTIVE	2026-11-01 05:10:23.449537+05:30	2026-11-01 05:10:23.449537+05:30	\N	\N	\N	\N	\N
b0330308-97a0-43b7-8873-0de93857eadc	888000	Bank Zero	PAYSTACK	\N	ZAR	f	\N	ZA	South Africa	\N	basa	ACTIVE	2026-11-01 05:10:23.451532+05:30	2026-11-01 05:10:23.451532+05:30	\N	\N	\N	\N	\N
cf3ae07a-7d27-4a25-b6be-52cf5125bdaf	462005	Bidvest Bank Limited	PAYSTACK	\N	ZAR	f	\N	ZA	South Africa	\N	basa	ACTIVE	2026-11-01 05:10:23.454532+05:30	2026-11-01 05:10:23.454532+05:30	\N	\N	\N	\N	\N
7c4cf25e-6b27-40e1-86d9-9fceff2d4b81	470010	Capitec Bank Limited	PAYSTACK	\N	ZAR	f	\N	ZA	South Africa	\N	basa	ACTIVE	2026-11-01 05:10:23.456531+05:30	2026-11-01 05:10:23.456531+05:30	\N	\N	\N	\N	\N
54457172-8c89-474b-a965-1e1e9a633856	450105	Capitec Business	PAYSTACK	\N	ZAR	f	\N	ZA	South Africa	\N	basa	ACTIVE	2026-11-01 05:10:23.459534+05:30	2026-11-01 05:10:23.459534+05:30	\N	\N	\N	\N	\N
a99bd6e3-9a17-4bfa-9ff4-9c7cd277921e	350005	CitiBank	PAYSTACK	\N	ZAR	f	\N	ZA	South Africa	\N	basa	ACTIVE	2026-11-01 05:10:23.461532+05:30	2026-11-01 05:10:23.461532+05:30	\N	\N	\N	\N	\N
9db5c41c-8d68-4e2f-a3eb-ea7389f8b624	679000	Discovery Bank Limited	PAYSTACK	\N	ZAR	f	\N	ZA	South Africa	\N	basa	ACTIVE	2026-11-01 05:10:23.464534+05:30	2026-11-01 05:10:23.464534+05:30	\N	\N	\N	\N	\N
c1cd0d1c-ca48-458c-b1cc-1c8478f2f8e0	591000	Finbond EPE	PAYSTACK	\N	ZAR	f	\N	ZA	South Africa	\N	basa	ACTIVE	2026-11-01 05:10:23.466532+05:30	2026-11-01 05:10:23.466532+05:30	\N	\N	\N	\N	\N
eaed0052-7e01-4035-a29e-c0eee36fb7e6	589000	Finbond Mutual Bank	PAYSTACK	\N	ZAR	f	\N	ZA	South Africa	\N	basa	ACTIVE	2026-11-01 05:10:23.468533+05:30	2026-11-01 05:10:23.468533+05:30	\N	\N	\N	\N	\N
d06a9125-2829-4b7c-97c0-1dad928ce80a	250655	First National Bank	PAYSTACK	\N	ZAR	f	\N	ZA	South Africa	\N	basa	ACTIVE	2026-11-01 05:10:23.470534+05:30	2026-11-01 05:10:23.470534+05:30	\N	\N	\N	\N	\N
75d58b47-60f2-44a7-9db2-e4e6e3032b01	201419	FirstRand Bank	PAYSTACK	\N	ZAR	f	\N	ZA	South Africa	\N	basa	ACTIVE	2026-11-01 05:10:23.473533+05:30	2026-11-01 05:10:23.473533+05:30	\N	\N	\N	\N	\N
0db6fcf2-57ca-4fe9-8390-a1233ee1b6b7	678910	GoTyme Bank	PAYSTACK	\N	ZAR	f	\N	ZA	South Africa	\N	basa	ACTIVE	2026-11-01 05:10:23.475535+05:30	2026-11-01 05:10:23.475535+05:30	\N	\N	\N	\N	\N
1083e565-a987-4489-8d18-1e06639eaef2	570226	HBZ Bank (Westville)	PAYSTACK	\N	ZAR	f	\N	ZA	South Africa	\N	basa	ACTIVE	2026-11-01 05:10:23.478536+05:30	2026-11-01 05:10:23.478536+05:30	\N	\N	\N	\N	\N
81b909df-54b6-4803-8d43-e746c1e13c41	587000	HSBC South Africa	PAYSTACK	\N	ZAR	f	\N	ZA	South Africa	\N	basa	ACTIVE	2026-11-01 05:10:23.480535+05:30	2026-11-01 05:10:23.480535+05:30	\N	\N	\N	\N	\N
b564bf81-e954-4a59-a477-292720c34078	580105	Investec Bank Ltd	PAYSTACK	\N	ZAR	f	\N	ZA	South Africa	\N	basa	ACTIVE	2026-11-01 05:10:23.484534+05:30	2026-11-01 05:10:23.484534+05:30	\N	\N	\N	\N	\N
d228d059-a655-40a5-94c7-2aea824f6a99	432000	JP Morgan South Africa	PAYSTACK	\N	ZAR	f	\N	ZA	South Africa	\N	basa	ACTIVE	2026-11-01 05:10:23.48653+05:30	2026-11-01 05:10:23.48653+05:30	\N	\N	\N	\N	\N
d61b8fd0-465f-44b0-a79d-96b5e2f12aa3	198765	Nedbank	PAYSTACK	\N	ZAR	f	\N	ZA	South Africa	\N	basa	ACTIVE	2026-11-01 05:10:23.489532+05:30	2026-11-01 05:10:23.489532+05:30	\N	\N	\N	\N	\N
359fdf12-9f23-42d3-9439-29a0973ebf2b	585001	Olympus Mobile	PAYSTACK	\N	ZAR	f	\N	ZA	South Africa	\N	basa	ACTIVE	2026-11-01 05:10:23.493534+05:30	2026-11-01 05:10:23.493534+05:30	\N	\N	\N	\N	\N
2ccc581d-182c-4088-aca3-88b5fae85420	352000	OM Bank	PAYSTACK	\N	ZAR	f	\N	ZA	South Africa	\N	basa	ACTIVE	2026-11-01 05:10:23.495532+05:30	2026-11-01 05:10:23.495532+05:30	\N	\N	\N	\N	\N
dc3231ea-de90-4f4d-8829-13e4f1156f23	261251	Rand Merchant Bank	PAYSTACK	\N	ZAR	f	\N	ZA	South Africa	\N	basa	ACTIVE	2026-11-01 05:10:23.498542+05:30	2026-11-01 05:10:23.498542+05:30	\N	\N	\N	\N	\N
84e243e6-38d1-457c-9d63-0a13943d7f40	222026	RMB Private Bank	PAYSTACK	\N	ZAR	f	\N	ZA	South Africa	\N	basa	ACTIVE	2026-11-01 05:10:23.500535+05:30	2026-11-01 05:10:23.500535+05:30	\N	\N	\N	\N	\N
4e08e7fd-ac8d-46f6-90d3-f1c5cb3e573a	683000	SASFIN Bank	PAYSTACK	\N	ZAR	f	\N	ZA	South Africa	\N	basa	ACTIVE	2026-11-01 05:10:23.503534+05:30	2026-11-01 05:10:23.503534+05:30	\N	\N	\N	\N	\N
38681cfa-12aa-4683-abd9-1c432197e87d	351005	Société Générale South Africa	PAYSTACK	\N	ZAR	f	\N	ZA	South Africa	\N	basa	ACTIVE	2026-11-01 05:10:23.505534+05:30	2026-11-01 05:10:23.505534+05:30	\N	\N	\N	\N	\N
41ba664b-be78-4357-b069-1cbb1edbb5e2	410105	South African Bank of Athens	PAYSTACK	\N	ZAR	f	\N	ZA	South Africa	\N	basa	ACTIVE	2026-11-01 05:10:23.508535+05:30	2026-11-01 05:10:23.508535+05:30	\N	\N	\N	\N	\N
e8a52cfe-8c1d-46aa-8ad8-b41caa3593f9	051001	Standard Bank South Africa	PAYSTACK	\N	ZAR	f	\N	ZA	South Africa	\N	basa	ACTIVE	2026-11-01 05:10:23.510533+05:30	2026-11-01 05:10:23.510533+05:30	\N	\N	\N	\N	\N
2b29d125-47c8-4a48-b821-e61108caef41	730020	Standard Chartered Bank	PAYSTACK	\N	ZAR	f	\N	ZA	South Africa	\N	basa	ACTIVE	2026-11-01 05:10:23.512532+05:30	2026-11-01 05:10:23.512532+05:30	\N	\N	\N	\N	\N
0e4f5f70-b998-4a08-9ccd-87ac8436a001	10	Prime Bank Limited	PAYSTACK	\N	USD	f	\N	KE	Kenya	\N	kepss	ACTIVE	2026-11-01 05:08:58.285681+05:30	2026-11-29 16:17:44.593846+05:30	\N	\N	\N	\N	\N
d40c8451-3628-4b5e-a485-eff8ffc97f55	18	Middle East Bank Kenya Ltd	PAYSTACK	\N	USD	f	\N	KE	Kenya	\N	kepss	ACTIVE	2026-11-01 05:08:58.177679+05:30	2026-11-29 16:17:44.471847+05:30	\N	\N	\N	\N	\N
29c0772d-2b45-4f50-a92d-ce914d4bc107	12	National Bank of Kenya Ltd	PAYSTACK	\N	KES	f	\N	KE	Kenya	\N	kepss	ACTIVE	2026-11-01 05:08:58.193675+05:30	2026-11-29 16:17:44.483845+05:30	\N	\N	\N	\N	\N
ebee4fe9-297b-4ee9-ad5e-2d2763f11722	74	Premier Bank Kenya	PAYSTACK	\N	KES	f	\N	KE	Kenya	\N	kepss	ACTIVE	2026-11-01 05:08:58.268677+05:30	2026-11-29 16:17:44.575845+05:30	\N	\N	\N	\N	\N
ff9a1bb7-fe9b-4c9c-9cc6-13631d5f3a7e	66	Sidian Bank Kenya	PAYSTACK	\N	KES	f	\N	KE	Kenya	\N	kepss	ACTIVE	2026-11-01 05:08:58.314678+05:30	2026-11-29 16:17:44.617846+05:30	\N	\N	\N	\N	\N
631fb4e1-d1e1-4c1c-9adf-faab3744519b	49	Spire Bank Kenya	PAYSTACK	\N	USD	f	\N	KE	Kenya	\N	kepss	ACTIVE	2026-11-01 05:08:58.324676+05:30	2026-11-29 16:17:44.631846+05:30	\N	\N	\N	\N	\N
3f698684-10b1-40be-b91e-1b60fca325bb	31	Stanbic Bank Kenya Limited	PAYSTACK	\N	USD	f	\N	KE	Kenya	\N	kepss	ACTIVE	2026-11-01 05:08:58.338676+05:30	2026-11-29 16:17:44.646846+05:30	\N	\N	\N	\N	\N
ed5782b3-64f2-4c1c-aa68-a3d1c8797693	02	Standard Chartered Bank Kenya	PAYSTACK	\N	KES	f	\N	KE	Kenya	\N	kepss	ACTIVE	2026-11-01 05:08:58.348675+05:30	2026-11-29 16:17:44.662848+05:30	\N	\N	\N	\N	\N
f0713bc8-2bf7-48a5-aff6-76d487c7417e	89	Stima Sacco	PAYSTACK	\N	USD	f	\N	KE	Kenya	\N	kepss	ACTIVE	2026-11-01 05:08:58.363678+05:30	2026-11-29 16:17:44.681846+05:30	\N	\N	\N	\N	\N
211bcf7f-dc2a-4c0b-b4c5-91f2ecff650d	76	UBA Kenya Bank Ltd	PAYSTACK	\N	KES	f	\N	KE	Kenya	\N	kepss	ACTIVE	2026-11-01 05:08:58.38569+05:30	2026-11-29 16:17:44.708846+05:30	\N	\N	\N	\N	\N
d171b145-0deb-4c98-9f43-e14174e8eb05	5430	Access Bank Rwanda Plc	PAYSTACK	\N	USD	f	\N	RW	Rwanda	\N	bnr	ACTIVE	2026-11-01 05:09:55.261945+05:30	2026-11-29 16:17:56.291396+05:30	\N	\N	\N	\N	\N
eae8a48e-470b-415c-89d0-96a21611cbfe	5438	Bank of Africa Rwanda Plc	PAYSTACK	\N	USD	f	\N	RW	Rwanda	\N	bnr	ACTIVE	2026-11-01 05:09:55.269944+05:30	2026-11-29 16:17:56.307397+05:30	\N	\N	\N	\N	\N
7ad6771c-4943-4372-bb63-4aee713e8c6a	5431	Bank of Kigali Plc	PAYSTACK	\N	USD	f	\N	RW	Rwanda	\N	bnr	ACTIVE	2026-11-01 05:09:55.274945+05:30	2026-11-29 16:17:56.322399+05:30	\N	\N	\N	\N	\N
aa043f79-e9aa-47ee-9a90-c349ecbdd69b	5436	BPR Bank Rwanda Plc	PAYSTACK	\N	USD	f	\N	RW	Rwanda	\N	bnr	ACTIVE	2026-11-01 05:09:55.279942+05:30	2026-11-29 16:17:56.340399+05:30	\N	\N	\N	\N	\N
b78a7786-ffb7-4060-a953-5b24555e8f53	5437	Cogebanque Pls	PAYSTACK	\N	USD	f	\N	RW	Rwanda	\N	bnr	ACTIVE	2026-11-01 05:09:55.283947+05:30	2026-11-29 16:17:56.354397+05:30	\N	\N	\N	\N	\N
33644408-0cd3-443d-a324-680c43c7ccf8	5440	Ecobank Rwanda Plc	PAYSTACK	\N	USD	f	\N	RW	Rwanda	\N	bnr	ACTIVE	2026-11-01 05:09:55.291944+05:30	2026-11-29 16:17:56.372396+05:30	\N	\N	\N	\N	\N
3ac6f7eb-563b-4c20-b1b0-f5c79ae2733f	5441	Equity Bank Rwanda Plc	PAYSTACK	\N	USD	f	\N	RW	Rwanda	\N	bnr	ACTIVE	2026-11-01 05:09:55.297945+05:30	2026-11-29 16:17:56.380396+05:30	\N	\N	\N	\N	\N
c000c67e-81b5-4f16-bc55-4bc8c38baa6f	5435	Guaranty Trust Bank Rwanda Plc	PAYSTACK	\N	USD	f	\N	RW	Rwanda	\N	bnr	ACTIVE	2026-11-01 05:09:55.302946+05:30	2026-11-29 16:17:56.397399+05:30	\N	\N	\N	\N	\N
52e62f99-9a72-4c17-9ba4-77fccc649872	5439	I&M Bank Rwanda Plc	PAYSTACK	\N	USD	f	\N	RW	Rwanda	\N	bnr	ACTIVE	2026-11-01 05:09:55.307945+05:30	2026-11-29 16:17:56.414396+05:30	\N	\N	\N	\N	\N
b58e450e-01f5-43d7-bde9-204f045b93d6	5432	NCBA Bank Rwanda Plc	PAYSTACK	\N	USD	f	\N	RW	Rwanda	\N	bnr	ACTIVE	2026-11-01 05:09:55.312945+05:30	2026-11-29 16:17:56.432399+05:30	\N	\N	\N	\N	\N
6e5cf2a1-5ec5-436a-99e6-4d2598bf1971	CI006	Banque Internationale pour le Commerce et l'Industrie de la Côte d'Ivoire	PAYSTACK	\N	XOF	f	\N	CI	Côte d'Ivoire	\N	bceao	ACTIVE	2026-11-01 05:10:42.851495+05:30	2026-11-01 05:10:42.851495+05:30	\N	\N	\N	\N	\N
c65897af-cb3d-43a8-97e5-e0ac31be49a4	CI092	Banque Nationale d'Investissement	PAYSTACK	\N	XOF	f	\N	CI	Côte d'Ivoire	\N	bceao	ACTIVE	2026-11-01 05:10:42.853497+05:30	2026-11-01 05:10:42.853497+05:30	\N	\N	\N	\N	\N
970ed31b-afa6-4401-b776-13e674382d27	CI155	Banque Populaire de Côte d'Ivoire	PAYSTACK	\N	XOF	f	\N	CI	Côte d'Ivoire	\N	bceao	ACTIVE	2026-11-01 05:10:42.855496+05:30	2026-11-01 05:10:42.855496+05:30	\N	\N	\N	\N	\N
69976cf1-5063-468e-a823-da766e1dd698	CI131	Bridge Bank Group Côte d'Ivoire	PAYSTACK	\N	XOF	f	\N	CI	Côte d'Ivoire	\N	bceao	ACTIVE	2026-11-01 05:10:42.859495+05:30	2026-11-01 05:10:42.859495+05:30	\N	\N	\N	\N	\N
ae53c18c-2407-48a3-b9b2-9aef2f9fb119	CI154	BSIC Côte d'Ivoire (Banque Sahélo - Saharienne pour l'Investissement et le Commerce)	PAYSTACK	\N	XOF	f	\N	CI	Côte d'Ivoire	\N	bceao	ACTIVE	2026-11-01 05:10:42.861494+05:30	2026-11-01 05:10:42.861494+05:30	\N	\N	\N	\N	\N
c5d18e4c-07aa-4988-9205-62844c37b189	CI118	Citibank Côte d'Ivoire	PAYSTACK	\N	XOF	f	\N	CI	Côte d'Ivoire	\N	bceao	ACTIVE	2026-11-01 05:10:42.863495+05:30	2026-11-01 05:10:42.863495+05:30	\N	\N	\N	\N	\N
89eb0956-f56f-4dcd-9795-3200646789a7	CI166	Coris Bank CI	PAYSTACK	\N	XOF	f	\N	CI	Côte d'Ivoire	\N	bceao	ACTIVE	2026-11-01 05:10:42.865496+05:30	2026-11-01 05:10:42.865496+05:30	\N	\N	\N	\N	\N
04c25a7f-1090-4fd8-965a-dfc52743b223	CI202	Djamo	PAYSTACK	\N	XOF	f	\N	CI	Côte d'Ivoire	\N	bceao	ACTIVE	2026-11-01 05:10:42.867494+05:30	2026-11-01 05:10:42.867494+05:30	\N	\N	\N	\N	\N
da18c1bb-118d-4712-819b-58b2eb4b6be9	CI059	Ecobank Côte d'Ivoire	PAYSTACK	\N	XOF	f	\N	CI	Côte d'Ivoire	\N	bceao	ACTIVE	2026-11-01 05:10:42.870498+05:30	2026-11-01 05:10:42.870498+05:30	\N	\N	\N	\N	\N
c62f49f7-72e9-4e6f-be35-5ed52c424d6c	CI163	GTB Côte d'Ivoire	PAYSTACK	\N	XOF	f	\N	CI	Côte d'Ivoire	\N	bceao	ACTIVE	2026-11-01 05:10:42.872497+05:30	2026-11-01 05:10:42.872497+05:30	\N	\N	\N	\N	\N
0e97bae0-ad2c-4f0d-b900-162582861311	CI201	Julaya	PAYSTACK	\N	XOF	f	\N	CI	Côte d'Ivoire	\N	bceao	ACTIVE	2026-11-01 05:10:42.874495+05:30	2026-11-01 05:10:42.874495+05:30	\N	\N	\N	\N	\N
7a133eb3-d87d-47e7-aa46-10dd481a641b	CI211	Mansa Bank	PAYSTACK	\N	XOF	f	\N	CI	Côte d'Ivoire	\N	bceao	ACTIVE	2026-11-01 05:10:42.876494+05:30	2026-11-01 05:10:42.876494+05:30	\N	\N	\N	\N	\N
b847094a-4a3e-4684-b42a-ee286b162c59	MTN_CI	MTN CIV	PAYSTACK	\N	XOF	f	\N	CI	Côte d'Ivoire	\N	mobile_money	ACTIVE	2026-11-01 05:10:42.878499+05:30	2026-11-01 05:10:42.878499+05:30	\N	\N	\N	\N	\N
fa7f07b3-3fd7-453c-a84d-95b5d13d2f33	CI042	NSIA Banque	PAYSTACK	\N	XOF	f	\N	CI	Côte d'Ivoire	\N	bceao	ACTIVE	2026-11-01 05:10:42.880494+05:30	2026-11-01 05:10:42.880494+05:30	\N	\N	\N	\N	\N
8d53e7c4-76b7-404c-b049-d36c83c3fc9e	CI121	Orabank	PAYSTACK	\N	XOF	f	\N	CI	Côte d'Ivoire	\N	bceao	ACTIVE	2026-11-01 05:10:42.882497+05:30	2026-11-01 05:10:42.882497+05:30	\N	\N	\N	\N	\N
812031af-8ab5-4445-81c4-f3eda031fd07	CI214	Orange Banque	PAYSTACK	\N	XOF	f	\N	CI	Côte d'Ivoire	\N	bceao	ACTIVE	2026-11-01 05:10:42.884497+05:30	2026-11-01 05:10:42.884497+05:30	\N	\N	\N	\N	\N
a9944b38-4443-44c4-b7a1-034173d09459	ORANGE_CI	ORANGE CIV	PAYSTACK	\N	XOF	f	\N	CI	Côte d'Ivoire	\N	mobile_money	ACTIVE	2026-11-01 05:10:42.886497+05:30	2026-11-01 05:10:42.886497+05:30	\N	\N	\N	\N	\N
c8ca34ea-a580-48b1-9655-acf8aa7e2828	CI008	Société Générale de Banques en Côte d'Ivoire	PAYSTACK	\N	XOF	f	\N	CI	Côte d'Ivoire	\N	bceao	ACTIVE	2026-11-01 05:10:42.888497+05:30	2026-11-01 05:10:42.888497+05:30	\N	\N	\N	\N	\N
97ef148f-b7fe-497e-b895-55abb6aec78c	CI007	Société Ivoirienne de Banque	PAYSTACK	\N	XOF	f	\N	CI	Côte d'Ivoire	\N	bceao	ACTIVE	2026-11-01 05:10:42.890494+05:30	2026-11-01 05:10:42.890494+05:30	\N	\N	\N	\N	\N
45095e31-8c7d-4443-9da1-076e411455e9	CI198	Stanbic Bank Côte d'Ivoire	PAYSTACK	\N	XOF	f	\N	CI	Côte d'Ivoire	\N	bceao	ACTIVE	2026-11-01 05:10:42.892495+05:30	2026-11-01 05:10:42.892495+05:30	\N	\N	\N	\N	\N
30d5db56-4bd1-42ac-b0b4-e60cb0d57c26	CI097	Standard Chartered Bank Cote d'Ivoire	PAYSTACK	\N	XOF	f	\N	CI	Côte d'Ivoire	\N	bceao	ACTIVE	2026-11-01 05:10:42.894498+05:30	2026-11-01 05:10:42.894498+05:30	\N	\N	\N	\N	\N
fb7a7cce-d60f-4300-b4f4-6b34ce0ce216	CI150	United Bank for Africa Côte d'Ivoire	PAYSTACK	\N	XOF	f	\N	CI	Côte d'Ivoire	\N	bceao	ACTIVE	2026-11-01 05:10:42.896496+05:30	2026-11-01 05:10:42.896496+05:30	\N	\N	\N	\N	\N
86ac64d8-1271-487e-a901-57389bbe2630	CI112	Versus Bank	PAYSTACK	\N	XOF	f	\N	CI	Côte d'Ivoire	\N	bceao	ACTIVE	2026-11-01 05:10:42.898496+05:30	2026-11-01 05:10:42.898496+05:30	\N	\N	\N	\N	\N
096ecfcb-92e1-47cd-ac0b-6507a4fc5308	WAVE_CI	WAVE CIV	PAYSTACK	\N	XOF	f	\N	CI	Côte d'Ivoire	\N	mobile_money	ACTIVE	2026-11-01 05:10:42.900498+05:30	2026-11-01 05:10:42.900498+05:30	\N	\N	\N	\N	\N
4c4a1a0f-bdb2-48f1-ba01-e86689d42994	50785	Fame Microfinance Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-07 13:42:47.577002+05:30	2026-11-07 13:42:47.577002+05:30	\N	\N	\N	\N	\N
909d3439-76b2-4d58-b3cd-aa4e62c0cac7	AIRTEL	AIRTEL	FLUTTERWAVE	\N	KES	\N	\N	KE	\N	\N	\N	ACTIVE	2026-11-07 13:42:58.469006+05:30	2026-11-07 13:42:58.469006+05:30	\N	\N	\N	\N	\N
9ede6ad3-1a76-437a-bdbb-85483bd7dfbc	070029	Jigawa Savings and Loans Limited	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-03 15:56:19.91785+05:30	2026-11-03 15:56:19.91785+05:30	\N	\N	\N	\N	\N
54bdf00d-2af8-4d28-94c7-18c37a5754f2	090605	ONEUTILITY MFB LIMITED	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-07 13:42:47.875004+05:30	2026-11-07 13:42:47.875004+05:30	\N	\N	\N	\N	\N
cd71c1fc-3426-492f-b80f-98a9f8695fe2	090593	TASUED MICROFINANCE Bank LTD	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-04 17:40:17.769331+05:30	2026-11-04 17:40:17.769331+05:30	\N	\N	\N	\N	\N
caf0de59-9ea5-41ca-8e5e-28cc148dca84	TELKOM	TELKOM	FLUTTERWAVE	\N	KES	\N	\N	KE	\N	\N	\N	ACTIVE	2026-11-07 13:42:58.473005+05:30	2026-11-07 13:42:58.473005+05:30	\N	\N	\N	\N	\N
26777e10-4fec-4c78-8537-1459655f829c	AIRTEL	AIRTEL	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-11-07 13:43:07.600003+05:30	2026-11-07 13:43:07.600003+05:30	\N	\N	\N	\N	\N
519b4fbd-1fae-400c-916c-00339880b94a	HALOTEL	HALOTEL	FLUTTERWAVE	\N	TZS	\N	\N	TZ	\N	\N	\N	ACTIVE	2026-11-07 13:43:07.603005+05:30	2026-11-07 13:43:07.603005+05:30	\N	\N	\N	\N	\N
d05830ab-95ec-45ac-931a-a5e3b8ccfc0e	51134	TURBO MFB	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-15 17:11:36.249874+05:30	2026-11-15 17:11:36.249874+05:30	\N	\N	\N	\N	\N
acde39aa-7b10-4f65-8cf9-9a881339e7ce	030100	Absa Bank Ghana Ltd	PAYSTACK	\N	GHS	f	\N	GH	Ghana	\N	ghipss	ACTIVE	2026-11-01 05:08:16.914918+05:30	2026-11-29 16:17:29.416212+05:30	\N	\N	\N	\N	\N
40d7fef5-0f79-4887-821d-1784a805a4a4	300345	Adehyeman Savings and Loans LTD	PAYSTACK	\N	GHS	f	\N	GH	Ghana	\N	ghipss	ACTIVE	2026-11-01 05:08:16.97892+05:30	2026-11-29 16:17:29.478208+05:30	\N	\N	\N	\N	\N
7e6b3a0e-9bbd-4bf0-9d93-c9776507e2ea	50739	Prospa Capital Microfinance Bank	PAYSTACK	\N	NGN	f	\N	NG	Nigeria	\N	nuban	ACTIVE	2026-11-01 05:08:37.714083+05:30	2026-11-29 16:17:36.488767+05:30	\N	\N	\N	\N	\N
2192f90c-d4ae-4404-adbb-ec80f6c269fe	82	Choice Microfinance Bank	PAYSTACK	\N	KES	f	\N	KE	Kenya	\N	kepss	ACTIVE	2026-11-01 05:08:57.870675+05:30	2026-11-29 16:17:44.029845+05:30	\N	\N	\N	\N	\N
c84e47f4-20c9-46b7-812f-60a7860a4120	07	NCBA Bank Kenya	PAYSTACK	\N	USD	f	\N	KE	Kenya	\N	kepss	ACTIVE	2026-11-01 05:08:58.210676+05:30	2026-11-29 16:17:44.498845+05:30	\N	\N	\N	\N	\N
\.


--
-- TOC entry 5819 (class 0 OID 125772)
-- Dependencies: 241
-- Data for Name: bill_payments; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.bill_payments (id, user_id, provider_id, transaction_id, customer_reference, amount, currency_code, status, created_at, updated_at, idempotency_key, token) FROM stdin;
\.


--
-- TOC entry 5817 (class 0 OID 125723)
-- Dependencies: 239
-- Data for Name: bill_providers; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.bill_providers (id, code, name, category_code, country_code, logo_url, customer_params_schema, fetch_requirement, created_at, updated_at, channel_code, is_crossborder_allowed, active, gateway) FROM stdin;
cd152373-6155-48e3-a501-4e4ecddc284a	BIL108	TIGO VTU	OTHER	GH	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-10-26 21:04:29.588848+05:30	2026-11-29 13:38:02.527508+05:30	BIL108	f	f	FLUTTERWAVE
90ea6574-d88a-4197-92e9-d0a446cb496a	BIL121	Swift Subscription	OTHER	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-10-26 21:04:36.847827+05:30	2026-11-29 13:38:10.587946+05:30	BIL121	f	f	FLUTTERWAVE
16221ef6-ecdb-4596-bb9d-7acb6c5fa68e	ZA_DSTV	DStv South Africa	TV_SUBSCRIPTION	ZA	\N	\N	[{"field": "SMARTCARD_NUMBER", "label": "Smartcard Number"}]	2026-10-23 14:22:11.606555+05:30	2026-10-23 14:22:11.606555+05:30	ZA_DSTV	f	t	FLUTTERWAVE
49120b87-fe6a-4dd8-9732-672bfbc134c3	UG_UMEME	Umeme	UTILITY	UG	\N	\N	[{"field": "METER_NUMBER", "label": "Meter Number"}]	2026-10-23 14:22:11.606555+05:30	2026-10-23 14:22:11.606555+05:30	UG_UMEME	f	t	FLUTTERWAVE
ffa8838b-936c-4011-9331-fb6c3257e688	GH_GWCL	Ghana Water Company Limited	UTILITY	GH	\N	\N	[{"field": "ACCOUNT_NUMBER", "label": "Account Number"}]	2026-10-23 14:22:11.606555+05:30	2026-11-29 13:38:02.510508+05:30	GH_GWCL	f	f	FLUTTERWAVE
138fb7b5-0709-4231-a76f-f2d251f5dbbb	BIL123	SUPER - One Month	OTHER	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-10-26 21:04:36.785827+05:30	2026-11-29 13:38:10.590945+05:30	BIL123	f	f	FLUTTERWAVE
7eb297bc-fc67-4e30-a3bd-b9a33d4978e8	GH_DSTV	DStv Ghana	TV_SUBSCRIPTION	GH	\N	\N	[{"field": "SMARTCARD_NUMBER", "label": "Smartcard Number"}]	2026-10-23 14:22:11.606555+05:30	2026-11-29 13:38:02.519506+05:30	GH_DSTV	f	f	FLUTTERWAVE
c2ee2f39-16d6-467d-a382-a65388036b5f	BIL107	9MOBILE 11.5GB data bundle	OTHER	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-10-26 21:04:36.32983+05:30	2026-11-29 13:38:10.593946+05:30	BIL107	f	f	FLUTTERWAVE
bad37e02-d4d4-4338-83b6-d81d9e6f6cf5	BIL120	GOTV Plus	OTHER	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-10-26 21:04:36.613824+05:30	2026-11-29 13:38:10.602946+05:30	BIL120	f	f	FLUTTERWAVE
a9770ce4-8782-486e-bb34-54e9104ce949	BIL114	PHC DISCO PREPAID TOPUP	OTHER	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-10-26 21:04:36.771826+05:30	2026-11-29 13:38:10.606943+05:30	BIL114	f	f	FLUTTERWAVE
ba94f463-9e35-44d2-a24e-697b2a617b87	NG_EKEDC	Eko Electricity Distribution Company	UTILITY	NG	\N	\N	[{"field": "METER_NUMBER", "label": "Meter Number"}]	2026-10-23 14:22:11.606555+05:30	2026-11-29 13:38:10.609945+05:30	NG_EKEDC	f	f	FLUTTERWAVE
3279b204-c7c8-4fb5-92e3-2ee7ee8ff9a1	NG_DSTV	DStv Nigeria	TV_SUBSCRIPTION	NG	\N	\N	[{"field": "SMARTCARD_NUMBER", "label": "Smartcard Number"}]	2026-10-23 14:22:11.606555+05:30	2026-11-29 13:38:10.613944+05:30	NG_DSTV	f	f	FLUTTERWAVE
9a3da449-c786-4e5b-ba9d-cf54ccf48abb	BIL122	FIRS Payment	OTHER	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-10-26 21:04:36.534826+05:30	2026-11-29 13:38:10.618944+05:30	BIL122	f	f	FLUTTERWAVE
e811e95c-be70-43c4-a564-22fd1c4080cd	BIL103	9MOBILE VTU	OTHER	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-10-26 21:04:36.383827+05:30	2026-11-29 13:38:10.624945+05:30	BIL103	f	f	FLUTTERWAVE
12da4c28-df7e-4d83-8a5b-777221831e4e	BIL138	AIRTEL	OTHER	KE	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-10-26 21:04:43.290698+05:30	2026-11-29 13:38:17.006496+05:30	BIL138	f	f	FLUTTERWAVE
1826e979-f7f6-405d-8b05-af1d94012e33	BIL139	DSTV	OTHER	KE	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-10-26 21:04:43.302687+05:30	2026-11-29 13:38:17.096498+05:30	BIL139	f	f	FLUTTERWAVE
f8324a25-eda0-4d0f-a78d-ab750d7bd28c	BIL140	Postpaid	OTHER	KE	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-10-26 21:04:43.309688+05:30	2026-11-29 13:38:17.161503+05:30	BIL140	f	f	FLUTTERWAVE
122f11be-2a36-47cb-b479-584df2fbd215	KE_KPLC	Kenya Power (KPLC)	UTILITY	KE	\N	\N	[{"field": "ACCOUNT_NUMBER", "label": "Account Number"}]	2026-10-23 14:22:11.606555+05:30	2026-11-29 13:38:17.229501+05:30	KE_KPLC	f	f	FLUTTERWAVE
a2742f9c-4aa2-4938-b36a-5417cdc8430a	KE_DSTV	DStv Kenya	TV_SUBSCRIPTION	KE	\N	\N	[{"field": "SMARTCARD_NUMBER", "label": "Smartcard Number"}]	2026-10-23 14:22:11.606555+05:30	2026-11-29 13:38:17.240505+05:30	KE_DSTV	f	f	FLUTTERWAVE
f47ac6c4-40cb-4b39-bcf4-7b58613bc29a	ZA_ESKOM	Eskom	UTILITY	ZA	\N	\N	[{"field": "METER_NUMBER", "label": "Meter Number"}]	2026-10-23 14:22:11.606555+05:30	2026-10-23 14:22:11.606555+05:30	ZA_ESKOM	f	t	FLUTTERWAVE
363a64e7-c491-4a07-a5ba-065777662429	BIL108	TIGO VTU	OTHERS	GH	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:02.477505+05:30	2026-11-29 13:38:02.477505+05:30	AT133	f	t	FLUTTERWAVE
f61b5c89-8565-4250-b81f-6538e5ccff79	GH_ECG	Electricity Company of Ghana (ECG)	UTILITY	GH	\N	\N	[{"field": "METER_NUMBER", "label": "Meter Number"}]	2026-10-23 14:22:11.606555+05:30	2026-11-29 13:38:02.536507+05:30	GH_ECG	f	f	FLUTTERWAVE
f0cd2625-fb03-4511-a087-09baa68e5ceb	BIL107	9MOBILE 1GB data bundle	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:09.870414+05:30	2026-11-29 13:38:09.870414+05:30	MD128	f	t	FLUTTERWAVE
71cd3cbc-65d9-40d0-8864-0cd2e4017aeb	BIL107	9MOBILE 1.5GB data bundle	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:09.877416+05:30	2026-11-29 13:38:09.877416+05:30	MD129	f	t	FLUTTERWAVE
8c481f84-a286-4454-875c-08e812f57b92	BIL107	9MOBILE 2.5GB data bundle	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:09.882414+05:30	2026-11-29 13:38:09.882414+05:30	MD130	f	t	FLUTTERWAVE
48f9f33f-6b87-4820-9372-e33285e43d58	BIL107	9MOBILE 4GB data bundle	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:09.891413+05:30	2026-11-29 13:38:09.891413+05:30	MD131	f	t	FLUTTERWAVE
ba162deb-5f99-4f4b-93d8-1d9ab4b2deae	BIL107	9MOBILE 11.5GB data bundle	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:09.898412+05:30	2026-11-29 13:38:09.898412+05:30	MD132	f	t	FLUTTERWAVE
12b7987f-9b19-4431-b5c8-9bf00705f7f5	BIL103	9MOBILE VTU	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:09.919414+05:30	2026-11-29 13:38:09.919414+05:30	AT103	f	t	FLUTTERWAVE
3a6e3b1d-0409-43b0-bfb8-dc7f5cd59769	BIL103	9MOBILE VTU	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:09.931412+05:30	2026-11-29 13:38:09.931412+05:30	AT134	f	t	FLUTTERWAVE
0e048767-485d-4386-8494-4230a81e64da	BIL106	AIRTEL 10 MB data bundle	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:09.937413+05:30	2026-11-29 13:38:09.937413+05:30	MD116	f	t	FLUTTERWAVE
cb77ef8b-2ec7-4f68-b2eb-c2e16ae1cdeb	BIL106	AIRTEL 50 MB data bundle	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:09.941412+05:30	2026-11-29 13:38:09.941412+05:30	MD117	f	t	FLUTTERWAVE
7aee2a0f-69eb-401b-9593-231097c6d57a	BIL106	AIRTEL 200 MB data bundle	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:09.945414+05:30	2026-11-29 13:38:09.945414+05:30	MD118	f	t	FLUTTERWAVE
b11519ba-b623-4079-9710-f2826667e1e2	BIL100	AIRTEL VTU	OTHER	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-10-26 21:04:36.486834+05:30	2026-11-29 13:38:10.633945+05:30	BIL100	f	f	FLUTTERWAVE
086881b9-8979-4441-9976-46f5b5539458	BIL111	EKEDC PREPAID TOPUP	OTHER	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-10-26 21:04:36.518824+05:30	2026-11-29 13:38:10.638944+05:30	BIL111	f	f	FLUTTERWAVE
57905bc6-d6da-4d0c-920f-b7fc9ee5332a	BIL116	IBADAN DISCO ELECTRICITY PREPAID	OTHER	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-10-26 21:04:36.638826+05:30	2026-11-29 13:38:10.643943+05:30	BIL116	f	f	FLUTTERWAVE
e1ec8b40-dfb0-45df-b76f-f2ffc8a750a5	BIL110	IKEDC TOP UP (PREPAID)	OTHER	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-10-26 21:04:36.647825+05:30	2026-11-29 13:38:10.647944+05:30	BIL110	f	f	FLUTTERWAVE
1b047f84-b31a-4f2a-9826-b45ba85317fd	BIL102	GLO VTU	OTHER	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-10-26 21:04:36.604824+05:30	2026-11-29 13:38:10.653943+05:30	BIL102	f	f	FLUTTERWAVE
f7a3e901-4686-4353-b4d0-48860e76ff9e	BIL127	IPNX Payment	OTHER	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-10-26 21:04:36.654825+05:30	2026-11-29 13:38:10.655945+05:30	BIL127	f	f	FLUTTERWAVE
ca80353a-f7c4-4c13-8ce5-98d47e99bd74	BIL126	LCC Top up	OTHER	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-10-26 21:04:36.68583+05:30	2026-11-29 13:38:10.660944+05:30	BIL126	f	f	FLUTTERWAVE
cbeee7d5-fef7-4124-aeb7-e381a0a907a5	BIL136	MTN Hynet Payment	OTHER	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-10-26 21:04:36.762825+05:30	2026-11-29 13:38:10.665943+05:30	BIL136	f	f	FLUTTERWAVE
3b7c3992-69cf-49b7-a0d0-2032424aae22	BIL099	AIRTIME	OTHER	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-10-26 21:04:36.764826+05:30	2026-11-29 13:38:10.670944+05:30	BIL099	f	f	FLUTTERWAVE
4e003b70-05d7-428c-b695-233d3241d7f2	BIL133	Dealer POS Payments	OTHER	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-10-26 21:04:36.767825+05:30	2026-11-29 13:38:10.677944+05:30	BIL133	f	f	FLUTTERWAVE
11b424dc-6ded-4bf3-9079-ba15c5f6bcbc	BIL101	Smile 1GB Data Bundle	OTHER	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-10-26 21:04:36.778825+05:30	2026-11-29 13:38:10.682943+05:30	BIL101	f	f	FLUTTERWAVE
9860b28f-ff87-43ed-a771-13ff502fc194	BIL125	TOP UP ACCOUNT	OTHER	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-10-26 21:04:36.781826+05:30	2026-11-29 13:38:10.687942+05:30	BIL125	f	f	FLUTTERWAVE
4acf7a83-1146-467f-a429-8160cf1e02e5	BIL112	KADUNA TOP UP	OTHER	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-10-26 21:04:36.66683+05:30	2026-11-29 13:38:10.692944+05:30	BIL112	f	f	FLUTTERWAVE
20866910-5034-44a7-856f-5ba4da6aec4b	BIL106	AIRTEL 10GB data bundle	OTHER	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-10-26 21:04:36.392832+05:30	2026-11-29 13:38:10.697945+05:30	BIL106	f	f	FLUTTERWAVE
bef50f04-cd2b-453f-a637-ed3293496f08	BIL118	BENIN DISCO ELECTRICITY BILLS (Prepaid)	OTHER	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-10-26 21:04:36.491838+05:30	2026-11-29 13:38:10.702944+05:30	BIL118	f	f	FLUTTERWAVE
4e7e6b29-4b2c-4cc7-abb0-b9fba7a7755b	BIL132	Courier Services	OTHER	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-10-26 21:04:36.498824+05:30	2026-11-29 13:38:10.707945+05:30	BIL132	f	f	FLUTTERWAVE
14f4a8d5-e778-4995-b301-221d36c3510c	BIL117	ENUGU DISCO ELECTRIC BILLS POSTPAID TOPUP	OTHER	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-10-26 21:04:36.520824+05:30	2026-11-29 13:38:10.714944+05:30	BIL117	f	f	FLUTTERWAVE
798667e3-a9be-45bc-a385-f58aa163d019	BIL130	FIRS Education Tax	OTHER	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-10-26 21:04:36.527829+05:30	2026-11-29 13:38:10.719946+05:30	BIL130	f	f	FLUTTERWAVE
b451e5f8-11b3-4360-918d-d5b0c3a73083	BIL105	GLO 5GB data bundle	OTHER	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-10-26 21:04:36.538833+05:30	2026-11-29 13:38:10.723945+05:30	BIL105	f	f	FLUTTERWAVE
a7f0b967-f151-47e7-846e-43245b469941	BIL113	IKEDC  POSTPAID	OTHER	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-10-26 21:04:36.641828+05:30	2026-11-29 13:38:10.728944+05:30	BIL113	f	f	FLUTTERWAVE
fadd8348-5290-4e1d-9497-f24b9c9cd18e	BIL119	DSTV Payment	OTHER	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-10-26 21:04:36.506833+05:30	2026-11-29 13:38:10.733944+05:30	BIL119	f	f	FLUTTERWAVE
cd377e1e-ba60-416a-953b-885bd9e7e413	BIL129	Unlimited Starter Plan	OTHER	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-10-26 21:04:36.658831+05:30	2026-11-29 13:38:10.738944+05:30	BIL129	f	f	FLUTTERWAVE
29aa3dec-946f-4d08-bdd1-c0bf55c93e9e	BIL115	KANO DISCO POSTPAID TOPUP	OTHER	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-10-26 21:04:36.679824+05:30	2026-11-29 13:38:10.743943+05:30	BIL115	f	f	FLUTTERWAVE
0fba2a94-5cdc-4b11-bc2b-19c9e798094f	BIL104	MTN 5 GB data bundle	OTHER	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-10-26 21:04:36.691824+05:30	2026-11-29 13:38:10.748943+05:30	BIL104	f	f	FLUTTERWAVE
e5b88b1e-e3d6-4d74-a7fa-4a8c21b41d43	BIL106	AIRTEL 350 MB data bundle	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:09.954415+05:30	2026-11-29 13:38:09.954415+05:30	MD119	f	t	FLUTTERWAVE
9f4bf131-e94c-4fc6-ba4b-fc2e48cd7fa9	BIL106	AIRTEL 750 MB data bundle	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:09.960412+05:30	2026-11-29 13:38:09.960412+05:30	MD120	f	t	FLUTTERWAVE
8b9b99e5-ca42-4eb4-a722-45e6a79fb2b5	BIL106	AIRTEL 1.3GB data bundle	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:09.963414+05:30	2026-11-29 13:38:09.963414+05:30	MD121	f	t	FLUTTERWAVE
7229daae-dbcb-4af8-9b90-0ca55e34549c	BIL106	AIRTEL 3.5GB data bundle	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:09.966412+05:30	2026-11-29 13:38:09.966412+05:30	MD122	f	t	FLUTTERWAVE
0ee1e792-7cfb-4cd6-b2f4-5890398a59fd	BIL106	AIRTEL 5GB data bundle	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:09.969412+05:30	2026-11-29 13:38:09.969412+05:30	MD123	f	t	FLUTTERWAVE
3ec8d833-8527-440b-9fa8-a3ca6b395368	BIL106	AIRTEL 7GB data bundle	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:09.972412+05:30	2026-11-29 13:38:09.972412+05:30	MD124	f	t	FLUTTERWAVE
5c0df99e-0653-49c2-b5c1-7deb16e99d65	BIL106	AIRTEL 9GB data bundle	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:09.976412+05:30	2026-11-29 13:38:09.976412+05:30	MD125	f	t	FLUTTERWAVE
d933298e-00e7-44d0-8169-c9c5971309fa	BIL106	AIRTEL 10GB data bundle	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:09.982412+05:30	2026-11-29 13:38:09.982412+05:30	MD126	f	t	FLUTTERWAVE
39285e62-4f36-4aea-8223-7d2e09a69703	BIL128	Airtel Dealer payment	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.027415+05:30	2026-11-29 13:38:10.027415+05:30	DP212	f	t	FLUTTERWAVE
c51c1c27-6922-4541-acc5-72d3ca54b0df	BIL100	AIRTEL VTU	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.029411+05:30	2026-11-29 13:38:10.029411+05:30	AT100	f	t	FLUTTERWAVE
be68415e-4214-4dc3-bcae-b48ad336395e	BIL118	BENIN DISCO ELECTRICITY BILLS (Postpaid)	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.038415+05:30	2026-11-29 13:38:10.038415+05:30	UB161	f	t	FLUTTERWAVE
63f1a9fa-1a52-437f-a26c-58e7e9e7cf61	BIL118	BENIN DISCO ELECTRICITY BILLS (Prepaid)	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.043415+05:30	2026-11-29 13:38:10.043415+05:30	UB160	f	t	FLUTTERWAVE
b72104d2-091a-4765-b2d4-b2e587e1ef52	BIL132	DHL shipping payments	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.048413+05:30	2026-11-29 13:38:10.048413+05:30	AT217	f	t	FLUTTERWAVE
33cd1416-cadf-4a60-afcc-18a5dbaf3dc0	BIL132	Courier Services	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.051413+05:30	2026-11-29 13:38:10.051413+05:30	TL146	f	t	FLUTTERWAVE
0ce74f08-efb6-46e3-b843-fe22ca876ee6	BIL119	DSTV Access	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.066412+05:30	2026-11-29 13:38:10.066412+05:30	CB141	f	t	FLUTTERWAVE
363cf0a6-414f-4459-a85d-d8f02cb5f0ea	BIL111	EKEDC PREPAID TOPUP	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.079412+05:30	2026-11-29 13:38:10.079412+05:30	UB136	f	t	FLUTTERWAVE
89ab5c69-4098-415a-b2a3-5020b100d3de	BIL117	ENUGU DISCO ELECTRIC BILLS PREPAID TOPUP	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.082413+05:30	2026-11-29 13:38:10.082413+05:30	UB166	f	t	FLUTTERWAVE
6f423cf4-0783-4986-9325-e1f20f0994bf	BIL117	ENUGU DISCO ELECTRIC BILLS POSTPAID TOPUP	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.095416+05:30	2026-11-29 13:38:10.095416+05:30	UB167	f	t	FLUTTERWAVE
e956c298-0833-4972-92df-47f565c413f2	BIL130	FIRS Company Tax Payment	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.099413+05:30	2026-11-29 13:38:10.099413+05:30	TP214	f	t	FLUTTERWAVE
52022735-9498-44e4-925e-5389eafab382	BIL130	FIRS Education Tax	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.109411+05:30	2026-11-29 13:38:10.109411+05:30	TP215	f	t	FLUTTERWAVE
ad04cdb4-5404-49bf-aec9-a67e9ca99502	BIL122	FIRS Payment	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.112415+05:30	2026-11-29 13:38:10.112415+05:30	TP143	f	t	FLUTTERWAVE
1c025e4e-4c37-455f-8f4f-979f770148b1	BIL105	GLO 35 MB data bundle	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.121412+05:30	2026-11-29 13:38:10.121412+05:30	MD110	f	t	FLUTTERWAVE
6a938ab4-5c3a-4926-8790-6c141b6c3a87	BIL105	GLO 100 MB data bundle	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.126414+05:30	2026-11-29 13:38:10.126414+05:30	MD111	f	t	FLUTTERWAVE
1613cda8-dd01-459a-ae79-ad1f3e7096bf	BIL105	GLO 800 MB data bundle	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.131416+05:30	2026-11-29 13:38:10.131416+05:30	MD112	f	t	FLUTTERWAVE
2e52a07f-d9b9-4b2a-9c34-56e18eb37df9	BIL105	GLO 1.6GB data bundle	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.139414+05:30	2026-11-29 13:38:10.139414+05:30	MD113	f	t	FLUTTERWAVE
5f81b898-1539-45d0-8171-1de19b2e28d3	BIL105	GLO 3.75GB data bundle	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.146414+05:30	2026-11-29 13:38:10.146414+05:30	MD114	f	t	FLUTTERWAVE
c496c038-fdbf-44a9-ae97-b4c0ef6f36d7	BIL105	GLO 5GB data bundle	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.149411+05:30	2026-11-29 13:38:10.149411+05:30	MD115	f	t	FLUTTERWAVE
909fb6de-d829-4da0-ba04-c799e1e84556	BIL102	GLO VTU	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.168414+05:30	2026-11-29 13:38:10.168414+05:30	AT133	f	t	FLUTTERWAVE
2f9989de-d155-4aac-8a7f-aca4df9612ea	BIL102	GLO VTU	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.173415+05:30	2026-11-29 13:38:10.173415+05:30	AT102	f	t	FLUTTERWAVE
60adcbeb-2c80-44ff-8073-48883db5f75c	BIL120	GOTV Light Quarterly	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.180414+05:30	2026-11-29 13:38:10.180414+05:30	CB137	f	t	FLUTTERWAVE
b747a830-1b22-4ad5-80cc-42c829e6b73f	BIL120	GOTV Value	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.185415+05:30	2026-11-29 13:38:10.185415+05:30	CB138	f	t	FLUTTERWAVE
86fa547b-c416-4594-b25b-769a95350aaf	BIL120	GOTV Plus	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.191417+05:30	2026-11-29 13:38:10.192415+05:30	CB139	f	t	FLUTTERWAVE
6081efd7-d5d8-44a6-9a24-0ca4217c6314	BIL116	IBADAN DISCO ELECTRICITY PREPAID	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.205944+05:30	2026-11-29 13:38:10.205944+05:30	UB165	f	t	FLUTTERWAVE
f3eac013-f374-4f50-b1b0-10d7fde65688	BIL113	IKEDC  PREPAID	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.209948+05:30	2026-11-29 13:38:10.209948+05:30	UB159	f	t	FLUTTERWAVE
ad9e3414-5985-49e4-9898-f6e6ff308f5f	BIL113	IKEDC  POSTPAID	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.215947+05:30	2026-11-29 13:38:10.215947+05:30	UB160	f	t	FLUTTERWAVE
c5dded9a-2eb3-4b42-80d7-277fe2703058	BIL110	IKEDC TOP UP (PREPAID)	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.222943+05:30	2026-11-29 13:38:10.222943+05:30	UB134	f	t	FLUTTERWAVE
6a9c4a1b-72da-4f02-afa8-a0ed964f2c0e	BIL127	IPNX Payment	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.232945+05:30	2026-11-29 13:38:10.232945+05:30	IS145	f	t	FLUTTERWAVE
5ebf7233-8e6b-48f1-8497-045f4b7b9515	BIL129	ipNX Family Plan	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.242947+05:30	2026-11-29 13:38:10.242947+05:30	IS213	f	t	FLUTTERWAVE
ca05e22c-e0e6-466f-9c7d-0abe93ed679e	BIL129	Starter Basic Plan	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.249948+05:30	2026-11-29 13:38:10.249948+05:30	IS380	f	t	FLUTTERWAVE
dda7a6ea-54ba-4ef0-b25f-18471a3a20f9	BIL129	Unlimited Starter Plan	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.257944+05:30	2026-11-29 13:38:10.257944+05:30	IS381	f	t	FLUTTERWAVE
ec8e0cff-64a7-4660-aad4-79b577ea1019	BIL112	KADUNA DISCO PREPAID TOPUP	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.265945+05:30	2026-11-29 13:38:10.265945+05:30	UB157	f	t	FLUTTERWAVE
38001b52-ad73-494b-9175-8247a6380a5b	BIL112	KADUNA DISCO POSTPAID TOPUP	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.272944+05:30	2026-11-29 13:38:10.272944+05:30	UB158	f	t	FLUTTERWAVE
1173ca61-d6e3-4b1f-8f14-9cc99330b208	BIL112	KADUNA TOP UP	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.280948+05:30	2026-11-29 13:38:10.280948+05:30	UB135	f	t	FLUTTERWAVE
15692697-de9d-4c44-8c07-6b6603325645	BIL115	KANO DISCO PREPAID TOPUP	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.290947+05:30	2026-11-29 13:38:10.290947+05:30	UB163	f	t	FLUTTERWAVE
bf8a4870-d05d-4961-adfb-5955dd9022e9	BIL115	KANO DISCO POSTPAID TOPUP	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.297946+05:30	2026-11-29 13:38:10.297946+05:30	UB164	f	t	FLUTTERWAVE
f23673c4-8b78-45cd-b52a-b0327e32eded	BIL126	LCC Top up	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.306946+05:30	2026-11-29 13:38:10.306946+05:30	UB144	f	t	FLUTTERWAVE
61b9a8d9-923e-4f71-b985-fb619b539ad8	BIL126	LCC Top up	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.315944+05:30	2026-11-29 13:38:10.315944+05:30	IS210	f	t	FLUTTERWAVE
cf03b7f6-176b-48bd-bff8-31cbe0be5123	BIL104	MTN 50 MB	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.322944+05:30	2026-11-29 13:38:10.322944+05:30	MD104	f	t	FLUTTERWAVE
4a7f723a-c64f-4875-85d0-107df413d86f	BIL104	MTN 150 MB	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.330946+05:30	2026-11-29 13:38:10.330946+05:30	MD105	f	t	FLUTTERWAVE
9b6cb318-894f-42ac-a008-00ab113998f0	BIL104	MTN 750 MB	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.338944+05:30	2026-11-29 13:38:10.338944+05:30	MD106	f	t	FLUTTERWAVE
fbac822b-d0f3-4e7c-99a6-ef7431e058d3	BIL104	MTN 1.5 GB	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.349945+05:30	2026-11-29 13:38:10.350948+05:30	MD107	f	t	FLUTTERWAVE
46ba3049-071e-4d85-9c79-e8cc902bde44	BIL104	MTN 3.5 GB	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.372945+05:30	2026-11-29 13:38:10.372945+05:30	MD108	f	t	FLUTTERWAVE
580654db-f441-49c9-a565-cba662ef9a01	BIL104	MTN 5 GB data bundle	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.376947+05:30	2026-11-29 13:38:10.376947+05:30	MD109	f	t	FLUTTERWAVE
dba5ceb9-4c37-43df-9b7c-f2447d34c04d	BIL136	MTN Hynet Payment	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.412945+05:30	2026-11-29 13:38:10.412945+05:30	IS223	f	t	FLUTTERWAVE
2cd8ba10-4d0e-4bd3-bfbc-91500c19003c	BIL099	AIRTIME	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.416946+05:30	2026-11-29 13:38:10.416946+05:30	AT099	f	t	FLUTTERWAVE
9a1bb0af-fc72-4539-ae3c-be02fa6e3af9	BIL133	Dealer POS Payments	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.422943+05:30	2026-11-29 13:38:10.425941+05:30	DP147	f	t	FLUTTERWAVE
b30a32c0-73b9-4aa6-a43c-57417b44b9aa	BIL114	PHC DISCO POSTPAID TOPUP	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.434943+05:30	2026-11-29 13:38:10.434943+05:30	UB161	f	t	FLUTTERWAVE
2f069bc2-e7cf-440e-971f-a0f9e1c55427	BIL114	PHC DISCO PREPAID TOPUP	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.438945+05:30	2026-11-29 13:38:10.438945+05:30	UB162	f	t	FLUTTERWAVE
173bfd6d-394a-4dfe-a248-13704266d346	BIL101	Smile 1GB Data Bundle	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.441947+05:30	2026-11-29 13:38:10.442947+05:30	IS101	f	t	FLUTTERWAVE
78b6bee5-76a4-44c5-95c4-f28c5711a87d	BIL125	TOP UP ACCOUNT	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.448947+05:30	2026-11-29 13:38:10.448947+05:30	IS211	f	t	FLUTTERWAVE
72b5da42-717b-4659-8ba9-e55d862dbd97	BIL123	NOVA - One Day	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.454943+05:30	2026-11-29 13:38:10.455944+05:30	CB189	f	t	FLUTTERWAVE
febf46c3-c772-4ed4-9520-13e582ba3bd0	BIL123	NOVA - One Week	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.458944+05:30	2026-11-29 13:38:10.458944+05:30	CB190	f	t	FLUTTERWAVE
f0b1f593-40c0-43cc-ac7e-7d13d5a6ce36	BIL123	NOVA - One Month	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.467946+05:30	2026-11-29 13:38:10.467946+05:30	CB191	f	t	FLUTTERWAVE
68b59212-f2a7-45fc-b5c0-124d7e4dc85a	BIL123	BASIC - One Day	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.479945+05:30	2026-11-29 13:38:10.479945+05:30	CB192	f	t	FLUTTERWAVE
1abf5ba6-cbfc-439c-80e2-cbc439403858	BIL123	BASIC - One Week	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.484947+05:30	2026-11-29 13:38:10.484947+05:30	CB193	f	t	FLUTTERWAVE
bdd8f7c2-8d68-48d3-9d7f-ad2e80960c5d	BIL123	BASIC - One Month	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.488948+05:30	2026-11-29 13:38:10.488948+05:30	CB260	f	t	FLUTTERWAVE
45af07dc-1930-42fa-8a75-a66fab42b359	BIL123	SMART - One Day	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.497944+05:30	2026-11-29 13:38:10.497944+05:30	CB261	f	t	FLUTTERWAVE
79dc6fe3-f9b8-465a-ad94-8d1037ced341	BIL123	SMART - One Week	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.503945+05:30	2026-11-29 13:38:10.503945+05:30	CB262	f	t	FLUTTERWAVE
351c2b19-e4a7-4789-894d-2cb63f7015bd	BIL123	SMART - One Month	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.511945+05:30	2026-11-29 13:38:10.511945+05:30	CB263	f	t	FLUTTERWAVE
97c25bfd-f073-4c9e-88cd-2a1cb52324dd	BIL123	CLASSIC - One Day	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.513942+05:30	2026-11-29 13:38:10.513942+05:30	CB264	f	t	FLUTTERWAVE
2b3286e8-8ebd-4a11-90f7-055a93cd0970	BIL123	CLASSIC - One Week	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.518943+05:30	2026-11-29 13:38:10.518943+05:30	CB265	f	t	FLUTTERWAVE
c824c549-539f-4cd1-914a-e860186a5121	BIL123	CLASSIC - One month	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.521943+05:30	2026-11-29 13:38:10.521943+05:30	CB266	f	t	FLUTTERWAVE
b4866e22-6bbd-4a64-a868-e413ce1183bf	BIL123	UNIQUE - One Day	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.526943+05:30	2026-11-29 13:38:10.526943+05:30	CB267	f	t	FLUTTERWAVE
57823a1b-9914-480d-8191-e005b879b43f	BIL123	UNIQUE - One Week	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.533942+05:30	2026-11-29 13:38:10.533942+05:30	CB268	f	t	FLUTTERWAVE
f363db24-eba5-4c0a-b7ab-fabcb0144f84	BIL123	UNIQUE - One Month	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.536942+05:30	2026-11-29 13:38:10.536942+05:30	CB269	f	t	FLUTTERWAVE
1f18e99a-e5e8-4d57-bd01-5134a2e39344	BIL123	SUPER - One Day	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.539946+05:30	2026-11-29 13:38:10.539946+05:30	CB270	f	t	FLUTTERWAVE
41ea944a-6c07-4a9c-8d71-cfa68ff53b57	BIL123	SUPER - One Week	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.543945+05:30	2026-11-29 13:38:10.543945+05:30	CB271	f	t	FLUTTERWAVE
a5f5f422-e30f-4773-9d7c-faaad5117977	BIL123	SUPER - One Month	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.548947+05:30	2026-11-29 13:38:10.548947+05:30	CB272	f	t	FLUTTERWAVE
6a183a20-a645-4dd3-aed4-aff93eae871b	BIL121	Swift Subscription	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.552943+05:30	2026-11-29 13:38:10.552943+05:30	IS142	f	t	FLUTTERWAVE
0a68f731-419a-4080-9006-b2e6322f0543	BIL128	Airtel Dealer payment	OTHER	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-10-26 21:04:36.484825+05:30	2026-11-29 13:38:10.628945+05:30	BIL128	f	f	FLUTTERWAVE
46ebfeb4-0f83-4ac5-bd66-0f1a118b8359	BIL138	AIRTEL	OTHERS	KE	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:16.455505+05:30	2026-11-29 13:38:16.455505+05:30	AT152	f	t	FLUTTERWAVE
88a22364-21e3-4f15-93d5-fd3fc551f980	BIL139	DSTV	OTHERS	KE	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:16.50351+05:30	2026-11-29 13:38:16.50351+05:30	CB153	f	t	FLUTTERWAVE
b04ec1c9-3913-4883-9d3e-794f2286a8d1	BIL140	Prepaid	OTHERS	KE	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:16.684502+05:30	2026-11-29 13:38:16.685522+05:30	UB154	f	t	FLUTTERWAVE
d6c04211-8761-4bf9-9c5f-f0c0f2633ec8	BIL140	Postpaid	OTHERS	KE	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:16.774501+05:30	2026-11-29 13:38:16.774501+05:30	UB155	f	t	FLUTTERWAVE
736b7309-ac11-4c5b-8103-299101cfcd28	BIL119	DSTV Payment	OTHERS	NG	\N	\N	[{"field": "customer_account", "label": "Customer account number"}]	2026-11-29 13:38:10.060415+05:30	2026-11-29 16:17:41.267329+05:30	CB140	f	t	FLUTTERWAVE
\.


--
-- TOC entry 5867 (class 0 OID 164106)
-- Dependencies: 289
-- Data for Name: business_branches; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.business_branches (id, business_id, name, address, city, state, created_at, updated_at) FROM stdin;
\.


--
-- TOC entry 5814 (class 0 OID 125651)
-- Dependencies: 236
-- Data for Name: cards; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.cards (id, name, brand, card_type, description, active, created_at, updated_at) FROM stdin;
c0000000-0000-4000-8000-000000000001	Virtual Visa	VISA	VIRTUAL_CARD	Default virtual card	t	2026-10-23 14:22:19.474167+05:30	2026-10-23 14:22:19.474167+05:30
c0000000-0000-4000-8000-000000000002	Virtual Mastercard	MASTERCARD	VIRTUAL_CARD	Online payments card	t	2026-10-23 14:22:19.474167+05:30	2026-10-23 14:22:19.474167+05:30
c0000000-0000-4000-8000-000000000004	Virtual Verve	VERVE	VIRTUAL_CARD	Local scheme virtual card	t	2026-10-23 14:22:19.474167+05:30	2026-10-23 14:22:19.474167+05:30
c0000000-0000-4000-8000-000000000003	Physical Visa	VISA	PHYSICAL_CARD	NFC tap-to-pay card	t	2026-10-23 14:22:19.474167+05:30	2026-10-23 14:22:19.474167+05:30
c0000000-0000-4000-8000-000000000005	Physical Mastercard	MASTERCARD	PHYSICAL_CARD	Premium metal card	t	2026-10-23 14:22:19.474167+05:30	2026-10-23 14:22:19.474167+05:30
\.


--
-- TOC entry 5836 (class 0 OID 126290)
-- Dependencies: 258
-- Data for Name: challenges; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.challenges (id, title, description, category, challenge_type, duration_days, active, start_date, end_date, created_at, updated_at, reward_id, reward) FROM stdin;
11111111-1111-1111-1111-111111111111	30-Day Emergency Cushion	Save $100 over the next 30 days to build your initial safety net and earn bonus reward points.	SAVINGS	SAVINGS_GOAL	30	t	\N	\N	2026-10-23 14:22:14.920473	2026-10-23 14:22:14.920473	\N	POINTS
22222222-2222-2222-2222-222222222222	7-Day Quick Saver Sprint	Kickstart your savings habit by putting away $20 in just one week to unlock a Mystery Bronze Gift Box.	SAVINGS	FIXED_AMOUNT	7	t	\N	\N	2026-10-23 14:22:14.926152	2026-10-23 14:22:14.926152	\N	GIFT_BOX
33333333-3333-3333-3333-333333333333	14-Day Consistency Master	Deposit funds toward your goals across 14 consecutive days to achieve a total of $70 and earn 1% cashback on your next wallet transaction.	STREAK	RECURRING_DAILY	14	t	\N	\N	2026-10-23 14:22:14.927664	2026-10-23 14:22:14.927664	\N	CASHBACK
44444444-4444-4444-4444-444444444444	60-Day Wealth Accumulator	Challenge yourself to save up to $500 over 60 days. Unlocks higher reward tiers as you reach milestones!	SAVINGS	SAVINGS_GOAL	60	t	\N	\N	2026-10-23 14:22:14.929074	2026-10-23 14:22:14.929074	\N	POINTS
55555555-5555-5555-5555-555555555555	Investment Pioneer	Allocate $50 into any ZGrow investment pool within 15 days to earn the Early Investor Badge and 1,000 Points.	INVESTMENT	FIXED_AMOUNT	15	t	\N	\N	2026-10-23 14:22:14.931668	2026-10-23 14:22:14.931668	\N	BADGE
66666666-6666-6666-6666-666666666666	21-Day No-Spend Sprint	Skip non-essential spending for 21 days and stash GHS 150 toward your emergency fund. Earn 400 points on completion.	SPENDING_LIMIT	SAVINGS_GOAL	21	t	\N	\N	2026-10-23 14:22:16.911134	2026-10-23 14:22:16.911134	\N	POINTS
77777777-7777-7777-7777-777777777777	Weekend Hustle Booster	Top up any savings wallet with GHS 50 every weekend for 4 weekends in a row. Unlock the Hustler Badge.	STREAK	RECURRING_DAILY	28	t	\N	\N	2026-10-23 14:22:16.920376	2026-10-23 14:22:16.920376	\N	BADGE
88888888-8888-8888-8888-888888888888	Round-Up Reserve Builder	Round every wallet spend up to the nearest GHS 5 for 30 days and bank the difference. Target: GHS 200 for a cashback pass.	SAVINGS	SAVINGS_GOAL	30	t	\N	\N	2026-10-23 14:22:16.921198	2026-10-23 14:22:16.921198	\N	CASHBACK
99999999-9999-9999-9999-999999999999	Micro-Investor Starter	Put GHS 30 into any investment pool within 10 days. First-timers earn 250 points plus the Starter Badge.	INVESTMENT	FIXED_AMOUNT	10	t	\N	\N	2026-10-23 14:22:16.921915	2026-10-23 14:22:16.921915	\N	POINTS
aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa	7-Day Coffee Skip	Skip the daily coffee run for 7 days and save GHS 70. A quick win worth 150 points.	SPENDING_LIMIT	FIXED_AMOUNT	7	t	\N	\N	2026-10-23 14:22:16.922651	2026-10-23 14:22:16.922651	\N	POINTS
bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb	Payday 10% Rule	Move 10% of your next two paychecks (GHS 300 total) into savings before you spend a cedi. Unlocks a silver gift box.	SAVINGS	SAVINGS_GOAL	60	t	\N	\N	2026-10-23 14:22:16.923352	2026-10-23 14:22:16.923352	\N	GIFT_BOX
\.


--
-- TOC entry 5839 (class 0 OID 126345)
-- Dependencies: 261
-- Data for Name: challenges_progress; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.challenges_progress (id, user_challenge_id, amount_contributed, new_total_amount, transaction_reference, notes, created_at) FROM stdin;
c3b7b05d-9d92-47df-b592-2caf90d8845e	7f6ccbc2-2819-4da2-a812-85d90815a179	20.0000	20.0000	\N	Initial seeded contribution	2026-10-23 14:22:17.758717
8bfe41f9-9288-4149-95fa-3ff35a42958d	8bbc83f0-4c3f-41d6-be4c-5b6f35337e89	20.0000	20.0000	\N	Initial seeded contribution	2026-10-23 14:22:17.758717
bc20ada0-75de-466e-b3f6-07de3c327336	fe233a50-49be-431b-b699-244c11fc3fee	20.0000	20.0000	\N	Initial seeded contribution	2026-10-23 14:22:17.758717
58c15e78-d565-4aef-a4f4-59dc67c994cc	4e8d9469-939d-4c18-9705-d1ed458c46cc	20.0000	20.0000	\N	Initial seeded contribution	2026-10-23 14:22:17.758717
3dce6273-a296-4220-a8d8-8928ebca501c	50fa8a37-fdaf-4469-b7e8-59e50b2a0132	20.0000	20.0000	\N	Initial seeded contribution	2026-10-23 14:22:17.758717
\.


--
-- TOC entry 5837 (class 0 OID 126309)
-- Dependencies: 259
-- Data for Name: challenges_targets; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.challenges_targets (id, challenge_id, target_amount, reward_type, reward_value, tier_level, created_at) FROM stdin;
9ab9a78c-84e8-400b-89c4-e8b5a2a2bf00	11111111-1111-1111-1111-111111111111	100.0000	POINTS	500	1	2026-10-23 14:22:14.922515
4d11e808-a516-4558-9322-e8df6b4480ac	22222222-2222-2222-2222-222222222222	20.0000	GIFT_BOX	BRONZE_BOX_LVL1	1	2026-10-23 14:22:14.926848
95bfcf9d-ca19-46c2-abb9-e8682ca60013	33333333-3333-3333-3333-333333333333	70.0000	CASHBACK	1_PERCENT_CASHBACK_PASS	1	2026-10-23 14:22:14.928255
37ce0e18-5f88-4452-941a-963cf7130cee	44444444-4444-4444-4444-444444444444	100.0000	POINTS	250	1	2026-10-23 14:22:14.929843
8f255162-e6a7-432e-9bc9-61b9ff884e72	44444444-4444-4444-4444-444444444444	500.0000	GIFT_BOX	GOLD_BOX_LVL3	2	2026-10-23 14:22:14.930802
fbdb25dd-b57a-431b-8760-b5eab8b03c30	55555555-5555-5555-5555-555555555555	50.0000	BADGE	EARLY_INVESTOR_BADGE	1	2026-10-23 14:22:14.932314
34ce54cc-847f-434a-aaf9-b668f9bb556f	66666666-6666-6666-6666-666666666666	150.0000	POINTS	400	1	2026-10-23 14:22:16.92413
65404593-4946-4081-b0d1-7123c689b7fc	bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb	300.0000	GIFT_BOX	SILVER_BOX_LVL2	1	2026-10-23 14:22:16.92413
f80f168f-d778-48f6-a7c6-a83403e72e08	77777777-7777-7777-7777-777777777777	200.0000	BADGE	HUSTLER_BADGE	1	2026-10-23 14:22:16.92413
f5b32873-97a1-463f-bad4-5afb92aee97c	88888888-8888-8888-8888-888888888888	200.0000	CASHBACK	1_PERCENT_CASHBACK_PASS	1	2026-10-23 14:22:16.92413
09d100e2-bcc6-439e-a4f5-add602e7f768	99999999-9999-9999-9999-999999999999	30.0000	POINTS	250	1	2026-10-23 14:22:16.92413
0828ca56-37b5-4077-a568-32caceb1c649	aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa	70.0000	POINTS	150	1	2026-10-23 14:22:16.92413
\.


--
-- TOC entry 5845 (class 0 OID 126443)
-- Dependencies: 267
-- Data for Name: content_completions; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.content_completions (completion_id, content_id, user_id, completed_at, points_earned) FROM stdin;
\.


--
-- TOC entry 5822 (class 0 OID 125930)
-- Dependencies: 244
-- Data for Name: conversions; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.conversions (id, user_id, from_currency_code, to_currency_code, from_amount, to_amount, rate, created_at) FROM stdin;
7ef5ed67-8634-470f-b750-971bfc460081	9b6e9da5-e0db-41e6-9884-6ba1c2ecc28f	GHS	KES	0.2500	2.1200	8.4868421073	2026-11-03 05:39:10.225681+05:30
cef81981-cb84-4721-8af5-8b12a53e41e1	9b6e9da5-e0db-41e6-9884-6ba1c2ecc28f	GHS	KES	25.0000	212.1700	8.4868421073	2026-11-03 05:39:11.082692+05:30
2a34a91d-2cf7-48e6-96e4-1486c6e029a7	9b6e9da5-e0db-41e6-9884-6ba1c2ecc28f	GHS	KES	0.2500	2.1200	8.4868421073	2026-11-03 05:39:14.853828+05:30
0aef14f1-b462-493d-8752-7aae8a3ff6fc	9b6e9da5-e0db-41e6-9884-6ba1c2ecc28f	GHS	KES	2.5000	21.2200	8.4868421073	2026-11-03 05:39:16.175912+05:30
e203ecb3-55e2-41ae-bbc6-288d22873d16	9b6e9da5-e0db-41e6-9884-6ba1c2ecc28f	GHS	KES	25.0600	212.6800	8.4868421073	2026-11-03 05:39:20.000119+05:30
264713ae-728e-4919-8972-072ddb41d34c	9b6e9da5-e0db-41e6-9884-6ba1c2ecc28f	GHS	KES	2.5000	21.2200	8.4868421073	2026-11-03 05:39:22.323208+05:30
763ce8d5-4869-4af8-aa71-191bc8f8a7e4	9b6e9da5-e0db-41e6-9884-6ba1c2ecc28f	GHS	KES	25.0300	212.4300	8.4868421073	2026-11-03 05:39:24.44378+05:30
5fe43e55-f6ac-45de-aa43-d00b37dc89c7	9b6e9da5-e0db-41e6-9884-6ba1c2ecc28f	GHS	KES	0.2500	2.1200	8.4868421073	2026-11-03 05:39:26.404377+05:30
0d8df697-f71b-4405-a8d2-9d3ba944c270	9b6e9da5-e0db-41e6-9884-6ba1c2ecc28f	GHS	KES	25.0000	212.1700	8.4868421073	2026-11-03 05:39:28.381419+05:30
4f253c3d-b1dc-407e-9c99-1487d271e675	9b6e9da5-e0db-41e6-9884-6ba1c2ecc28f	GHS	KES	250.0800	2122.3900	8.4868421073	2026-11-03 05:39:30.574019+05:30
01aeda43-86df-4f9a-a822-a0f58a7ad279	a17b8137-fb14-4cda-a701-aad96cd1ed49	GHS	KES	0.0200	0.1700	8.4868421073	2026-11-04 12:25:34.291412+05:30
ace64118-babd-44d3-98bc-279b6ba37198	a17b8137-fb14-4cda-a701-aad96cd1ed49	GHS	KES	0.2500	2.1200	8.4868421073	2026-11-04 12:25:35.073498+05:30
73c0e164-8ae3-4824-9460-ff91be2ec344	a17b8137-fb14-4cda-a701-aad96cd1ed49	GHS	KES	25.0000	212.1700	8.4868421073	2026-11-04 12:25:36.299524+05:30
a91f47ea-253d-4c5f-8454-534f208d3e0c	a17b8137-fb14-4cda-a701-aad96cd1ed49	GHS	USD	20.0000	1.3200	0.0657894737	2026-11-04 12:26:48.844798+05:30
\.


--
-- TOC entry 5860 (class 0 OID 163960)
-- Dependencies: 282
-- Data for Name: countries; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.countries (code, name, dial_code, gateway, active, created_at, updated_at) FROM stdin;
ET	Ethiopia	+251	\N	t	2026-10-23 14:22:13.087881	2026-10-23 14:22:13.087881
EG	Egypt	+20	\N	t	2026-10-23 14:22:13.087881	2026-10-23 14:22:13.087881
MA	Morocco	+212	\N	t	2026-10-23 14:22:13.087881	2026-10-23 14:22:13.087881
TG	Togo	+228	\N	t	2026-10-23 14:22:13.087881	2026-10-23 14:22:13.087881
BJ	Benin	+229	\N	t	2026-10-23 14:22:13.087881	2026-10-23 14:22:13.087881
BF	Burkina Faso	+226	\N	t	2026-10-23 14:22:13.087881	2026-10-23 14:22:13.087881
ML	Mali	+223	\N	t	2026-10-23 14:22:13.087881	2026-10-23 14:22:13.087881
NE	Niger	+227	\N	t	2026-10-23 14:22:13.087881	2026-10-23 14:22:13.087881
GW	Guinea-Bissau	+245	\N	t	2026-10-23 14:22:13.087881	2026-10-23 14:22:13.087881
GA	Gabon	+241	\N	t	2026-10-23 14:22:13.087881	2026-10-23 14:22:13.087881
TD	Chad	+235	\N	t	2026-10-23 14:22:13.087881	2026-10-23 14:22:13.087881
CG	Congo (Republic)	+242	\N	t	2026-10-23 14:22:13.087881	2026-10-23 14:22:13.087881
CF	Central African Republic	+236	\N	t	2026-10-23 14:22:13.087881	2026-10-23 14:22:13.087881
GQ	Equatorial Guinea	+240	\N	t	2026-10-23 14:22:13.087881	2026-10-23 14:22:13.087881
ZM	Zambia	+260	\N	t	2026-10-23 14:22:13.087881	2026-10-23 14:22:13.087881
BW	Botswana	+267	\N	t	2026-10-23 14:22:13.087881	2026-10-23 14:22:13.087881
MZ	Mozambique	+258	\N	t	2026-10-23 14:22:13.087881	2026-10-23 14:22:13.087881
AO	Angola	+244	\N	t	2026-10-23 14:22:13.087881	2026-10-23 14:22:13.087881
SL	Sierra Leone	+232	\N	t	2026-10-23 14:22:13.087881	2026-10-23 14:22:13.087881
LR	Liberia	+231	\N	t	2026-10-23 14:22:13.087881	2026-10-23 14:22:13.087881
GM	Gambia	+220	\N	t	2026-10-23 14:22:13.087881	2026-10-23 14:22:13.087881
GN	Guinea	+224	\N	t	2026-10-23 14:22:13.087881	2026-10-23 14:22:13.087881
MW	Malawi	+265	\N	t	2026-10-23 14:22:13.087881	2026-10-23 14:22:13.087881
ZW	Zimbabwe	+263	\N	t	2026-10-23 14:22:13.087881	2026-10-23 14:22:13.087881
NA	Namibia	+264	\N	t	2026-10-23 14:22:13.087881	2026-10-23 14:22:13.087881
CD	DR Congo	+243	\N	t	2026-10-23 14:22:13.087881	2026-10-23 14:22:13.087881
SD	Sudan	+249	\N	t	2026-10-23 14:22:13.087881	2026-10-23 14:22:13.087881
SS	South Sudan	+211	\N	t	2026-10-23 14:22:13.087881	2026-10-23 14:22:13.087881
SO	Somalia	+252	\N	t	2026-10-23 14:22:13.087881	2026-10-23 14:22:13.087881
ER	Eritrea	+291	\N	t	2026-10-23 14:22:13.087881	2026-10-23 14:22:13.087881
DJ	Djibouti	+253	\N	t	2026-10-23 14:22:13.087881	2026-10-23 14:22:13.087881
BI	Burundi	+257	\N	t	2026-10-23 14:22:13.087881	2026-10-23 14:22:13.087881
LS	Lesotho	+266	\N	t	2026-10-23 14:22:13.087881	2026-10-23 14:22:13.087881
SZ	Eswatini	+268	\N	t	2026-10-23 14:22:13.087881	2026-10-23 14:22:13.087881
MG	Madagascar	+261	\N	t	2026-10-23 14:22:13.087881	2026-10-23 14:22:13.087881
MU	Mauritius	+230	\N	t	2026-10-23 14:22:13.087881	2026-10-23 14:22:13.087881
SC	Seychelles	+248	\N	t	2026-10-23 14:22:13.087881	2026-10-23 14:22:13.087881
CV	Cape Verde	+238	\N	t	2026-10-23 14:22:13.087881	2026-10-23 14:22:13.087881
TN	Tunisia	+216	\N	t	2026-10-23 14:22:13.087881	2026-10-23 14:22:13.087881
DZ	Algeria	+213	\N	t	2026-10-23 14:22:13.087881	2026-10-23 14:22:13.087881
LY	Libya	+218	\N	t	2026-10-23 14:22:13.087881	2026-10-23 14:22:13.087881
MR	Mauritania	+222	\N	t	2026-10-23 14:22:13.087881	2026-10-23 14:22:13.087881
ST	São Tomé and Príncipe	+239	\N	t	2026-10-23 14:22:13.087881	2026-10-23 14:22:13.087881
KM	Comoros	+269	\N	t	2026-10-23 14:22:13.087881	2026-10-23 14:22:13.087881
US	United States	+1	\N	t	2026-10-23 14:22:13.087881	2026-10-23 14:22:13.087881
GB	United Kingdom	+44	\N	t	2026-10-23 14:22:13.087881	2026-10-23 14:22:13.087881
KE	Kenya	+254	PAYSTACK	t	2026-10-23 14:22:13.087881	2026-11-15 19:37:15.898768
NG	Nigeria	+234	PAYSTACK	t	2026-10-23 14:22:13.087881	2026-11-15 19:37:15.898768
RW	Rwanda	+250	PAYSTACK	t	2026-10-23 14:22:13.087881	2026-11-15 19:37:15.898768
SN	Senegal	+221	PAYSTACK	t	2026-10-23 14:22:13.087881	2026-11-15 19:37:15.898768
TZ	Tanzania	+255	PAYSTACK	t	2026-10-23 14:22:13.087881	2026-11-15 19:37:15.898768
UG	Uganda	+256	PAYSTACK	t	2026-10-23 14:22:13.087881	2026-11-15 19:37:15.898768
ZA	South Africa	+27	PAYSTACK	t	2026-10-23 14:22:13.087881	2026-11-15 19:37:15.898768
CI	Ivory Coast	+225	PAYSTACK	t	2026-10-23 14:22:13.087881	2026-11-15 19:37:15.898768
CM	Cameroon	+237	PAYSTACK	t	2026-10-23 14:22:13.087881	2026-11-15 19:37:15.898768
GH	Ghana	+233	PAYSTACK	t	2026-10-23 14:22:13.087881	2026-11-15 19:37:15.898768
\.


--
-- TOC entry 5854 (class 0 OID 126711)
-- Dependencies: 276
-- Data for Name: credential_reset_requests; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.credential_reset_requests (id, user_id, purpose, code_hash, attempts, expires_at, verified_at, reset_token_hash, reset_token_expires_at, used_at, created_at) FROM stdin;
\.


--
-- TOC entry 5813 (class 0 OID 125628)
-- Dependencies: 235
-- Data for Name: crypto_accounts; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.crypto_accounts (id, wallet_id, currency_code, network, address, balance, is_default, status, created_at, updated_at, user_id) FROM stdin;
738b37b7-45a1-4206-91e7-b137f8630b74	74f764c7-3c5b-427d-849f-b82fe5cbe849	Unknown	unknown	pending-9b6e9da5-e0db-41e6-9884-6ba1c2ecc28f	0.0000000000	t	ACTIVE	2026-10-28 20:54:24.198547+05:30	2026-10-28 20:54:24.198547+05:30	9b6e9da5-e0db-41e6-9884-6ba1c2ecc28f
e0e9d866-ba2a-4518-b3bd-119e601d8256	87a43007-d200-468f-83f7-6854d4649d01	Unknown	unknown	pending-a17b8137-fb14-4cda-a701-aad96cd1ed49	0.0000000000	t	ACTIVE	2026-10-28 21:14:49.250858+05:30	2026-10-28 21:14:49.250858+05:30	a17b8137-fb14-4cda-a701-aad96cd1ed49
fb45c258-2a85-4d2b-9c22-e30fb4f17133	4a9f4e4e-575c-4fbb-adb2-23585d29c4cf	Unknown	unknown	pending-dfd680b2-84b1-4f4b-9efb-227d9a5b1f33	0.0000000000	t	ACTIVE	2026-11-04 17:54:03.486302+05:30	2026-11-04 17:54:03.486302+05:30	dfd680b2-84b1-4f4b-9efb-227d9a5b1f33
e8bc2fba-b049-4666-8870-12bcde7ae262	120af868-8bbb-42a5-93d3-4c2cdb33ed1d	Unknown	unknown	pending-45dae0dc-4321-4f5d-900e-3126023488ae	0.0000000000	t	ACTIVE	2026-11-07 14:19:58.388815+05:30	2026-11-07 14:19:58.388815+05:30	45dae0dc-4321-4f5d-900e-3126023488ae
b26f48cd-9430-45c7-9347-0bd9fb1bf1bb	f682d923-8969-471b-b5e4-2ffa6907be3e	Unknown	unknown	pending-ad1e48fb-2bfd-4e85-9144-ea5afe05d4d7	0.0000000000	t	ACTIVE	2026-11-07 21:50:11.233951+05:30	2026-11-07 21:50:11.233951+05:30	ad1e48fb-2bfd-4e85-9144-ea5afe05d4d7
47d69b25-88ee-446c-a8f3-dc167c7941eb	658c1563-667a-4868-8e9f-7fefa5afd9d5	Unknown	unknown	pending-e21861bf-fb47-4af2-9950-200b0594b56c	0.0000000000	t	ACTIVE	2026-11-07 21:58:50.298877+05:30	2026-11-07 21:58:50.298877+05:30	e21861bf-fb47-4af2-9950-200b0594b56c
\.


--
-- TOC entry 5812 (class 0 OID 125612)
-- Dependencies: 234
-- Data for Name: crypto_wallets; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.crypto_wallets (wallet_id, user_id, status, created_at, updated_at) FROM stdin;
74f764c7-3c5b-427d-849f-b82fe5cbe849	9b6e9da5-e0db-41e6-9884-6ba1c2ecc28f	ACTIVE	2026-10-28 20:54:24.187548+05:30	2026-10-28 20:54:24.187548+05:30
87a43007-d200-468f-83f7-6854d4649d01	a17b8137-fb14-4cda-a701-aad96cd1ed49	ACTIVE	2026-10-28 21:14:49.241861+05:30	2026-10-28 21:14:49.241861+05:30
4a9f4e4e-575c-4fbb-adb2-23585d29c4cf	dfd680b2-84b1-4f4b-9efb-227d9a5b1f33	ACTIVE	2026-11-04 17:54:03.442303+05:30	2026-11-04 17:54:03.442303+05:30
120af868-8bbb-42a5-93d3-4c2cdb33ed1d	45dae0dc-4321-4f5d-900e-3126023488ae	ACTIVE	2026-11-07 14:19:58.356815+05:30	2026-11-07 14:19:58.356815+05:30
f682d923-8969-471b-b5e4-2ffa6907be3e	ad1e48fb-2bfd-4e85-9144-ea5afe05d4d7	ACTIVE	2026-11-07 21:50:11.221952+05:30	2026-11-07 21:50:11.221952+05:30
658c1563-667a-4868-8e9f-7fefa5afd9d5	e21861bf-fb47-4af2-9950-200b0594b56c	ACTIVE	2026-11-07 21:58:50.291877+05:30	2026-11-07 21:58:50.291877+05:30
\.


--
-- TOC entry 5861 (class 0 OID 163973)
-- Dependencies: 283
-- Data for Name: currencies; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.currencies (code, name, country_code, active, created_at, updated_at) FROM stdin;
AOA	Angolan Kwanza	AO	t	2026-11-29 13:37:26.327096	2026-11-29 13:37:26.327096
BIF	Burundian Franc	BI	t	2026-11-29 13:37:26.327096	2026-11-29 13:37:26.327096
BWP	Botswana Pula	BW	t	2026-11-29 13:37:26.327096	2026-11-29 13:37:26.327096
CDF	Congolese Franc	CD	t	2026-11-29 13:37:26.327096	2026-11-29 13:37:26.327096
CVE	Cape Verdean Escudo	CV	t	2026-11-29 13:37:26.327096	2026-11-29 13:37:26.327096
DJF	Djiboutian Franc	DJ	t	2026-11-29 13:37:26.327096	2026-11-29 13:37:26.327096
DZD	Algerian Dinar	DZ	t	2026-11-29 13:37:26.327096	2026-11-29 13:37:26.327096
EGP	Egyptian Pound	EG	t	2026-11-29 13:37:26.327096	2026-11-29 13:37:26.327096
ERN	Eritrean Nakfa	ER	t	2026-11-29 13:37:26.327096	2026-11-29 13:37:26.327096
ETB	Ethiopian Birr	ET	t	2026-11-29 13:37:26.327096	2026-11-29 13:37:26.327096
GBP	British Pound	GB	t	2026-11-29 13:37:26.327096	2026-11-29 13:37:26.327096
GHS	Ghanaian Cedi	GH	t	2026-11-29 13:37:26.327096	2026-11-29 13:37:26.327096
GMD	Gambian Dalasi	GM	t	2026-11-29 13:37:26.327096	2026-11-29 13:37:26.327096
GNF	Guinean Franc	GN	t	2026-11-29 13:37:26.327096	2026-11-29 13:37:26.327096
KES	Kenyan Shilling	KE	t	2026-11-29 13:37:26.327096	2026-11-29 13:37:26.327096
KMF	Comorian Franc	KM	t	2026-11-29 13:37:26.327096	2026-11-29 13:37:26.327096
LRD	Liberian Dollar	LR	t	2026-11-29 13:37:26.327096	2026-11-29 13:37:26.327096
LSL	Lesotho Loti	LS	t	2026-11-29 13:37:26.327096	2026-11-29 13:37:26.327096
LYD	Libyan Dinar	LY	t	2026-11-29 13:37:26.327096	2026-11-29 13:37:26.327096
MAD	Moroccan Dirham	MA	t	2026-11-29 13:37:26.327096	2026-11-29 13:37:26.327096
MGA	Malagasy Ariary	MG	t	2026-11-29 13:37:26.327096	2026-11-29 13:37:26.327096
MRU	Mauritanian Ouguiya	MR	t	2026-11-29 13:37:26.327096	2026-11-29 13:37:26.327096
MUR	Mauritian Rupee	MU	t	2026-11-29 13:37:26.327096	2026-11-29 13:37:26.327096
MWK	Malawian Kwacha	MW	t	2026-11-29 13:37:26.327096	2026-11-29 13:37:26.327096
MZN	Mozambican Metical	MZ	t	2026-11-29 13:37:26.327096	2026-11-29 13:37:26.327096
NAD	Namibian Dollar	NA	t	2026-11-29 13:37:26.327096	2026-11-29 13:37:26.327096
NGN	Nigerian Naira	NG	t	2026-11-29 13:37:26.327096	2026-11-29 13:37:26.327096
RWF	Rwandan Franc	RW	t	2026-11-29 13:37:26.327096	2026-11-29 13:37:26.327096
SCR	Seychellois Rupee	SC	t	2026-11-29 13:37:26.327096	2026-11-29 13:37:26.327096
SDG	Sudanese Pound	SD	t	2026-11-29 13:37:26.327096	2026-11-29 13:37:26.327096
SLL	Sierra Leonean Leone	SL	t	2026-11-29 13:37:26.327096	2026-11-29 13:37:26.327096
SOS	Somali Shilling	SO	t	2026-11-29 13:37:26.327096	2026-11-29 13:37:26.327096
SSP	South Sudanese Pound	SS	t	2026-11-29 13:37:26.327096	2026-11-29 13:37:26.327096
STN	Sao Tome and Principe Dobra	ST	t	2026-11-29 13:37:26.327096	2026-11-29 13:37:26.327096
SZL	Swazi Lilangeni	SZ	t	2026-11-29 13:37:26.327096	2026-11-29 13:37:26.327096
TND	Tunisian Dinar	TN	t	2026-11-29 13:37:26.327096	2026-11-29 13:37:26.327096
TZS	Tanzanian Shilling	TZ	t	2026-11-29 13:37:26.327096	2026-11-29 13:37:26.327096
UGX	Ugandan Shilling	UG	t	2026-11-29 13:37:26.327096	2026-11-29 13:37:26.327096
USD	US Dollar	US	t	2026-11-29 13:37:26.327096	2026-11-29 13:37:26.327096
XAF	Central African CFA Franc	CF,CG,CM,GA,GQ,TD	t	2026-11-29 13:37:26.327096	2026-11-29 13:37:26.327096
XOF	West African CFA Franc	BF,BJ,CI,GW,ML,NE,SN,TG	t	2026-11-29 13:37:26.327096	2026-11-29 13:37:26.327096
ZAR	South African Rand	ZA	t	2026-11-29 13:37:26.327096	2026-11-29 13:37:26.327096
ZMW	Zambian Kwacha	ZM	t	2026-11-29 13:37:26.327096	2026-11-29 13:37:26.327096
ZWL	Zimbabwean Dollar	ZW	t	2026-11-29 13:37:26.327096	2026-11-29 13:37:26.327096
\.


--
-- TOC entry 5840 (class 0 OID 126357)
-- Dependencies: 262
-- Data for Name: declined_challenges; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.declined_challenges (id, user_id, challenge_id, declined_at) FROM stdin;
\.


--
-- TOC entry 5804 (class 0 OID 125426)
-- Dependencies: 226
-- Data for Name: documents; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.documents (id, doc_key, document_version, title, file_url, content_hash, is_active, effective_date, created_at, service_code, version, updated_at) FROM stdin;
71000000-0000-0000-0000-000000000004	AML_POLICY	2.1.0	ZentraPay AML & Sanctions Policy	https://cdn.zentrapay.com/legal/aml-v2.pdf	sha256-aml-v2	t	2026-10-23 14:22:17.737837+05:30	2026-10-23 14:22:17.737837+05:30	PLATFORM	1	2026-11-29 13:37:26.327096
71000000-0000-0000-0000-000000000005	COOKIE_POLICY	1.0.0	ZentraPay Cookie Policy	https://cdn.zentrapay.com/legal/cookie-v1.pdf	sha256-cookie-v1	t	2026-10-23 14:22:17.737837+05:30	2026-10-23 14:22:17.737837+05:30	PLATFORM	1	2026-11-29 13:37:26.327096
71000000-0000-0000-0000-000000000003	KYC_POLICY	1.0.0	ZentraPay KYC & Onboarding Policy	https://cdn.zentrapay.com/legal/kyc-v1.pdf	sha256-kyc-v1	t	2026-10-23 14:22:17.737837+05:30	2026-10-23 14:22:17.737837+05:30	PLATFORM	1	2026-11-29 13:37:26.327096
71000000-0000-0000-0000-000000000002	PRIVACY_POLICY	1.0.0	ZentraPay Privacy Policy v1	https://cdn.zentrapay.com/legal/privacy-v1.pdf	sha256-priv-v1	t	2026-10-23 14:22:17.737837+05:30	2026-10-23 14:22:17.737837+05:30	PLATFORM	1	2026-11-29 13:37:26.327096
71000000-0000-0000-0000-000000000001	TERMS_OF_SERVICE	1.0.0	ZentraPay Terms of Service v1	https://cdn.zentrapay.com/legal/tos-v1.pdf	sha256-tos-v1	t	2026-10-23 14:22:17.737837+05:30	2026-10-23 14:22:17.737837+05:30	PLATFORM	1	2026-11-29 13:37:26.327096
\.


--
-- TOC entry 5802 (class 0 OID 125403)
-- Dependencies: 224
-- Data for Name: exchange_rates; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.exchange_rates (id, base_currency_code, quote_currency_code, rate, source, effective_at) FROM stdin;
6b836bcd-39a3-4ddf-866a-96f17a06da13	USD	GHS	15.2000000000	SEED	2026-10-23 14:22:12.155692+05:30
8e83f94e-4426-49ec-9947-c282f4d0342b	GHS	USD	0.0657894737	SEED	2026-10-23 14:22:12.155692+05:30
5c917595-1ed7-45df-964a-3182e88152ea	USD	NGN	1550.0000000000	SEED	2026-10-23 14:22:12.155692+05:30
a5f668e3-4120-47cf-9167-0530f00f4cf0	NGN	USD	0.0006451613	SEED	2026-10-23 14:22:12.155692+05:30
258f8c8d-7160-49c9-9d94-327039016d93	USD	KES	129.0000000000	SEED	2026-10-23 14:22:12.155692+05:30
8b5623a4-fe7d-4cd7-bdc6-ef9fada09ed9	KES	USD	0.0077519380	SEED	2026-10-23 14:22:12.155692+05:30
d075a1ac-7912-4d2d-8f13-98722416b5b5	USD	ZAR	18.2000000000	SEED	2026-10-23 14:22:12.155692+05:30
4e3043db-dd38-4ca0-bda9-6ee85b9497b6	ZAR	USD	0.0549450549	SEED	2026-10-23 14:22:12.155692+05:30
7c7cedbe-f308-4e6f-8c9c-54bb4cb0b377	USD	EUR	0.9200000000	SEED	2026-10-23 14:22:12.155692+05:30
3bbe783c-066b-47d3-a80a-3ed0497aeab0	EUR	USD	1.0869565217	SEED	2026-10-23 14:22:12.155692+05:30
b8c2cfe1-f15c-487c-a83a-ac13bb5555ca	USD	GBP	0.7900000000	SEED	2026-10-23 14:22:12.155692+05:30
f4e6cc78-cccf-4938-b48b-3d161e1cbd29	GBP	USD	1.2658227848	SEED	2026-10-23 14:22:12.155692+05:30
\.


--
-- TOC entry 5844 (class 0 OID 126425)
-- Dependencies: 266
-- Data for Name: financial_literacy_content; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.financial_literacy_content (content_id, title, category, content_url, duration_minutes, points_reward, is_active, created_at, updated_at) FROM stdin;
83899afd-02ad-4b4a-963a-67490a4249a0	Budgeting Basics: The 50/30/20 Rule	BUDGETING	\N	5	20	t	2026-10-23 14:22:11.637363+05:30	2026-10-23 14:22:11.637363+05:30
786c4c13-8139-48e9-9532-38dff9848585	Why an Emergency Fund Matters	SAVINGS	\N	4	15	t	2026-10-23 14:22:11.637363+05:30	2026-10-23 14:22:11.637363+05:30
54406d3c-702d-4502-82eb-9e79ea740110	Understanding Mobile Money Fees	PAYMENTS	\N	3	10	t	2026-10-23 14:22:11.637363+05:30	2026-10-23 14:22:11.637363+05:30
be1bd202-3191-4fb9-a912-37288038020d	Intro to Investing in Africa	INVESTING	\N	6	25	t	2026-10-23 14:22:11.637363+05:30	2026-10-23 14:22:11.637363+05:30
11782692-af40-42f1-84c2-c422d1387e01	Avoiding Fraud & Scams	SECURITY	\N	4	15	t	2026-10-23 14:22:11.637363+05:30	2026-10-23 14:22:11.637363+05:30
\.


--
-- TOC entry 5799 (class 0 OID 125321)
-- Dependencies: 221
-- Data for Name: flyway_schema_history; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.flyway_schema_history (installed_rank, version, description, type, script, checksum, installed_by, installed_on, execution_time, success) FROM stdin;
1	1	schema reference and identity	SQL	V1__schema_reference_and_identity.sql	-223981446	postgres	2026-10-26 21:03:34.130792	137	t
2	2	schema wallets cards transactions bills	SQL	V2__schema_wallets_cards_transactions_bills.sql	-890353101	postgres	2026-10-26 21:03:34.347333	151	t
3	3	schema remittance fx banking gateway	SQL	V3__schema_remittance_fx_banking_gateway.sql	1897311748	postgres	2026-10-26 21:03:34.540048	160	t
4	4	schema zgrow rewards investments	SQL	V4__schema_zgrow_rewards_investments.sql	-1733591357	postgres	2026-10-26 21:03:34.737405	133	t
5	5	schema security notifications ledger	SQL	V5__schema_security_notifications_ledger.sql	-719591716	postgres	2026-10-26 21:03:34.90032	58	t
6	6	seed reference data	SQL	V6__seed_reference_data.sql	-148980979	postgres	2026-10-26 21:03:34.971878	78	t
7	7	seed providers channels	SQL	V7__seed_providers_channels.sql	228326941	postgres	2026-10-26 21:03:35.087351	35	t
8	8	seed challenges rewards tutorials	SQL	V8__seed_challenges_rewards_tutorials.sql	-383248326	postgres	2026-10-26 21:03:35.145179	19	t
9	9	seed users wallets accounts	SQL	V9__seed_users_wallets_accounts.sql	-2068852152	postgres	2026-10-26 21:03:35.177294	68	t
10	10	seed remaining test data	SQL	V10__seed_remaining_test_data.sql	-374200226	postgres	2026-10-26 21:03:35.272884	69	t
11	11	settings preferences and loan application	SQL	V11__settings_preferences_and_loan_application.sql	-868935400	postgres	2026-10-26 21:03:35.372589	7	t
12	12	voice history and credential resets	SQL	V12__voice_history_and_credential_resets.sql	467042946	postgres	2026-10-26 21:03:35.386843	11	t
13	13	user bank open banking links	SQL	V13__user_bank_open_banking_links.sql	1717088566	postgres	2026-11-01 02:42:36.837478	452	t
14	14	savings goals and loan repayments	SQL	V14__savings_goals_and_loan_repayments.sql	320134669	postgres	2026-11-01 04:43:51.78875	87	t
15	15	saved payment cards	SQL	V15__saved_payment_cards.sql	-1835835635	postgres	2026-11-01 10:34:30.31655	68	t
16	16	country default currency	SQL	V16__country_default_currency.sql	-235919983	postgres	2026-11-01 13:06:25.890894	396	t
17	17	savings goal freeze and auto save	SQL	V17__savings_goal_freeze_and_auto_save.sql	1280443259	postgres	2026-11-04 05:26:35.639259	99	t
18	18	user services	SQL	V18__user_services.sql	195238048	postgres	2026-11-04 13:52:09.297717	79	t
19	19	kyc review workflow	SQL	V19__kyc_review_workflow.sql	749372606	postgres	2026-11-07 21:48:26.784695	142	t
20	20	aml status accepts both spellings	SQL	V20__aml_status_accepts_both_spellings.sql	349731607	postgres	2026-11-07 22:04:03.486345	66	t
21	21	align schema with current model	SQL	V21__align_schema_with_current_model.sql	313423061	postgres	2026-11-29 13:37:26.015486	1711	t
\.


--
-- TOC entry 5855 (class 0 OID 127865)
-- Dependencies: 277
-- Data for Name: funding_sources; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.funding_sources (source_id, name, payment_method, active, created_at, updated_at) FROM stdin;
25016ef6-66d8-4d03-ab3a-2928b224d6bf	Card	CARD_TRANSFER	t	2026-11-01 02:42:36.944014+05:30	2026-11-01 02:42:36.944014+05:30
721d65d8-f66f-4889-ba6c-bec05aa415e6	Bank	BANK_TRANSFER	t	2026-11-01 02:42:36.944014+05:30	2026-11-01 02:42:36.944014+05:30
69f970c8-c2ae-49df-9558-1aaf28423d7c	Mobile Money	MOBILE_MONEY_TRANSFER	t	2026-11-01 02:42:36.944014+05:30	2026-11-01 02:42:36.944014+05:30
\.


--
-- TOC entry 5868 (class 0 OID 164260)
-- Dependencies: 290
-- Data for Name: fx_quotes; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.fx_quotes (id, user_id, source_currency_code, destination_currency_code, destination_country_code, rate, rate_id, rate_effective_at, source_amount, destination_amount, fee, total_debit, expires_at, used_at, created_at) FROM stdin;
\.


--
-- TOC entry 5801 (class 0 OID 125353)
-- Dependencies: 223
-- Data for Name: gateway_countries; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.gateway_countries (country_code, country_name, iso3_code, dial_code, region, default_currency, gateways, is_default, active, created_at, updated_at) FROM stdin;
ET	Ethiopia	ETH	+251	East Africa	ETB		f	t	2026-10-23 14:22:13.087881+05:30	2026-10-23 14:22:13.087881+05:30
EG	Egypt	EGY	+20	North Africa	EGP		f	t	2026-10-23 14:22:13.087881+05:30	2026-10-23 14:22:13.087881+05:30
MA	Morocco	MAR	+212	North Africa	MAD		f	t	2026-10-23 14:22:13.087881+05:30	2026-10-23 14:22:13.087881+05:30
TG	Togo	TGO	+228	West Africa	XOF		f	t	2026-10-23 14:22:13.087881+05:30	2026-10-23 14:22:13.087881+05:30
BJ	Benin	BEN	+229	West Africa	XOF		f	t	2026-10-23 14:22:13.087881+05:30	2026-10-23 14:22:13.087881+05:30
BF	Burkina Faso	BFA	+226	West Africa	XOF		f	t	2026-10-23 14:22:13.087881+05:30	2026-10-23 14:22:13.087881+05:30
ML	Mali	MLI	+223	West Africa	XOF		f	t	2026-10-23 14:22:13.087881+05:30	2026-10-23 14:22:13.087881+05:30
NE	Niger	NER	+227	West Africa	XOF		f	t	2026-10-23 14:22:13.087881+05:30	2026-10-23 14:22:13.087881+05:30
GW	Guinea-Bissau	GNB	+245	West Africa	XOF		f	t	2026-10-23 14:22:13.087881+05:30	2026-10-23 14:22:13.087881+05:30
GA	Gabon	GAB	+241	Central Africa	XAF		f	t	2026-10-23 14:22:13.087881+05:30	2026-10-23 14:22:13.087881+05:30
TD	Chad	TCD	+235	Central Africa	XAF		f	t	2026-10-23 14:22:13.087881+05:30	2026-10-23 14:22:13.087881+05:30
CG	Congo (Republic)	COG	+242	Central Africa	XAF		f	t	2026-10-23 14:22:13.087881+05:30	2026-10-23 14:22:13.087881+05:30
CF	Central African Republic	CAF	+236	Central Africa	XAF		f	t	2026-10-23 14:22:13.087881+05:30	2026-10-23 14:22:13.087881+05:30
GQ	Equatorial Guinea	GNQ	+240	Central Africa	XAF		f	t	2026-10-23 14:22:13.087881+05:30	2026-10-23 14:22:13.087881+05:30
ZM	Zambia	ZMB	+260	Southern Africa	ZMW		f	t	2026-10-23 14:22:13.087881+05:30	2026-10-23 14:22:13.087881+05:30
BW	Botswana	BWA	+267	Southern Africa	BWP		f	t	2026-10-23 14:22:13.087881+05:30	2026-10-23 14:22:13.087881+05:30
MZ	Mozambique	MOZ	+258	Southern Africa	MZN		f	t	2026-10-23 14:22:13.087881+05:30	2026-10-23 14:22:13.087881+05:30
AO	Angola	AGO	+244	Central Africa	AOA		f	t	2026-10-23 14:22:13.087881+05:30	2026-10-23 14:22:13.087881+05:30
SL	Sierra Leone	SLE	+232	West Africa	SLL		f	t	2026-10-23 14:22:13.087881+05:30	2026-10-23 14:22:13.087881+05:30
LR	Liberia	LBR	+231	West Africa	LRD		f	t	2026-10-23 14:22:13.087881+05:30	2026-10-23 14:22:13.087881+05:30
GM	Gambia	GMB	+220	West Africa	GMD		f	t	2026-10-23 14:22:13.087881+05:30	2026-10-23 14:22:13.087881+05:30
GN	Guinea	GIN	+224	West Africa	GNF		f	t	2026-10-23 14:22:13.087881+05:30	2026-10-23 14:22:13.087881+05:30
MW	Malawi	MWI	+265	Southern Africa	MWK		f	t	2026-10-23 14:22:13.087881+05:30	2026-10-23 14:22:13.087881+05:30
ZW	Zimbabwe	ZWE	+263	Southern Africa	ZWL		f	t	2026-10-23 14:22:13.087881+05:30	2026-10-23 14:22:13.087881+05:30
NA	Namibia	NAM	+264	Southern Africa	NAD		f	t	2026-10-23 14:22:13.087881+05:30	2026-10-23 14:22:13.087881+05:30
CD	DR Congo	COD	+243	Central Africa	CDF		f	t	2026-10-23 14:22:13.087881+05:30	2026-10-23 14:22:13.087881+05:30
SD	Sudan	SDN	+249	North Africa	SDG		f	t	2026-10-23 14:22:13.087881+05:30	2026-10-23 14:22:13.087881+05:30
SS	South Sudan	SSD	+211	East Africa	SSP		f	t	2026-10-23 14:22:13.087881+05:30	2026-10-23 14:22:13.087881+05:30
SO	Somalia	SOM	+252	East Africa	SOS		f	t	2026-10-23 14:22:13.087881+05:30	2026-10-23 14:22:13.087881+05:30
ER	Eritrea	ERI	+291	East Africa	ERN		f	t	2026-10-23 14:22:13.087881+05:30	2026-10-23 14:22:13.087881+05:30
DJ	Djibouti	DJI	+253	East Africa	DJF		f	t	2026-10-23 14:22:13.087881+05:30	2026-10-23 14:22:13.087881+05:30
BI	Burundi	BDI	+257	East Africa	BIF		f	t	2026-10-23 14:22:13.087881+05:30	2026-10-23 14:22:13.087881+05:30
LS	Lesotho	LSO	+266	Southern Africa	LSL		f	t	2026-10-23 14:22:13.087881+05:30	2026-10-23 14:22:13.087881+05:30
SZ	Eswatini	SWZ	+268	Southern Africa	SZL		f	t	2026-10-23 14:22:13.087881+05:30	2026-10-23 14:22:13.087881+05:30
MG	Madagascar	MDG	+261	East Africa	MGA		f	t	2026-10-23 14:22:13.087881+05:30	2026-10-23 14:22:13.087881+05:30
MU	Mauritius	MUS	+230	East Africa	MUR		f	t	2026-10-23 14:22:13.087881+05:30	2026-10-23 14:22:13.087881+05:30
SC	Seychelles	SYC	+248	East Africa	SCR		f	t	2026-10-23 14:22:13.087881+05:30	2026-10-23 14:22:13.087881+05:30
CV	Cape Verde	CPV	+238	West Africa	CVE		f	t	2026-10-23 14:22:13.087881+05:30	2026-10-23 14:22:13.087881+05:30
TN	Tunisia	TUN	+216	North Africa	TND		f	t	2026-10-23 14:22:13.087881+05:30	2026-10-23 14:22:13.087881+05:30
DZ	Algeria	DZA	+213	North Africa	DZD		f	t	2026-10-23 14:22:13.087881+05:30	2026-10-23 14:22:13.087881+05:30
LY	Libya	LBY	+218	North Africa	LYD		f	t	2026-10-23 14:22:13.087881+05:30	2026-10-23 14:22:13.087881+05:30
MR	Mauritania	MRT	+222	West Africa	MRU		f	t	2026-10-23 14:22:13.087881+05:30	2026-10-23 14:22:13.087881+05:30
ST	São Tomé and Príncipe	STP	+239	Central Africa	STN		f	t	2026-10-23 14:22:13.087881+05:30	2026-10-23 14:22:13.087881+05:30
KM	Comoros	COM	+269	East Africa	KMF		f	t	2026-10-23 14:22:13.087881+05:30	2026-10-23 14:22:13.087881+05:30
US	United States	USA	+1	International	USD		f	t	2026-10-23 14:22:13.087881+05:30	2026-10-23 14:22:13.087881+05:30
GB	United Kingdom	GBR	+44	International	GBP		f	t	2026-10-23 14:22:13.087881+05:30	2026-10-23 14:22:13.087881+05:30
KE	Kenya	KEN	+254	East Africa	KES	paystack,flutterwave	f	t	2026-10-23 14:22:13.087881+05:30	2026-11-15 19:37:15.898768+05:30
NG	Nigeria	NGA	+234	West Africa	NGN	paystack,flutterwave	f	t	2026-10-23 14:22:13.087881+05:30	2026-11-15 19:37:15.898768+05:30
RW	Rwanda	RWA	+250	East Africa	RWF	paystack,flutterwave	f	t	2026-10-23 14:22:13.087881+05:30	2026-11-15 19:37:15.898768+05:30
SN	Senegal	SEN	+221	West Africa	XOF	paystack,flutterwave	f	t	2026-10-23 14:22:13.087881+05:30	2026-11-15 19:37:15.898768+05:30
TZ	Tanzania	TZA	+255	East Africa	TZS	paystack,flutterwave	f	t	2026-10-23 14:22:13.087881+05:30	2026-11-15 19:37:15.898768+05:30
UG	Uganda	UGA	+256	East Africa	UGX	paystack,flutterwave	f	t	2026-10-23 14:22:13.087881+05:30	2026-11-15 19:37:15.898768+05:30
ZA	South Africa	ZAF	+27	Southern Africa	ZAR	paystack,flutterwave	f	t	2026-10-23 14:22:13.087881+05:30	2026-11-15 19:37:15.898768+05:30
CI	Ivory Coast	CIV	+225	West Africa	XOF	paystack,flutterwave	f	t	2026-10-23 14:22:13.087881+05:30	2026-11-15 19:37:15.898768+05:30
CM	Cameroon	CMR	+237	Central Africa	XAF	paystack,flutterwave	f	t	2026-10-23 14:22:13.087881+05:30	2026-11-15 19:37:15.898768+05:30
GH	Ghana	GHA	+233	West Africa	GHS	paystack,flutterwave	t	t	2026-10-23 14:22:13.087881+05:30	2026-11-15 19:37:15.898768+05:30
\.


--
-- TOC entry 5828 (class 0 OID 126037)
-- Dependencies: 250
-- Data for Name: gateway_customers; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.gateway_customers (legacy_id, user_id, gateway_id, email, gateway_customer_code, created_at, updated_at, id, active, gateway, name, phone_number, metadata) FROM stdin;
1	a17b8137-fb14-4cda-a701-aad96cd1ed49	70000000-0000-0000-0000-000000000002	test@gmail.com	local:test@gmail.com	2026-11-04 04:51:15.336651+05:30	2026-11-04 04:51:15.336651+05:30	b898f2a0-5426-4f47-aa22-9e2df31c4835	t	FLUTTERWAVE	Testing test	+233123456780	\N
2	a17b8137-fb14-4cda-a701-aad96cd1ed49	70000000-0000-0000-0000-000000000001	test@gmail.com	CUS_mkz8l4qu7ba29n9	2026-11-04 04:51:16.398169+05:30	2026-11-04 04:51:16.398169+05:30	1ee74097-7c92-417f-a45d-bc0f17c676e3	t	PAYSTACK	Testing test	+233123456780	\N
\.


--
-- TOC entry 5800 (class 0 OID 125338)
-- Dependencies: 222
-- Data for Name: gateway_providers; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.gateway_providers (provider_id, provider_name, description, is_active, created_at) FROM stdin;
70000000-0000-0000-0000-000000000001	PAYSTACK	Paystack payment gateway for Ghana and Nigeria.	t	2026-10-23 14:22:17.729319+05:30
70000000-0000-0000-0000-000000000002	FLUTTERWAVE	Flutterwave payment gateway for pan-African payouts.	t	2026-10-23 14:22:17.729319+05:30
70000000-0000-0000-0000-000000000003	ONAFRIQ	Onafriq mobile-money / bank gateway across Africa.	t	2026-10-23 14:22:17.729319+05:30
70000000-0000-0000-0000-000000000004	M-PESA	Safaricom M-Pesa mobile money.	t	2026-10-23 14:22:17.729319+05:30
70000000-0000-0000-0000-000000000005	MTN_MOMO	MTN Mobile Money gateway.	t	2026-10-23 14:22:17.729319+05:30
\.


--
-- TOC entry 5829 (class 0 OID 126053)
-- Dependencies: 251
-- Data for Name: gateway_recipients; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.gateway_recipients (legacy_id, user_id, gateway_id, checkout_type, institution_code, account_identifier, account_name, created_at, updated_at, gateway_recipient_code, customer_id, id, currency, payout_type, rail_type, gateway, institution_name) FROM stdin;
1	a17b8137-fb14-4cda-a701-aad96cd1ed49	70000000-0000-0000-0000-000000000001	BANK	280100	0690000032	Pastor Bright	2026-11-04 04:51:16.827169+05:30	2026-11-04 04:51:16.827169+05:30	RCP_dhzm356s21qfw37	2	08b308d5-b28c-4be6-8719-1229e22b46c8	GHS	BANK	bank	PAYSTACK	\N
\.


--
-- TOC entry 5859 (class 0 OID 163943)
-- Dependencies: 281
-- Data for Name: gateways; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.gateways (id, code, name, description, active, created_at) FROM stdin;
70000000-0000-0000-0000-000000000001	PAYSTACK	PAYSTACK	Paystack payment gateway for Ghana and Nigeria.	t	2026-10-23 14:22:17.729319
70000000-0000-0000-0000-000000000002	FLUTTERWAVE	FLUTTERWAVE	Flutterwave payment gateway for pan-African payouts.	t	2026-10-23 14:22:17.729319
70000000-0000-0000-0000-000000000003	ONAFRIQ	ONAFRIQ	Onafriq mobile-money / bank gateway across Africa.	t	2026-10-23 14:22:17.729319
70000000-0000-0000-0000-000000000004	M-PESA	M-PESA	Safaricom M-Pesa mobile money.	t	2026-10-23 14:22:17.729319
70000000-0000-0000-0000-000000000005	MTN_MOMO	MTN_MOMO	MTN Mobile Money gateway.	t	2026-10-23 14:22:17.729319
\.


--
-- TOC entry 5856 (class 0 OID 127905)
-- Dependencies: 278
-- Data for Name: goals; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.goals (id, created_at, currency_code, description, name, saved_amount, status, target_amount, target_date, updated_at, user_id, auto_amount, auto_enabled, auto_frequency, auto_next_run, frozen_until, version) FROM stdin;
93dc40ea-064e-4b9a-8e0c-c2e7c3c0d70f	2026-11-04 12:36:30.687427	GHS	\N	Rent fund	0.0000	ACTIVE	20.0000	2027-11-10	2026-11-04 14:37:14.047796	a17b8137-fb14-4cda-a701-aad96cd1ed49	\N	f	\N	\N	\N	0
4f4efe2e-3e8e-4c69-8f44-90ed63206989	2026-11-04 14:37:55.437055	GHS	\N	testing	15.3200	ACTIVE	200.0000	2026-12-31	2026-11-04 14:37:55.474055	a17b8137-fb14-4cda-a701-aad96cd1ed49	\N	f	\N	\N	\N	0
\.


--
-- TOC entry 5848 (class 0 OID 126495)
-- Dependencies: 270
-- Data for Name: investment_price_snapshots; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.investment_price_snapshots (id, investment_id, price, recorded_at, action) FROM stdin;
\.


--
-- TOC entry 5847 (class 0 OID 126472)
-- Dependencies: 269
-- Data for Name: investments; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.investments (id, user_id, name, type, symbol, quantity, buy_price, currency_code, status, created_at, updated_at, sell_price, sell_currency_code) FROM stdin;
\.


--
-- TOC entry 5853 (class 0 OID 126646)
-- Dependencies: 275
-- Data for Name: ledger_entries; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.ledger_entries (id, transaction_id, entry_id, account_reference, type, amount, running_balance, currency_code, narration, created_at) FROM stdin;
83954c05-d4a5-4035-9cb8-8e165b8c4ada	7ddca73a-804d-4eaf-9763-65572523be2e	ENT_lF_hOfFHwnUJieb5ivExv_DEBIT	+233123456780_GHS@zentrapay	DEBIT	20.0000	480.0000	GHS	Sent to Desire Musarafu	2026-10-28 22:36:22.732509+05:30
81eaed1d-2081-42c6-bb62-079b1f5edd83	7ddca73a-804d-4eaf-9763-65572523be2e	ENT_lF_hOfFHwnUJieb5ivExv_CREDIT	+233123456789_GHS@zentrapay	CREDIT	20.0000	420.0000	GHS	Received from Testing test	2026-10-28 22:36:22.746506+05:30
affbfc55-3339-4ad4-958e-0170cad25fd6	3764c3a6-3a0f-46f0-80bc-08803d2b9f7a	ENT_qsh9x9XYDvUPzcF3jZayc_DEBIT	+233123456789_GHS@zentrapay	DEBIT	2.5300	417.4700	GHS	Sent to Testing test	2026-10-31 12:38:47.734823+05:30
e5ecd7b1-dfa6-44b9-9891-4deb541241de	3764c3a6-3a0f-46f0-80bc-08803d2b9f7a	ENT_qsh9x9XYDvUPzcF3jZayc_CREDIT	+233123456780_GHS@zentrapay	CREDIT	2.5300	482.5300	GHS	Received from Desire Musarafu	2026-10-31 12:38:47.743846+05:30
59b0f76c-2013-46ef-83d6-d2c8b2860ced	eac4232c-7790-4ba3-b05c-95581c4da25b	ENT_-PYVcfNlBf1jUE0nXxZsv_DEBIT	+233123456789_GHS@zentrapay	DEBIT	2.2200	415.2500	GHS	Sent to Testing test	2026-11-03 03:49:09.858552+05:30
c1846a36-7c53-4661-a769-82f3b70200a7	eac4232c-7790-4ba3-b05c-95581c4da25b	ENT_-PYVcfNlBf1jUE0nXxZsv_CREDIT	+233123456780_GHS@zentrapay	CREDIT	2.2200	484.7500	GHS	Received from Desire Musarafu	2026-11-03 03:49:09.865557+05:30
293fca2b-25a9-4907-ac55-060531d85612	8116be3a-1888-4724-bf9f-e6760be424f6	ENT_hh_4wt_c_P36d5uPCRFhT_DEBIT	+233123456789_GHS@zentrapay	DEBIT	3.0000	412.2500	GHS	Sent to Testing test	2026-11-03 03:53:03.166416+05:30
cdb6f652-9f2f-4439-b865-f573f4d4e0e3	8116be3a-1888-4724-bf9f-e6760be424f6	ENT_hh_4wt_c_P36d5uPCRFhT_CREDIT	+233123456780_GHS@zentrapay	CREDIT	3.0000	487.7500	GHS	Received from Desire Musarafu	2026-11-03 03:53:03.169413+05:30
4a590d24-975a-466f-9705-b1d915c6ff49	9c3451db-dafc-41e4-af1b-f94ebc5cae32	ENT_liZrEWAeGhi2oC58hl7ek_DEBIT	+233123456780_GHS@zentrapay	DEBIT	2.3000	485.4500	GHS	Transfer to Pastor Bright	2026-11-04 04:51:17.039168+05:30
746be69b-f560-41e0-a562-47d2fa0defd9	9c3451db-dafc-41e4-af1b-f94ebc5cae32	ENT_liZrEWAeGhi2oC58hl7ek_REFUND	+233123456780_GHS@zentrapay	CREDIT	2.3000	487.7500	GHS	Refund: ZP_20261103232113_PEHYB	2026-11-04 04:51:18.14217+05:30
f49397ff-85e7-44ea-8dfc-8ab57c1a0664	c4cf7a1d-668b-4f14-8186-86a6d599543c	ENT_-Lgd7Wod1BUJQnA7MTa86_DEBIT	+233123456780_GHS@zentrapay	DEBIT	10.0000	477.7500	GHS	Saved to goal: Rent fund	2026-11-04 12:36:30.98061+05:30
f6f01e02-b171-4d09-b4dc-7c9fe6ab6b43	13712fbd-638e-4e74-beba-91b864be6761	ENT_yVgRKUz_hzHveav5U1A-f_DEBIT	+233123456780_GHS@zentrapay	DEBIT	2.3000	475.4500	GHS	Sent to Desire Musarafu	2026-11-04 12:46:37.63132+05:30
dab01bbd-a989-4928-8560-cd7a89b3e0d9	13712fbd-638e-4e74-beba-91b864be6761	ENT_yVgRKUz_hzHveav5U1A-f_CREDIT	+233123456789_GHS@zentrapay	CREDIT	2.3000	414.5500	GHS	Received from Testing test	2026-11-04 12:46:37.632315+05:30
5015c68b-c574-44f1-9394-d39d2cfa12ff	ed42da8b-e728-4735-abb0-d28467be0887	ENT_Vj2VPrSZzSgmE4hJZ5wpd_DEBIT	+233123456780_GHS@zentrapay	DEBIT	2.2000	473.2500	GHS	Sent to Desire Musarafu	2026-11-04 12:47:29.278766+05:30
d3334327-2369-4f7e-a183-484540f86a5c	ed42da8b-e728-4735-abb0-d28467be0887	ENT_Vj2VPrSZzSgmE4hJZ5wpd_CREDIT	+233123456789_GHS@zentrapay	CREDIT	2.2000	416.7500	GHS	Received from Testing test	2026-11-04 12:47:29.279765+05:30
b04016e0-bb88-4556-8692-f1f2473808f4	6daca7d1-7080-4624-92dd-61a9e748c536	ENT_IdTkMwPhSbDxNw-BJTMbk_DEBIT	+233123456780_GHS@zentrapay	DEBIT	12.0000	461.2500	GHS	Saved to goal: Rent fund	2026-11-04 14:36:55.229306+05:30
a5263dfa-8456-466c-b572-b764863fbe53	0a4835aa-73b0-4eba-b36f-6dc2a856fa8b	ENT_UmNL6UuKNhGj56Z0fK1op_CREDIT	+233123456780_GHS@zentrapay	CREDIT	22.0000	483.2500	GHS	Withdrawn from goal: Rent fund	2026-11-04 14:37:14.041789+05:30
76be04a8-e671-4f14-bc71-52f47560fc1e	b1cb3ba9-e55f-44e0-862d-d954958d91ad	ENT_tHBLD28edEpyDRkXyZLMq_DEBIT	+233123456780_GHS@zentrapay	DEBIT	15.3200	467.9300	GHS	Saved to goal: testing	2026-11-04 14:37:55.467058+05:30
410edb43-13b2-49a6-a73a-5aba98948fa9	f429d8b0-eea2-442c-bd5d-2fa03035d3db	ENT_LorrSqDSrl03PeWLvb5ch_DEBIT	+233547133073_GHS@zentrapay	DEBIT	10.0000	1990.0000	GHS	Sent to Desire Musarafu	2026-11-07 14:30:54.142527+05:30
96e543c2-fb9f-441a-967c-e101717fe38c	f429d8b0-eea2-442c-bd5d-2fa03035d3db	ENT_LorrSqDSrl03PeWLvb5ch_CREDIT	+233123456789_GHS@zentrapay	CREDIT	10.0000	426.7500	GHS	Received from Evans Ackaah	2026-11-07 14:30:54.150525+05:30
5b24e495-8277-4bcf-bea0-5f6d50e97353	23908c82-1b60-49f3-ad5d-8db972575677	ENT_-zb3c5rnxT8XQOzE3T-S9_DEBIT	+233123456789_GHS@zentrapay	DEBIT	10.0000	416.7500	GHS	Sent to Testing test	2026-11-15 19:50:35.135144+05:30
96aab644-7933-458e-922a-99004cb5e609	23908c82-1b60-49f3-ad5d-8db972575677	ENT_-zb3c5rnxT8XQOzE3T-S9_CREDIT	+233123456780_GHS@zentrapay	CREDIT	10.0000	477.9300	GHS	Received from Desire Musarafu	2026-11-15 19:50:35.148147+05:30
\.


--
-- TOC entry 5832 (class 0 OID 126119)
-- Dependencies: 254
-- Data for Name: loan_repayments; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.loan_repayments (repayment_id, loan_id, transaction_id, amount, paid_at) FROM stdin;
\.


--
-- TOC entry 5831 (class 0 OID 126094)
-- Dependencies: 253
-- Data for Name: loans; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.loans (id, user_id, currency_code, principal_amount, interest_rate, term_months, outstanding_balance, status, disbursement_transaction_id, applied_at, approved_at, due_date, created_at, updated_at, purpose, employment_status, employer_name, job_title, monthly_income, monthly_obligations, next_of_kin_name, next_of_kin_relationship, next_of_kin_phone, credit_check_consent, terms_accepted, risk_grade, decision_note, closed_at, repaid_amount, version) FROM stdin;
\.


--
-- TOC entry 5809 (class 0 OID 125526)
-- Dependencies: 231
-- Data for Name: login_history; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.login_history (id, user_id, ip_address, device_info, location, success, created_at) FROM stdin;
89868f41-f6ef-44a0-a281-2751bf792009	9b6e9da5-e0db-41e6-9884-6ba1c2ecc28f	192.168.6.57	Dart/3.13 (dart:io)	\N	t	2026-10-29 21:39:36.982877+05:30
62f468a6-28ad-4ff9-879c-9e77a2630bdb	9b6e9da5-e0db-41e6-9884-6ba1c2ecc28f	192.168.137.62	Dart/3.13 (dart:io)	\N	t	2026-10-31 11:39:45.637385+05:30
a1dbbcaa-132b-4a41-9d03-607b0af9e69f	9b6e9da5-e0db-41e6-9884-6ba1c2ecc28f	192.168.6.57	Dart/3.13 (dart:io)	\N	t	2026-11-01 12:17:58.441074+05:30
e4e17ce7-09c4-442f-84bf-910c8abbdf63	9b6e9da5-e0db-41e6-9884-6ba1c2ecc28f	10.43.197.237	Dart/3.13 (dart:io)	\N	f	2026-11-02 14:42:32.083307+05:30
c91192e6-a510-44cd-b371-85e115035e64	9b6e9da5-e0db-41e6-9884-6ba1c2ecc28f	10.43.197.237	Dart/3.13 (dart:io)	\N	t	2026-11-02 14:42:56.599098+05:30
6c8fb1be-3c92-4ea2-9454-eb58ad83df9c	a17b8137-fb14-4cda-a701-aad96cd1ed49	192.168.6.57	Dart/3.13 (dart:io)	\N	t	2026-11-03 15:56:10.81233+05:30
547cd9eb-5f8a-4db1-bfe7-3cf03e7cbf8a	9b6e9da5-e0db-41e6-9884-6ba1c2ecc28f	192.168.6.57	Dart/3.13 (dart:io)	\N	t	2026-11-07 13:57:04.946262+05:30
e270b5ad-1696-4c6b-a33f-c886b7bf864d	e21861bf-fb47-4af2-9950-200b0594b56c	0:0:0:0:0:0:0:1	curl/8.19.0	\N	t	2026-11-07 21:58:56.75434+05:30
77642026-678d-4b38-8acf-79df0984fd60	ad1e48fb-2bfd-4e85-9144-ea5afe05d4d7	0:0:0:0:0:0:0:1	curl/8.19.0	\N	t	2026-11-07 21:59:11.580869+05:30
fce5980e-1153-4980-9912-8c3b3015d65d	e21861bf-fb47-4af2-9950-200b0594b56c	0:0:0:0:0:0:0:1	curl/8.19.0	\N	t	2026-11-07 21:59:23.124441+05:30
f83a3a4d-9f6f-4318-99c9-4a62bd25607b	ad1e48fb-2bfd-4e85-9144-ea5afe05d4d7	0:0:0:0:0:0:0:1	curl/8.19.0	\N	t	2026-11-07 22:01:43.592568+05:30
f9a2ba4d-3ae7-470b-a263-7f3beb7e739d	e21861bf-fb47-4af2-9950-200b0594b56c	0:0:0:0:0:0:0:1	curl/8.19.0	\N	t	2026-11-07 22:01:50.057105+05:30
0938b274-c26d-4ee0-86fe-086673edf298	ad1e48fb-2bfd-4e85-9144-ea5afe05d4d7	0:0:0:0:0:0:0:1	curl/8.19.0	\N	t	2026-11-07 22:04:37.240897+05:30
457ce779-add8-4209-b97b-d67430d85214	e21861bf-fb47-4af2-9950-200b0594b56c	0:0:0:0:0:0:0:1	curl/8.19.0	\N	t	2026-11-07 22:04:42.696144+05:30
c54adfe3-238e-4862-a47e-2ea2cc0f6037	9b6e9da5-e0db-41e6-9884-6ba1c2ecc28f	192.168.7.129	Dart/3.13 (dart:io)	\N	f	2026-11-15 17:13:14.822874+05:30
c956a877-40bd-4660-a1cf-67ef284e1736	9b6e9da5-e0db-41e6-9884-6ba1c2ecc28f	192.168.7.129	Dart/3.13 (dart:io)	\N	t	2026-11-15 17:13:28.711873+05:30
\.


--
-- TOC entry 5807 (class 0 OID 125501)
-- Dependencies: 229
-- Data for Name: merchant_profiles; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.merchant_profiles (id, name, reg_number, tax_number, category_code, business_country_code, business_address, created_at, updated_at) FROM stdin;
\.


--
-- TOC entry 5827 (class 0 OID 126021)
-- Dependencies: 249
-- Data for Name: momo_gateway_mappings; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.momo_gateway_mappings (id, provider_id, gateway, gateway_code, country_code, created_at, updated_at) FROM stdin;
70084858-296b-48cb-ae24-5cf9fbd2779f	662ad17b-9d7b-4150-8d4d-78592ac87745	PAYSTACK	MPESA	KE	2026-10-23 14:22:19.508475+05:30	2026-10-23 14:22:19.508475+05:30
eedee910-e6a9-47ad-8228-06141cf50491	3e30d2cc-0c36-436a-9700-85068fc61854	PAYSTACK	VOD	GH	2026-10-23 14:22:19.508475+05:30	2026-10-23 14:22:19.508475+05:30
c4ef9474-4282-4e18-b669-bf006f6c1a45	1ebf5bcd-3346-416a-8b7b-06a8cc3cfff9	PAYSTACK	AIRTEL	KE	2026-10-23 14:22:19.508475+05:30	2026-10-23 14:22:19.508475+05:30
0b208139-8cd6-4bd9-852b-df37d896d27b	43ebe087-39d0-4f9f-a7bf-471057667137	PAYSTACK	ATL	GH	2026-10-23 14:22:19.508475+05:30	2026-10-23 14:22:19.508475+05:30
57e0e72b-06a5-4584-bfe9-e3f06ac539b0	c23c4a1d-3ebf-4458-8c41-b0336b786b7e	PAYSTACK	MTN	GH	2026-10-23 14:22:19.508475+05:30	2026-10-23 14:22:19.508475+05:30
e02a2c33-380b-4e1f-9341-2ec728578590	01f3f8c7-27a8-4384-8713-69644408a4d5	flutterwave	BIL108	GH	2026-10-26 21:04:30.824093+05:30	2026-10-26 21:04:30.824093+05:30
32f8971c-0998-435f-95c6-e97915c0f774	43ebe087-39d0-4f9f-a7bf-471057667137	paystack	ATL	GH	2026-10-26 21:04:31.142531+05:30	2026-10-26 21:04:31.142531+05:30
5e0ae745-8cfb-4954-9291-89b924395312	c23c4a1d-3ebf-4458-8c41-b0336b786b7e	paystack	MTN	GH	2026-10-26 21:04:31.153554+05:30	2026-10-26 21:04:31.153554+05:30
2458b1a7-509e-4610-a9ee-9383e6e12d0b	3e30d2cc-0c36-436a-9700-85068fc61854	paystack	VOD	GH	2026-10-26 21:04:31.162534+05:30	2026-10-26 21:04:31.162534+05:30
ad96a1cd-f897-46aa-94ac-4fd3f27496cf	fe03f542-a0ab-43c5-a01b-3450925028fa	flutterwave	BIL107	NG	2026-10-26 21:04:38.698453+05:30	2026-10-26 21:04:38.698453+05:30
e5d179ca-5233-499f-9b6f-cebbc107e120	bcdc24e6-38f3-427f-a7a8-556268579348	flutterwave	BIL103	NG	2026-10-26 21:04:38.74035+05:30	2026-10-26 21:04:38.74035+05:30
c99b1e58-71d3-4ce6-af50-1809d2d9be61	11313d9c-405e-4c19-81ef-3b180eb72133	flutterwave	BIL106	NG	2026-10-26 21:04:38.750349+05:30	2026-10-26 21:04:38.750349+05:30
527c560e-7488-42d9-8f38-9c04859c30d8	89b69c2e-3845-4b40-bdcf-df0b53e1a870	flutterwave	BIL128	NG	2026-10-26 21:04:38.821348+05:30	2026-10-26 21:04:38.821348+05:30
dc04b1fa-2ffa-438e-b42b-719aeb310eea	f5480981-bbd1-481a-b9df-86f7acff40bd	flutterwave	BIL100	NG	2026-10-26 21:04:38.824346+05:30	2026-10-26 21:04:38.824346+05:30
3a46c004-9ecd-4939-87a3-00bd0b50db70	01ffccf7-81ce-49bd-8f5e-b5c5ad93997e	flutterwave	BIL118	NG	2026-10-26 21:04:38.83135+05:30	2026-10-26 21:04:38.83135+05:30
f722c51f-542b-4dc6-924c-6ad885aba20e	70338515-7489-4cf5-a50d-b3f6701786d6	flutterwave	BIL132	NG	2026-10-26 21:04:38.837346+05:30	2026-10-26 21:04:38.837346+05:30
5f84f08b-7dde-451b-b360-4d87a36e8871	c2b010ac-a433-4ccf-adf6-663f0e14122d	flutterwave	BIL119	NG	2026-10-26 21:04:38.847349+05:30	2026-10-26 21:04:38.847349+05:30
1123f39e-2fc2-4ccc-acf1-28bf39602283	98c4abeb-1bd9-436e-a321-0afe64136775	flutterwave	BIL111	NG	2026-10-26 21:04:38.85735+05:30	2026-10-26 21:04:38.85735+05:30
254c3015-368e-4c1c-a5a3-0c0581ae1580	aacf6176-a249-4b33-b876-4325abef4769	flutterwave	BIL117	NG	2026-10-26 21:04:38.861353+05:30	2026-10-26 21:04:38.861353+05:30
08d192c7-613a-40fe-9106-ce3f156ff165	aa3f8d0d-8f5c-461a-b90f-9f340f6cc246	flutterwave	BIL130	NG	2026-10-26 21:04:38.868349+05:30	2026-10-26 21:04:38.868349+05:30
2a4240c0-095f-4e64-9151-b8d520cbb6f3	9f38b894-0598-4802-b490-952cbe2877a6	flutterwave	BIL122	NG	2026-10-26 21:04:38.874346+05:30	2026-10-26 21:04:38.874346+05:30
2361db50-c2df-478c-8852-a7598fb00d47	fc1ac6d4-45e2-4977-8087-067301b68bb6	flutterwave	BIL105	NG	2026-10-26 21:04:38.881348+05:30	2026-10-26 21:04:38.881348+05:30
0708d976-4351-4dfb-bf93-6362f69c9572	aaa4067b-4a37-40ca-a676-91538dcb8ff7	flutterwave	BIL102	NG	2026-10-26 21:04:38.919348+05:30	2026-10-26 21:04:38.919348+05:30
5b4c3fb7-1495-41b1-ad86-09d674baa1c8	de37d2c2-e68d-4b03-ba8b-66c5cc05e3b3	flutterwave	BIL120	NG	2026-10-26 21:04:38.92636+05:30	2026-10-26 21:04:38.92636+05:30
f3e90166-f84d-4e2f-a14a-1412e8d3d7a0	324f7323-9700-45a5-806a-6d3cbd26ead8	flutterwave	BIL116	NG	2026-10-26 21:04:38.942348+05:30	2026-10-26 21:04:38.942348+05:30
2d6228c7-fe59-4060-a51f-da7b5e6688b9	520d22c2-21cf-41a2-b647-73a073f57b58	flutterwave	BIL113	NG	2026-10-26 21:04:38.946347+05:30	2026-10-26 21:04:38.946347+05:30
92ca3f19-55f3-4568-a3cb-621ec3501706	5b72dd4f-244f-4801-8260-f20b0365bba7	flutterwave	BIL110	NG	2026-10-26 21:04:38.952348+05:30	2026-10-26 21:04:38.952348+05:30
6f49ffa1-4f6b-4e33-8ba7-5caffb6da80f	50783a03-f77f-442c-b02a-494e4ae90e9b	flutterwave	BIL127	NG	2026-10-26 21:04:38.956348+05:30	2026-10-26 21:04:38.956348+05:30
fbbc5548-52dd-4718-8919-bc9145addcd8	d080a16b-bfd6-4145-8980-e4db354101c3	flutterwave	BIL129	NG	2026-10-26 21:04:38.96335+05:30	2026-10-26 21:04:38.96335+05:30
7a6907eb-cf37-46fc-8ce0-a1f5e67bf118	b7812ebf-1539-4e2c-895d-8abd3cdfdb67	flutterwave	BIL112	NG	2026-10-26 21:04:38.971346+05:30	2026-10-26 21:04:38.971346+05:30
dc09bb14-2ed3-4e99-81db-627d1e2531ac	30f93339-6bad-4ea4-907e-d9e8c45abb18	flutterwave	BIL115	NG	2026-10-26 21:04:38.983346+05:30	2026-10-26 21:04:38.983346+05:30
d30c6b77-5e55-47fd-b61a-3f500f506486	3112d1bd-7613-4b38-ac3f-81b1f7c8ba4b	flutterwave	BIL126	NG	2026-10-26 21:04:38.988346+05:30	2026-10-26 21:04:38.988346+05:30
823996fb-b382-4e37-b5c3-186e8eaca449	fda9d384-4993-4201-b4e2-e075dec87dd6	flutterwave	BIL104	NG	2026-10-26 21:04:38.996349+05:30	2026-10-26 21:04:38.996349+05:30
c4b1fb99-e823-45aa-8eec-27399f7ee8b9	8765cd8f-6d49-4045-b43e-2f0cfafce896	flutterwave	BIL136	NG	2026-10-26 21:04:39.029349+05:30	2026-10-26 21:04:39.029349+05:30
99131624-de5e-4389-94bf-a60b59b49fe6	263343b3-6db2-4fb1-b447-479f9ede316a	flutterwave	BIL099	NG	2026-10-26 21:04:39.032347+05:30	2026-10-26 21:04:39.032347+05:30
7a435158-a832-4f8e-8e7a-b3866989e951	00fed7ef-4539-4e4d-acf8-a4871de40b51	flutterwave	BIL133	NG	2026-10-26 21:04:39.035347+05:30	2026-10-26 21:04:39.035347+05:30
babfe35d-8057-459f-8b69-8ca87c946277	5c19543b-225f-40b2-8243-47eac4f31773	flutterwave	BIL114	NG	2026-10-26 21:04:39.040346+05:30	2026-10-26 21:04:39.040346+05:30
471bd1dc-035f-4627-b380-0e4dbe5af88d	82f5856a-317d-471d-9724-460424616f99	flutterwave	BIL101	NG	2026-10-26 21:04:39.046351+05:30	2026-10-26 21:04:39.046351+05:30
94a9b1d3-9f16-459e-9659-f02fc2fd7873	11482ec2-41cb-4f3d-8497-3b9c77816809	flutterwave	BIL125	NG	2026-10-26 21:04:39.051346+05:30	2026-10-26 21:04:39.051346+05:30
1ba3ed9b-02b5-4d13-99f5-a8d6b31bb8bc	ae81d1e5-4e50-4dd4-8326-757176e1c803	flutterwave	BIL123	NG	2026-10-26 21:04:39.054348+05:30	2026-10-26 21:04:39.054348+05:30
8ce7119b-5e43-4380-b277-7e589371a919	19da048a-08a1-4f1a-bc96-10a64e9fdfa0	flutterwave	BIL121	NG	2026-10-26 21:04:39.113349+05:30	2026-10-26 21:04:39.113349+05:30
2670a143-183a-4f30-a1b7-fbff1cd394ee	fce6e9f9-384a-4277-9224-72db35c5bc32	flutterwave	BIL138	KE	2026-10-26 21:04:44.306641+05:30	2026-10-26 21:04:44.306641+05:30
b54ca3c6-f28e-43f8-9584-b0cc1ac59b5a	db19fd18-2994-435f-986a-e4f9ac1d7503	flutterwave	BIL139	KE	2026-10-26 21:04:44.314638+05:30	2026-10-26 21:04:44.314638+05:30
d8baa09f-9115-4784-8441-118f9cfc9089	1b956aa7-1b2b-41b2-9e28-5501eaafe952	flutterwave	BIL140	KE	2026-10-26 21:04:44.320639+05:30	2026-10-26 21:04:44.320639+05:30
078f59fe-c9bb-443e-9332-f76bf8eb2852	dfc1e786-2feb-4d0d-8cf6-80b273395410	paystack	ATL_KE	KE	2026-10-26 21:04:44.864983+05:30	2026-10-26 21:04:44.864983+05:30
a01202b6-ca53-4544-9670-b8e19f67a75f	662ad17b-9d7b-4150-8d4d-78592ac87745	paystack	MPESA	KE	2026-10-26 21:04:44.868975+05:30	2026-10-26 21:04:44.868975+05:30
7332b53e-ff0d-4b83-a0eb-4ebe982a69c5	b1d96f27-879f-4952-a252-bf668f9b2fbb	paystack	97	KE	2026-10-26 21:04:44.872974+05:30	2026-10-26 21:04:44.872974+05:30
5b7b86c7-e0a9-45d8-8875-d51c885601bb	208e1fe3-734a-42b4-aae5-6047080adcec	paystack	MTN_CI	CI	2026-10-26 21:05:09.927176+05:30	2026-10-26 21:05:09.927176+05:30
563294b9-1aad-4fc1-989e-0abc18fcea98	d6295b55-45d1-4854-80fe-eb636605b292	paystack	ORANGE_CI	CI	2026-10-26 21:05:09.931153+05:30	2026-10-26 21:05:09.931153+05:30
019c3aca-20f4-4cc3-b712-6a0079cb2c99	70ff0c3d-a75c-4c9c-99cb-be5158774e3e	paystack	WAVE_CI	CI	2026-10-26 21:05:09.935159+05:30	2026-10-26 21:05:09.935159+05:30
0b3ec165-c064-49fd-9b53-57ee9c3bec12	382573a2-c35e-44a8-b227-0ed0dbe6990c	paystack	MTN_CI	SN	2026-10-26 21:05:13.838062+05:30	2026-10-26 21:05:13.838062+05:30
90b134d5-f01e-4666-8964-eec1b022f5b1	0131648d-a8a8-4ab9-be4c-189b35e7d343	paystack	ORANGE_CI	SN	2026-10-26 21:05:13.848063+05:30	2026-10-26 21:05:13.848063+05:30
8db5e1f4-8b35-4a0c-ba4c-427bd8dd6179	35299a54-553c-49ed-a327-c5084e8aafad	paystack	WAVE_CI	SN	2026-10-26 21:05:13.855051+05:30	2026-10-26 21:05:13.855051+05:30
\.


--
-- TOC entry 5826 (class 0 OID 126004)
-- Dependencies: 248
-- Data for Name: momo_providers; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.momo_providers (id, name, code, country_code, active, created_at, updated_at, gateway_id) FROM stdin;
01f3f8c7-27a8-4384-8713-69644408a4d5	TIGO VTU	BIL108	GH	t	2026-10-26 21:04:30.816087+05:30	2026-10-26 21:04:30.816087+05:30	70000000-0000-0000-0000-000000000002
43ebe087-39d0-4f9f-a7bf-471057667137	AirtelTigo	ATL	GH	t	2026-10-23 14:22:17.708021+05:30	2026-10-23 14:22:17.708021+05:30	70000000-0000-0000-0000-000000000001
c23c4a1d-3ebf-4458-8c41-b0336b786b7e	MTN	MTN	GH	t	2026-10-23 14:22:17.708021+05:30	2026-10-23 14:22:17.708021+05:30	70000000-0000-0000-0000-000000000001
3e30d2cc-0c36-436a-9700-85068fc61854	Vodafone	VOD	GH	t	2026-10-23 14:22:17.708021+05:30	2026-10-23 14:22:17.708021+05:30	70000000-0000-0000-0000-000000000001
5b72dd4f-244f-4801-8260-f20b0365bba7	IKEDC TOP UP (PREPAID)	BIL110	NG	t	2026-10-26 21:04:38.950347+05:30	2026-10-26 21:04:38.950347+05:30	70000000-0000-0000-0000-000000000002
50783a03-f77f-442c-b02a-494e4ae90e9b	IPNX Payment	BIL127	NG	t	2026-10-26 21:04:38.955348+05:30	2026-10-26 21:04:38.955348+05:30	70000000-0000-0000-0000-000000000002
b1d96f27-879f-4952-a252-bf668f9b2fbb	Telkom Kenya	97	KE	t	2026-10-26 21:04:44.870975+05:30	2026-10-26 21:04:44.870975+05:30	70000000-0000-0000-0000-000000000001
bcdc24e6-38f3-427f-a7a8-556268579348	9MOBILE VTU	BIL103	NG	t	2026-10-26 21:04:38.73735+05:30	2026-10-26 21:04:38.73735+05:30	70000000-0000-0000-0000-000000000002
1ebf5bcd-3346-416a-8b7b-06a8cc3cfff9	Airtel Money	AIRTEL	KE	f	2026-10-23 14:22:17.708021+05:30	2026-10-23 14:22:17.708021+05:30	70000000-0000-0000-0000-000000000001
70338515-7489-4cf5-a50d-b3f6701786d6	Courier Services	BIL132	NG	t	2026-10-26 21:04:38.836348+05:30	2026-10-26 21:04:38.836348+05:30	70000000-0000-0000-0000-000000000002
d080a16b-bfd6-4145-8980-e4db354101c3	Unlimited Starter Plan	BIL129	NG	t	2026-10-26 21:04:38.961355+05:30	2026-10-26 21:04:38.961355+05:30	70000000-0000-0000-0000-000000000002
3112d1bd-7613-4b38-ac3f-81b1f7c8ba4b	LCC Top up	BIL126	NG	t	2026-10-26 21:04:38.987348+05:30	2026-10-26 21:04:38.987348+05:30	70000000-0000-0000-0000-000000000002
208e1fe3-734a-42b4-aae5-6047080adcec	MTN CIV	MTN_CI	CI	t	2026-10-26 21:05:09.924163+05:30	2026-10-26 21:05:09.924163+05:30	70000000-0000-0000-0000-000000000001
d6295b55-45d1-4854-80fe-eb636605b292	ORANGE CIV	ORANGE_CI	CI	t	2026-10-26 21:05:09.929159+05:30	2026-10-26 21:05:09.929159+05:30	70000000-0000-0000-0000-000000000001
70ff0c3d-a75c-4c9c-99cb-be5158774e3e	WAVE CIV	WAVE_CI	CI	t	2026-10-26 21:05:09.933153+05:30	2026-10-26 21:05:09.933153+05:30	70000000-0000-0000-0000-000000000001
382573a2-c35e-44a8-b227-0ed0dbe6990c	MTN CIV	MTN_CI	SN	t	2026-10-26 21:05:13.833052+05:30	2026-10-26 21:05:13.833052+05:30	70000000-0000-0000-0000-000000000001
0131648d-a8a8-4ab9-be4c-189b35e7d343	ORANGE CIV	ORANGE_CI	SN	t	2026-10-26 21:05:13.84306+05:30	2026-10-26 21:05:13.84306+05:30	70000000-0000-0000-0000-000000000001
35299a54-553c-49ed-a327-c5084e8aafad	WAVE CIV	WAVE_CI	SN	t	2026-10-26 21:05:13.852049+05:30	2026-10-26 21:05:13.852049+05:30	70000000-0000-0000-0000-000000000001
fe03f542-a0ab-43c5-a01b-3450925028fa	9MOBILE 11.5GB data bundle	BIL107	NG	t	2026-10-26 21:04:38.695451+05:30	2026-10-26 21:04:38.695451+05:30	70000000-0000-0000-0000-000000000002
c2b010ac-a433-4ccf-adf6-663f0e14122d	DSTV Payment	BIL119	NG	t	2026-10-26 21:04:38.846349+05:30	2026-10-26 21:04:38.846349+05:30	70000000-0000-0000-0000-000000000002
b7812ebf-1539-4e2c-895d-8abd3cdfdb67	KADUNA TOP UP	BIL112	NG	t	2026-10-26 21:04:38.970347+05:30	2026-10-26 21:04:38.970347+05:30	70000000-0000-0000-0000-000000000002
8765cd8f-6d49-4045-b43e-2f0cfafce896	MTN Hynet Payment	BIL136	NG	t	2026-10-26 21:04:39.028347+05:30	2026-10-26 21:04:39.028347+05:30	70000000-0000-0000-0000-000000000002
263343b3-6db2-4fb1-b447-479f9ede316a	AIRTIME	BIL099	NG	t	2026-10-26 21:04:39.031346+05:30	2026-10-26 21:04:39.031346+05:30	70000000-0000-0000-0000-000000000002
00fed7ef-4539-4e4d-acf8-a4871de40b51	Dealer POS Payments	BIL133	NG	t	2026-10-26 21:04:39.034359+05:30	2026-10-26 21:04:39.034359+05:30	70000000-0000-0000-0000-000000000002
aacf6176-a249-4b33-b876-4325abef4769	ENUGU DISCO ELECTRIC BILLS POSTPAID TOPUP	BIL117	NG	t	2026-10-26 21:04:38.859352+05:30	2026-10-26 21:04:38.859352+05:30	70000000-0000-0000-0000-000000000002
89b69c2e-3845-4b40-bdcf-df0b53e1a870	Airtel Dealer payment	BIL128	NG	t	2026-10-26 21:04:38.819349+05:30	2026-10-26 21:04:38.819349+05:30	70000000-0000-0000-0000-000000000002
f5480981-bbd1-481a-b9df-86f7acff40bd	AIRTEL VTU	BIL100	NG	t	2026-10-26 21:04:38.823349+05:30	2026-10-26 21:04:38.823349+05:30	70000000-0000-0000-0000-000000000002
30f93339-6bad-4ea4-907e-d9e8c45abb18	KANO DISCO POSTPAID TOPUP	BIL115	NG	t	2026-10-26 21:04:38.982348+05:30	2026-10-26 21:04:38.982348+05:30	70000000-0000-0000-0000-000000000002
aa3f8d0d-8f5c-461a-b90f-9f340f6cc246	FIRS Education Tax	BIL130	NG	t	2026-10-26 21:04:38.866349+05:30	2026-10-26 21:04:38.866349+05:30	70000000-0000-0000-0000-000000000002
98c4abeb-1bd9-436e-a321-0afe64136775	EKEDC PREPAID TOPUP	BIL111	NG	t	2026-10-26 21:04:38.855346+05:30	2026-10-26 21:04:38.855346+05:30	70000000-0000-0000-0000-000000000002
ae81d1e5-4e50-4dd4-8326-757176e1c803	SUPER - One Month	BIL123	NG	t	2026-10-26 21:04:39.053347+05:30	2026-10-26 21:04:39.053347+05:30	70000000-0000-0000-0000-000000000002
9f38b894-0598-4802-b490-952cbe2877a6	FIRS Payment	BIL122	NG	t	2026-10-26 21:04:38.873347+05:30	2026-10-26 21:04:38.873347+05:30	70000000-0000-0000-0000-000000000002
82f5856a-317d-471d-9724-460424616f99	Smile 1GB Data Bundle	BIL101	NG	t	2026-10-26 21:04:39.045351+05:30	2026-10-26 21:04:39.045351+05:30	70000000-0000-0000-0000-000000000002
11482ec2-41cb-4f3d-8497-3b9c77816809	TOP UP ACCOUNT	BIL125	NG	t	2026-10-26 21:04:39.050347+05:30	2026-10-26 21:04:39.050347+05:30	70000000-0000-0000-0000-000000000002
1b956aa7-1b2b-41b2-9e28-5501eaafe952	Postpaid	BIL140	KE	t	2026-10-26 21:04:44.318639+05:30	2026-10-26 21:04:44.318639+05:30	70000000-0000-0000-0000-000000000002
aaa4067b-4a37-40ca-a676-91538dcb8ff7	GLO VTU	BIL102	NG	t	2026-10-26 21:04:38.917348+05:30	2026-10-26 21:04:38.917348+05:30	70000000-0000-0000-0000-000000000002
fda9d384-4993-4201-b4e2-e075dec87dd6	MTN 5 GB data bundle	BIL104	NG	t	2026-10-26 21:04:38.99535+05:30	2026-10-26 21:04:38.99535+05:30	70000000-0000-0000-0000-000000000002
5c19543b-225f-40b2-8243-47eac4f31773	PHC DISCO PREPAID TOPUP	BIL114	NG	t	2026-10-26 21:04:39.038346+05:30	2026-10-26 21:04:39.038346+05:30	70000000-0000-0000-0000-000000000002
324f7323-9700-45a5-806a-6d3cbd26ead8	IBADAN DISCO ELECTRICITY PREPAID	BIL116	NG	t	2026-10-26 21:04:38.940348+05:30	2026-10-26 21:04:38.940348+05:30	70000000-0000-0000-0000-000000000002
fc1ac6d4-45e2-4977-8087-067301b68bb6	GLO 5GB data bundle	BIL105	NG	t	2026-10-26 21:04:38.879349+05:30	2026-10-26 21:04:38.879349+05:30	70000000-0000-0000-0000-000000000002
19da048a-08a1-4f1a-bc96-10a64e9fdfa0	Swift Subscription	BIL121	NG	t	2026-10-26 21:04:39.111352+05:30	2026-10-26 21:04:39.111352+05:30	70000000-0000-0000-0000-000000000002
fce6e9f9-384a-4277-9224-72db35c5bc32	AIRTEL	BIL138	KE	t	2026-10-26 21:04:44.304639+05:30	2026-10-26 21:04:44.304639+05:30	70000000-0000-0000-0000-000000000002
db19fd18-2994-435f-986a-e4f9ac1d7503	DSTV	BIL139	KE	t	2026-10-26 21:04:44.312639+05:30	2026-10-26 21:04:44.312639+05:30	70000000-0000-0000-0000-000000000002
dfc1e786-2feb-4d0d-8cf6-80b273395410	Airtel Kenya	ATL_KE	KE	t	2026-10-26 21:04:44.862974+05:30	2026-10-26 21:04:44.862974+05:30	70000000-0000-0000-0000-000000000001
662ad17b-9d7b-4150-8d4d-78592ac87745	M-PESA	MPESA	KE	t	2026-10-23 14:22:17.708021+05:30	2026-10-23 14:22:17.708021+05:30	70000000-0000-0000-0000-000000000001
11313d9c-405e-4c19-81ef-3b180eb72133	AIRTEL 10GB data bundle	BIL106	NG	t	2026-10-26 21:04:38.748349+05:30	2026-10-26 21:04:38.748349+05:30	70000000-0000-0000-0000-000000000002
de37d2c2-e68d-4b03-ba8b-66c5cc05e3b3	GOTV Plus	BIL120	NG	t	2026-10-26 21:04:38.924346+05:30	2026-10-26 21:04:38.924346+05:30	70000000-0000-0000-0000-000000000002
01ffccf7-81ce-49bd-8f5e-b5c5ad93997e	BENIN DISCO ELECTRICITY BILLS (Prepaid)	BIL118	NG	t	2026-10-26 21:04:38.829346+05:30	2026-10-26 21:04:38.829346+05:30	70000000-0000-0000-0000-000000000002
520d22c2-21cf-41a2-b647-73a073f57b58	IKEDC  POSTPAID	BIL113	NG	t	2026-10-26 21:04:38.945349+05:30	2026-10-26 21:04:38.945349+05:30	70000000-0000-0000-0000-000000000002
\.


--
-- TOC entry 5852 (class 0 OID 126626)
-- Dependencies: 274
-- Data for Name: notifications; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.notifications (id, user_id, title, message, type, reference_id, is_read, created_at, updated_at) FROM stdin;
73e6392c-a971-4d99-a742-55264d3a2eba	a17b8137-fb14-4cda-a701-aad96cd1ed49	Money Sent	You sent GHS 20.00 to Desire Musarafu	P2P_TRANSFER	ZP_20261028170623_AUJB5	f	2026-10-28 22:36:22.750507+05:30	2026-10-28 22:36:22.750507+05:30
ef35e4fc-d9a4-4297-9491-31f56426af6c	9b6e9da5-e0db-41e6-9884-6ba1c2ecc28f	Money Received	You received GHS 20.00 from Testing test	P2P_TRANSFER	ZP_20261028170623_AUJB5	f	2026-10-28 22:36:22.754508+05:30	2026-10-28 22:36:22.754508+05:30
c9522f1c-a72c-4c4b-93ae-73d4758ebb1e	9b6e9da5-e0db-41e6-9884-6ba1c2ecc28f	Money Sent	You sent GHS 2.53 to Testing test	P2P_TRANSFER	ZP_20261031070846_TYUTZ	f	2026-10-31 12:38:47.753824+05:30	2026-10-31 12:38:47.753824+05:30
a38c411e-2894-43ca-a680-c50ec4b26533	a17b8137-fb14-4cda-a701-aad96cd1ed49	Money Received	You received GHS 2.53 from Desire Musarafu	P2P_TRANSFER	ZP_20261031070846_TYUTZ	f	2026-10-31 12:38:47.758896+05:30	2026-10-31 12:38:47.758896+05:30
6c5dac38-63d7-4cd3-8c62-680de2e6e245	9b6e9da5-e0db-41e6-9884-6ba1c2ecc28f	Money Sent	You sent GHS 2.22 to Testing test	P2P_TRANSFER	ZP_20261102221908_OM801	f	2026-11-03 03:49:09.874554+05:30	2026-11-03 03:49:09.874554+05:30
84caabdc-bf06-47f9-83c5-ae6357d1c138	a17b8137-fb14-4cda-a701-aad96cd1ed49	Money Received	You received GHS 2.22 from Desire Musarafu	P2P_TRANSFER	ZP_20261102221908_OM801	f	2026-11-03 03:49:09.876557+05:30	2026-11-03 03:49:09.876557+05:30
af0f7906-2c85-40d4-a1eb-c92f5eb91c36	9b6e9da5-e0db-41e6-9884-6ba1c2ecc28f	Money Sent	You sent GHS 3.00 to Testing test	P2P_TRANSFER	ZP_20261102222303_XVX16	f	2026-11-03 03:53:03.170415+05:30	2026-11-03 03:53:03.170415+05:30
78495710-5656-4a08-906b-01612297b983	a17b8137-fb14-4cda-a701-aad96cd1ed49	Money Received	You received GHS 3.00 from Desire Musarafu	P2P_TRANSFER	ZP_20261102222303_XVX16	f	2026-11-03 03:53:03.171413+05:30	2026-11-03 03:53:03.171413+05:30
a6c989a7-3ab9-4b63-a950-8638d2aea527	a17b8137-fb14-4cda-a701-aad96cd1ed49	Transfer Failed	Your transfer of GHS 2.3000 to Pastor Bright did not go through. The money was returned to your wallet.	CASH_OUT_BANK	ZP_20261103232113_PEHYB	f	2026-11-04 04:51:18.155174+05:30	2026-11-04 04:51:18.155174+05:30
c5bc4134-4a7b-4ea3-823b-cc6750265378	a17b8137-fb14-4cda-a701-aad96cd1ed49	Money saved	GHS 10.00 was added to your goal "Rent fund".	SAVINGS_DEPOSIT	SAV-f84cefea-07f4-4966-805d-8513da257ad7	f	2026-11-04 12:36:30.992624+05:30	2026-11-04 12:36:30.992624+05:30
b058b050-9e47-4e72-bec9-d090fc4e6515	a17b8137-fb14-4cda-a701-aad96cd1ed49	PIN changed	Your ZentraPay transaction PIN was changed.	SECURITY	\N	f	2026-11-04 12:44:08.402419+05:30	2026-11-04 12:44:08.402419+05:30
fcc19148-982a-40e7-a09c-8b9dd15ea749	a17b8137-fb14-4cda-a701-aad96cd1ed49	Money Sent	You sent GHS 2.30 to Desire Musarafu	P2P_TRANSFER	ZP_20261104071639_TWE0P	f	2026-11-04 12:46:37.633318+05:30	2026-11-04 12:46:37.633318+05:30
28447e70-d9d0-49e7-8f16-63162fcbf972	9b6e9da5-e0db-41e6-9884-6ba1c2ecc28f	Money Received	You received GHS 2.30 from Testing test	P2P_TRANSFER	ZP_20261104071639_TWE0P	f	2026-11-04 12:46:37.634316+05:30	2026-11-04 12:46:37.634316+05:30
54abafc8-9045-492f-98fc-e7811bfb62c5	a17b8137-fb14-4cda-a701-aad96cd1ed49	Money Sent	You sent GHS 2.20 to Desire Musarafu	P2P_TRANSFER	ZP_20261104071731_SN2LS	f	2026-11-04 12:47:29.280769+05:30	2026-11-04 12:47:29.280769+05:30
de5bd9c3-8bb9-4e96-9f88-6063c1371e35	9b6e9da5-e0db-41e6-9884-6ba1c2ecc28f	Money Received	You received GHS 2.20 from Testing test	P2P_TRANSFER	ZP_20261104071731_SN2LS	f	2026-11-04 12:47:29.281766+05:30	2026-11-04 12:47:29.281766+05:30
7bf5332a-fc6c-44a8-8240-a0b76e8712c7	a17b8137-fb14-4cda-a701-aad96cd1ed49	Money saved	GHS 12.00 was added to your goal "Rent fund".	SAVINGS_DEPOSIT	SAV-27e11018-aaf7-47f6-aac6-750bc510c0c4	f	2026-11-04 14:36:55.246307+05:30	2026-11-04 14:36:55.246307+05:30
828052e0-5ee5-4a21-b7fb-173b34163d47	a17b8137-fb14-4cda-a701-aad96cd1ed49	Savings withdrawn	GHS 22.00 was moved from your goal "Rent fund" to your wallet.	SAVINGS_WITHDRAWAL	SAV-66e7e354-04cc-4153-8b16-e0edeef692b9	f	2026-11-04 14:37:14.04379+05:30	2026-11-04 14:37:14.04379+05:30
10ac8bc3-9d74-45f5-a647-d7d3d88c511f	a17b8137-fb14-4cda-a701-aad96cd1ed49	Money saved	GHS 15.32 was added to your goal "testing".	SAVINGS_DEPOSIT	SAV-fef250ac-b51e-4494-9533-75cac32ea4e1	f	2026-11-04 14:37:55.470057+05:30	2026-11-04 14:37:55.470057+05:30
31b8fa38-7a65-49e6-99c2-76d813880234	45dae0dc-4321-4f5d-900e-3126023488ae	Money Sent	You sent GHS 10.00 to Desire Musarafu	P2P_TRANSFER	ZP_20261107090053_FZDDV	f	2026-11-07 14:30:54.152526+05:30	2026-11-07 14:30:54.152526+05:30
dce8096f-d2d5-4cba-823e-ed864451e26f	9b6e9da5-e0db-41e6-9884-6ba1c2ecc28f	Money Received	You received GHS 10.00 from Evans Ackaah	P2P_TRANSFER	ZP_20261107090053_FZDDV	f	2026-11-07 14:30:54.154524+05:30	2026-11-07 14:30:54.154524+05:30
ca630645-bc4e-4275-941d-69fbbe54cc4b	ad1e48fb-2bfd-4e85-9144-ea5afe05d4d7	Identity verified	Your documents were checked and approved. You can now send and receive money.	SYSTEM	\N	f	2026-11-07 22:04:48.98219+05:30	2026-11-07 22:04:48.98219+05:30
4062c435-f72d-4b86-a5c5-a6cfca290622	9b6e9da5-e0db-41e6-9884-6ba1c2ecc28f	Money Sent	You sent GHS 10.00 to Testing test	P2P_TRANSFER	ZP_20261115142035_THJM6	f	2026-11-15 19:50:35.157142+05:30	2026-11-15 19:50:35.157142+05:30
094df7e6-f3f9-4ff6-995f-a4fe1099c5e3	a17b8137-fb14-4cda-a701-aad96cd1ed49	Money Received	You received GHS 10.00 from Desire Musarafu	P2P_TRANSFER	ZP_20261115142035_THJM6	f	2026-11-15 19:50:35.160144+05:30	2026-11-15 19:50:35.160144+05:30
\.


--
-- TOC entry 5825 (class 0 OID 125990)
-- Dependencies: 247
-- Data for Name: payment_channels; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.payment_channels (channel_code, channel_name, channel_type, country_code, gateway, is_active, id, created_at, updated_at) FROM stdin;
GH_GCB	GCB Bank	BANK	GH	PAYSTACK	t	50c5bf20-d249-41f2-a53a-7ae91196640a	2026-11-29 13:37:26.327096	2026-11-29 13:37:26.327096
GH_ECOBANK	Ecobank Ghana	BANK	GH	PAYSTACK	t	5934750e-2204-4e1d-b965-411da7b8df0e	2026-11-29 13:37:26.327096	2026-11-29 13:37:26.327096
GH_ABSA	Absa Bank Ghana	BANK	GH	PAYSTACK	t	a117a857-6943-41dd-b343-1a89fecb2c45	2026-11-29 13:37:26.327096	2026-11-29 13:37:26.327096
GH_MTN_MOMO	MTN Mobile Money	MOBILE_MONEY	GH	PAYSTACK	t	495b8efb-e09b-4f68-ad55-b9ca567cc237	2026-11-29 13:37:26.327096	2026-11-29 13:37:26.327096
GH_VODAFONE_CASH	Vodafone Cash	MOBILE_MONEY	GH	PAYSTACK	t	a48bfdca-4286-4348-a648-dfdf94b0d439	2026-11-29 13:37:26.327096	2026-11-29 13:37:26.327096
NG_GTBANK	Guaranty Trust Bank	BANK	NG	FLUTTERWAVE	t	7e2e9f36-6b60-49f4-964c-98afe3108ca4	2026-11-29 13:37:26.327096	2026-11-29 13:37:26.327096
NG_ZENITH	Zenith Bank	BANK	NG	FLUTTERWAVE	t	703d5a28-2339-4b61-bf57-f5ac5e522513	2026-11-29 13:37:26.327096	2026-11-29 13:37:26.327096
KE_MPESA	M-Pesa	MOBILE_MONEY	KE	FLUTTERWAVE	t	b125e320-29f6-49ee-bff9-77cef3c9be04	2026-11-29 13:37:26.327096	2026-11-29 13:37:26.327096
ZA_ABSA	Absa Bank South Africa	BANK	ZA	FLUTTERWAVE	t	23a14ec5-8481-46b8-baef-fbcf4e043a30	2026-11-29 13:37:26.327096	2026-11-29 13:37:26.327096
\.


--
-- TOC entry 5846 (class 0 OID 126459)
-- Dependencies: 268
-- Data for Name: points_ledger; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.points_ledger (ledger_id, user_id, points, reason, reference_type, reference_id, created_at) FROM stdin;
\.


--
-- TOC entry 5803 (class 0 OID 125419)
-- Dependencies: 225
-- Data for Name: provider_categories; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.provider_categories (category_code, category_name) FROM stdin;
UTILITY	Electricity & Water
AIRTIME	Airtime & Mobile Data
TV_SUBSCRIPTION	TV Subscription
INTERNET	Internet & Broadband
INSURANCE	Insurance
GOVERNMENT	Government Services
TRANSPORT	Transport & Toll
EDUCATION	Education & School Fees
HEALTH	Health & Medical
ENTERTAINMENT	Entertainment & Ticketing
MERCHANT_GENERAL	General Merchant
OTHER	Other
OTHERS	Other Services
\.


--
-- TOC entry 5821 (class 0 OID 125899)
-- Dependencies: 243
-- Data for Name: remittances; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.remittances (id, sender_id, receiver_id, transaction_id, amount, source_currency_code, destination_currency_code, exchange_rate, fee, status, channel, recipient_name, recipient_phone_number, recipient_country_code, reference, created_at, updated_at, idempotency_key) FROM stdin;
\.


--
-- TOC entry 5835 (class 0 OID 126270)
-- Dependencies: 257
-- Data for Name: rewards; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.rewards (reward_id, reward_type, title, description, worth, currency_code, is_active, created_at, updated_at, id) FROM stdin;
1	POINTS	500 ZPoints Milestone Bonus	Earn 500 reward points credited directly to your ZGrow gamification balance upon completing savings challenges.	500.00	PTS	t	2026-10-23 14:22:15.225805	2026-10-23 14:22:15.225805	17633c4c-c1e4-4e5c-9cf8-27deb36eb6c5
2	GIFT_BOX	Bronze Mystery Box	Unlock a mystery box containing random cashback vouchers and bonus points.	25.00	USD	t	2026-10-23 14:22:15.225805	2026-10-23 14:22:15.225805	cd14fe9d-fb7d-4698-9f0a-bf71f44d712b
3	CASHBACK	1% Cashback Voucher	Get 1% cashback on your next virtual card subscription or bill payment transaction.	10.00	USD	t	2026-10-23 14:22:15.225805	2026-10-23 14:22:15.225805	339cc289-d7c1-4057-b0ac-ef8621292ab7
4	GIFT_BOX	Gold VIP Saver Box	High-tier mystery box awarded for completing 60-day wealth accumulation challenges.	100.00	USD	t	2026-10-23 14:22:15.225805	2026-10-23 14:22:15.225805	2cafa0dd-ade9-410f-bfb2-8ee0bfce1f2f
5	BADGE	Early Investor Pioneer Badge	Exclusive digital badge for early adopters investing in ZGrow pool options.	0.00	USD	t	2026-10-23 14:22:15.225805	2026-10-23 14:22:15.225805	ae487136-75ae-4797-8eeb-37d2f25029d4
\.


--
-- TOC entry 5857 (class 0 OID 128107)
-- Dependencies: 279
-- Data for Name: saved_cards; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.saved_cards (id, bank, brand, card_type, country_code, created_at, exp_month, exp_year, gateway, is_default, last4, last_used_at, signature, status, token_encrypted, updated_at, user_id) FROM stdin;
\.


--
-- TOC entry 5833 (class 0 OID 126135)
-- Dependencies: 255
-- Data for Name: savings_accounts; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.savings_accounts (savings_id, user_id, wallet_id, savings_name, currency_code, balance, description, target_date, target_amount, status, created_at, updated_at) FROM stdin;
\.


--
-- TOC entry 5818 (class 0 OID 125747)
-- Dependencies: 240
-- Data for Name: service_providers; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.service_providers (id, code, name, category_code, aggregator_gateway, country_code, logo_url, metadata, min_amount, max_amount, is_active, is_maintenance_mode, created_at, updated_at) FROM stdin;
00cad460-3ec7-498b-a284-885985d567ac	GH_MTN	MTN Ghana	AIRTIME	PAYSTACK	GH	\N	\N	\N	\N	t	f	2026-10-23 14:22:11.627707+05:30	2026-10-23 14:22:11.627707+05:30
dd8acca5-23d9-4f23-95b2-443f99f3976f	GH_VODAFONE	Vodafone Ghana	AIRTIME	PAYSTACK	GH	\N	\N	\N	\N	t	f	2026-10-23 14:22:11.627707+05:30	2026-10-23 14:22:11.627707+05:30
d73bbb44-1023-4e35-a6f1-3c38749e62ec	GH_AIRTELTIGO	AirtelTigo Ghana	AIRTIME	PAYSTACK	GH	\N	\N	\N	\N	t	f	2026-10-23 14:22:11.627707+05:30	2026-10-23 14:22:11.627707+05:30
2017e62e-5ae5-4f6b-bf30-a9d980313f2c	NG_MTN	MTN Nigeria	AIRTIME	FLUTTERWAVE	NG	\N	\N	\N	\N	t	f	2026-10-23 14:22:11.627707+05:30	2026-10-23 14:22:11.627707+05:30
5b2753e4-0265-4fee-87de-0cc51493439a	NG_AIRTEL	Airtel Nigeria	AIRTIME	FLUTTERWAVE	NG	\N	\N	\N	\N	t	f	2026-10-23 14:22:11.627707+05:30	2026-10-23 14:22:11.627707+05:30
9953335d-36c1-4a7b-b67e-f0e7a9619973	NG_GLO	Glo Nigeria	AIRTIME	FLUTTERWAVE	NG	\N	\N	\N	\N	t	f	2026-10-23 14:22:11.627707+05:30	2026-10-23 14:22:11.627707+05:30
68d3bcf5-5f10-4f66-bc36-c15022a3d594	KE_SAFARICOM	Safaricom	AIRTIME	FLUTTERWAVE	KE	\N	\N	\N	\N	t	f	2026-10-23 14:22:11.627707+05:30	2026-10-23 14:22:11.627707+05:30
9c0fc789-1b1f-4b96-b135-77517ef7da40	ZA_VODACOM	Vodacom	AIRTIME	FLUTTERWAVE	ZA	\N	\N	\N	\N	t	f	2026-10-23 14:22:11.627707+05:30	2026-10-23 14:22:11.627707+05:30
ba30d447-5830-400c-8dd8-437f3d47fedb	ZA_MTN	MTN South Africa	AIRTIME	FLUTTERWAVE	ZA	\N	\N	\N	\N	t	f	2026-10-23 14:22:11.627707+05:30	2026-10-23 14:22:11.627707+05:30
77d78e85-392b-469e-ba43-76c528979627	UG_MTN	MTN Uganda	AIRTIME	FLUTTERWAVE	UG	\N	\N	\N	\N	t	f	2026-10-23 14:22:11.627707+05:30	2026-10-23 14:22:11.627707+05:30
\.


--
-- TOC entry 5849 (class 0 OID 126562)
-- Dependencies: 271
-- Data for Name: settings; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.settings (id, user_id, biometric_enabled, biometric_type, two_factor_enabled, two_factor_method, fraud_protection_enabled, created_at, updated_at, dark_mode, push_notifications_enabled, transaction_alerts_enabled) FROM stdin;
affe01e4-7007-407b-8f8a-8f16e81e775b	a17b8137-fb14-4cda-a701-aad96cd1ed49	f	FINGERPRINT	f	SMS	t	2026-10-28 21:14:52.380101+05:30	2026-11-04 12:44:50.716668+05:30	t	t	t
771eb579-da37-4b0b-b4e4-a9175fb2b015	dfd680b2-84b1-4f4b-9efb-227d9a5b1f33	f	\N	f	\N	t	2026-11-04 17:54:08.222822+05:30	2026-11-04 18:06:17.311789+05:30	t	t	t
b0fc367e-fbf4-442b-a552-00815ed95f9f	45dae0dc-4321-4f5d-900e-3126023488ae	f	\N	f	\N	t	2026-11-07 14:20:01.637818+05:30	2026-11-07 14:40:56.228698+05:30	f	t	t
058c4443-6747-4dac-9d6b-af3f718f1b5a	9b6e9da5-e0db-41e6-9884-6ba1c2ecc28f	f	\N	f	\N	t	2026-10-28 20:54:26.924548+05:30	2026-11-15 19:40:43.840428+05:30	f	t	t
\.


--
-- TOC entry 5866 (class 0 OID 164087)
-- Dependencies: 288
-- Data for Name: supported_identity_types; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.supported_identity_types (id, country_code, currency_code, identity_type_key, identity_type_name, is_active, regex_pattern, created_at, updated_at) FROM stdin;
\.


--
-- TOC entry 5816 (class 0 OID 125699)
-- Dependencies: 238
-- Data for Name: transactions; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.transactions (id, amount, status, metadata, failure_reason, created_at, updated_at, entry_id, transaction_type, sender_id, receiver_id, sender_name, receiver_name, source_currency_code, destination_currency_code, destination_identifier, purpose, sender_email, sender_phone_number, receiver_email, receiver_phone_number, internal_reference_id, external_reference_id, gateway_id, destination_amount, exchange_rate, rate_id, fee_amount, version, idempotency_key, gateway, transfer_code) FROM stdin;
7ddca73a-804d-4eaf-9763-65572523be2e	20.0000	SUCCESS	\N	\N	2026-10-28 22:36:22.697506+05:30	2026-10-28 22:36:22.697506+05:30	ENT_lF_hOfFHwnUJieb5ivExv	P2P_TRANSFER	a17b8137-fb14-4cda-a701-aad96cd1ed49	9b6e9da5-e0db-41e6-9884-6ba1c2ecc28f	Testing test	Desire Musarafu	GHS	GHS	+233123456789_GHS@zentrapay	Wallet transfer	test@gmail.com	+233123456780	musa@gmail.com	+233123456789	ZP_20261028170623_AUJB5	\N	\N	20.0000	\N	\N	0.0000	0	legacy:7ddca73a-804d-4eaf-9763-65572523be2e	\N	\N
3764c3a6-3a0f-46f0-80bc-08803d2b9f7a	2.5300	SUCCESS	\N	\N	2026-10-31 12:38:47.670831+05:30	2026-10-31 12:38:47.670831+05:30	ENT_qsh9x9XYDvUPzcF3jZayc	P2P_TRANSFER	9b6e9da5-e0db-41e6-9884-6ba1c2ecc28f	a17b8137-fb14-4cda-a701-aad96cd1ed49	Desire Musarafu	Testing test	GHS	GHS	+233123456780_GHS@zentrapay	Wallet transfer	musa@gmail.com	+233123456789	test@gmail.com	+233123456780	ZP_20261031070846_TYUTZ	\N	\N	2.5300	\N	\N	0.0000	0	legacy:3764c3a6-3a0f-46f0-80bc-08803d2b9f7a	\N	\N
d5638e13-ec0d-4249-9604-8fcb798e98c3	2.5500	FAILED	\N	This bank is not supported for transfers right now	2026-11-01 04:53:13.128092+05:30	2026-11-01 04:53:13.128092+05:30	ENT_GiB_bQH4NFzlDvr2QZWmw	CASH_OUT_BANK	9b6e9da5-e0db-41e6-9884-6ba1c2ecc28f	\N	Desire Musarafu	Pastor Bright	GHS	GHS	******0032	Wallet transfer	musa@gmail.com	+233123456789	\N	\N	ZP_20261031232311_MV77X	\N	\N	2.5500	\N	\N	0.0000	0	legacy:d5638e13-ec0d-4249-9604-8fcb798e98c3	\N	\N
eac4232c-7790-4ba3-b05c-95581c4da25b	2.2200	SUCCESS	\N	\N	2026-11-03 03:49:09.826551+05:30	2026-11-03 03:49:09.826551+05:30	ENT_-PYVcfNlBf1jUE0nXxZsv	P2P_TRANSFER	9b6e9da5-e0db-41e6-9884-6ba1c2ecc28f	a17b8137-fb14-4cda-a701-aad96cd1ed49	Desire Musarafu	Testing test	GHS	GHS	+233123456780_GHS@zentrapay	Wallet transfer	musa@gmail.com	+233123456789	test@gmail.com	+233123456780	ZP_20261102221908_OM801	\N	\N	2.2200	\N	\N	0.0000	0	legacy:eac4232c-7790-4ba3-b05c-95581c4da25b	\N	\N
99bf14ea-2ad3-4830-83ba-4dbdf684ab24	2.5500	FAILED	\N	This bank is not supported for transfers right now	2026-11-03 03:51:05.246797+05:30	2026-11-03 03:51:05.246797+05:30	ENT_5tormlBIoDNojH8agDVlA	CASH_OUT_BANK	9b6e9da5-e0db-41e6-9884-6ba1c2ecc28f	\N	Desire Musarafu	Pastor Bright	GHS	GHS	******0032	Wallet transfer	musa@gmail.com	+233123456789	\N	\N	ZP_20261102222105_MVYCD	\N	\N	2.5500	\N	\N	0.0000	0	legacy:99bf14ea-2ad3-4830-83ba-4dbdf684ab24	\N	\N
8116be3a-1888-4724-bf9f-e6760be424f6	3.0000	SUCCESS	\N	\N	2026-11-03 03:53:03.146413+05:30	2026-11-03 03:53:03.146413+05:30	ENT_hh_4wt_c_P36d5uPCRFhT	P2P_TRANSFER	9b6e9da5-e0db-41e6-9884-6ba1c2ecc28f	a17b8137-fb14-4cda-a701-aad96cd1ed49	Desire Musarafu	Testing test	GHS	GHS	+233123456780_GHS@zentrapay	Wallet transfer	musa@gmail.com	+233123456789	test@gmail.com	+233123456780	ZP_20261102222303_XVX16	\N	\N	3.0000	\N	\N	0.0000	0	legacy:8116be3a-1888-4724-bf9f-e6760be424f6	\N	\N
6f00c452-c1f7-492f-963d-310f4bf9b55f	250.0800	FAILED	\N	We could not confirm this account. Please check the account number and the bank.	2026-11-03 05:43:41.592871+05:30	2026-11-03 05:43:41.59387+05:30	ENT_vnsxSCIRZEgrIasJYof6R	CASH_OUT_BANK	9b6e9da5-e0db-41e6-9884-6ba1c2ecc28f	\N	Desire Musarafu	Desmond	GHS	KES	******0032	rent	musa@gmail.com	+233123456789	\N	\N	FAIL-fd289b39-24b0-4651-bdca-fafc3e3b3dd7	\N	\N	250.0800	\N	\N	0.0000	0	legacy:6f00c452-c1f7-492f-963d-310f4bf9b55f	\N	\N
68d50c08-20e6-42b7-a5cc-1969d06677f9	25.0000	FAILED	\N	We could not confirm this account. Please check the account number and the bank.	2026-11-04 12:25:48.318459+05:30	2026-11-04 12:25:48.318459+05:30	ENT_rwUk3-g3kU28glUZ_8OVC	CASH_OUT_BANK	a17b8137-fb14-4cda-a701-aad96cd1ed49	\N	Testing test	Paster	GHS	KES	******0032	rebt	test@gmail.com	+233123456780	\N	\N	FAIL-e4a76f79-021f-42ea-a8f1-748dd0e1119b	\N	\N	25.0000	\N	\N	0.0000	0	legacy:68d50c08-20e6-42b7-a5cc-1969d06677f9	\N	\N
c4cf7a1d-668b-4f14-8186-86a6d599543c	10.0000	SUCCESS	\N	\N	2026-11-04 12:36:30.972628+05:30	2026-11-04 12:36:30.972628+05:30	ENT_-Lgd7Wod1BUJQnA7MTa86	SAVINGS_DEPOSIT	a17b8137-fb14-4cda-a701-aad96cd1ed49	\N	Testing test	Goal: Rent fund	GHS	GHS	93dc40ea-064e-4b9a-8e0c-c2e7c3c0d70f	Saved to goal: Rent fund	test@gmail.com	+233123456780	\N	\N	SAV-f84cefea-07f4-4966-805d-8513da257ad7	\N	\N	10.0000	\N	\N	0.0000	0	legacy:c4cf7a1d-668b-4f14-8186-86a6d599543c	\N	\N
f2fec339-cf8f-42b5-acdf-4674775225d3	2.3000	FAILED	\N	Invalid PIN	2026-11-04 12:46:25.539617+05:30	2026-11-04 12:46:25.539617+05:30	ENT_wrOkvv_PgbRzGr7NAAUjd	P2P_TRANSFER	a17b8137-fb14-4cda-a701-aad96cd1ed49	9b6e9da5-e0db-41e6-9884-6ba1c2ecc28f	Testing test	Desire Musarafu	GHS	GHS		Wallet transfer	test@gmail.com	+233123456780	musa@gmail.com	+233123456789	ZP_20261104071627_2TTUK	\N	\N	2.3000	\N	\N	0.0000	0	legacy:f2fec339-cf8f-42b5-acdf-4674775225d3	\N	\N
13712fbd-638e-4e74-beba-91b864be6761	2.3000	SUCCESS	\N	\N	2026-11-04 12:46:37.625322+05:30	2026-11-04 12:46:37.625322+05:30	ENT_yVgRKUz_hzHveav5U1A-f	P2P_TRANSFER	a17b8137-fb14-4cda-a701-aad96cd1ed49	9b6e9da5-e0db-41e6-9884-6ba1c2ecc28f	Testing test	Desire Musarafu	GHS	GHS	+233123456789_GHS@zentrapay	Wallet transfer	test@gmail.com	+233123456780	musa@gmail.com	+233123456789	ZP_20261104071639_TWE0P	\N	\N	2.3000	\N	\N	0.0000	0	legacy:13712fbd-638e-4e74-beba-91b864be6761	\N	\N
ed42da8b-e728-4735-abb0-d28467be0887	2.2000	SUCCESS	\N	\N	2026-11-04 12:47:29.276766+05:30	2026-11-04 12:47:29.276766+05:30	ENT_Vj2VPrSZzSgmE4hJZ5wpd	P2P_TRANSFER	a17b8137-fb14-4cda-a701-aad96cd1ed49	9b6e9da5-e0db-41e6-9884-6ba1c2ecc28f	Testing test	Desire Musarafu	GHS	GHS	+233123456789_GHS@zentrapay	Wallet transfer	test@gmail.com	+233123456780	musa@gmail.com	+233123456789	ZP_20261104071731_SN2LS	\N	\N	2.2000	\N	\N	0.0000	0	legacy:ed42da8b-e728-4735-abb0-d28467be0887	\N	\N
6daca7d1-7080-4624-92dd-61a9e748c536	12.0000	SUCCESS	\N	\N	2026-11-04 14:36:55.212305+05:30	2026-11-04 14:36:55.212305+05:30	ENT_IdTkMwPhSbDxNw-BJTMbk	SAVINGS_DEPOSIT	a17b8137-fb14-4cda-a701-aad96cd1ed49	\N	Testing test	Goal: Rent fund	GHS	GHS	93dc40ea-064e-4b9a-8e0c-c2e7c3c0d70f	Saved to goal: Rent fund	test@gmail.com	+233123456780	\N	\N	SAV-27e11018-aaf7-47f6-aac6-750bc510c0c4	\N	\N	12.0000	\N	\N	0.0000	0	legacy:6daca7d1-7080-4624-92dd-61a9e748c536	\N	\N
0a4835aa-73b0-4eba-b36f-6dc2a856fa8b	22.0000	SUCCESS	\N	\N	2026-11-04 14:37:14.03679+05:30	2026-11-04 14:37:14.03679+05:30	ENT_UmNL6UuKNhGj56Z0fK1op	SAVINGS_WITHDRAWAL	\N	a17b8137-fb14-4cda-a701-aad96cd1ed49	Goal: Rent fund	Testing test	GHS	GHS	93dc40ea-064e-4b9a-8e0c-c2e7c3c0d70f	Withdrawn from goal: Rent fund	\N	\N	test@gmail.com	+233123456780	SAV-66e7e354-04cc-4153-8b16-e0edeef692b9	\N	\N	22.0000	\N	\N	0.0000	0	legacy:0a4835aa-73b0-4eba-b36f-6dc2a856fa8b	\N	\N
b1cb3ba9-e55f-44e0-862d-d954958d91ad	15.3200	SUCCESS	\N	\N	2026-11-04 14:37:55.463054+05:30	2026-11-04 14:37:55.463054+05:30	ENT_tHBLD28edEpyDRkXyZLMq	SAVINGS_DEPOSIT	a17b8137-fb14-4cda-a701-aad96cd1ed49	\N	Testing test	Goal: testing	GHS	GHS	4f4efe2e-3e8e-4c69-8f44-90ed63206989	Saved to goal: testing	test@gmail.com	+233123456780	\N	\N	SAV-fef250ac-b51e-4494-9533-75cac32ea4e1	\N	\N	15.3200	\N	\N	0.0000	0	legacy:b1cb3ba9-e55f-44e0-862d-d954958d91ad	\N	\N
e11a1967-cf5e-4940-8ca5-e4ef074dff1e	500.0000	FAILED	\N	Limit exceeded. Update your KYC level from tier level 1 in profile settings to continue. Your current KYC level is 1 (Low)	2026-11-07 14:29:43.903532+05:30	2026-11-07 14:29:43.903532+05:30	ENT_w1JDCdSSiUbQOYfNCG0AM	P2P_TRANSFER	45dae0dc-4321-4f5d-900e-3126023488ae	9b6e9da5-e0db-41e6-9884-6ba1c2ecc28f	Evans Ackaah	Desire Musarafu	GHS	GHS	+233123456789_GHS@zentrapay	Wallet transfer	ackaahevans1@gmail.com	+233547133073	musa@gmail.com	+233123456789	ZP_20261107085942_YQXBS	\N	\N	500.0000	\N	\N	0.0000	0	legacy:e11a1967-cf5e-4940-8ca5-e4ef074dff1e	\N	\N
f429d8b0-eea2-442c-bd5d-2fa03035d3db	10.0000	SUCCESS	\N	\N	2026-11-07 14:30:54.135528+05:30	2026-11-07 14:30:54.135528+05:30	ENT_LorrSqDSrl03PeWLvb5ch	P2P_TRANSFER	45dae0dc-4321-4f5d-900e-3126023488ae	9b6e9da5-e0db-41e6-9884-6ba1c2ecc28f	Evans Ackaah	Desire Musarafu	GHS	GHS	+233123456789_GHS@zentrapay	Wallet transfer	ackaahevans1@gmail.com	+233547133073	musa@gmail.com	+233123456789	ZP_20261107090053_FZDDV	\N	\N	10.0000	\N	\N	0.0000	0	legacy:f429d8b0-eea2-442c-bd5d-2fa03035d3db	\N	\N
68e620da-27da-4152-b038-684861d120d8	1.0000	FAILED	\N	Insufficient balance. Please top up your GHS account first	2026-11-07 21:55:34.300973+05:30	2026-11-07 21:55:34.301975+05:30	ENT__E2TzL-kXiJovqGdupmaP	CASH_OUT_MOMO	ad1e48fb-2bfd-4e85-9144-ea5afe05d4d7	\N	Gateway Tester	MTN	GHS	GHS	******4987	probe	gateway.tester.claude@example.com	+233245550199	\N	\N	probe-1794068733-m	\N	\N	1.0000	\N	\N	0.0000	0	legacy:68e620da-27da-4152-b038-684861d120d8	\N	\N
49af742e-df1a-455e-adbe-ee4768ff5eab	1.0000	FAILED	\N	Insufficient balance. Please top up your GHS account first	2026-11-07 21:55:34.699085+05:30	2026-11-07 21:55:34.699085+05:30	ENT_RR3GG_KQrFsD713sPt0Xz	CASH_OUT_BANK	ad1e48fb-2bfd-4e85-9144-ea5afe05d4d7	\N	Gateway Tester	Probe	GHS	GHS	******6789	probe	gateway.tester.claude@example.com	+233245550199	\N	\N	FAIL-ea78262b-1fc5-432a-9c28-ff72401d5093	\N	\N	1.0000	\N	\N	0.0000	0	legacy:49af742e-df1a-455e-adbe-ee4768ff5eab	\N	\N
77df3f93-6c4a-4722-b05b-4e1f4012308b	22.3000	FAILED	\N	Limit exceeded. Update your KYC level from tier level 1 in profile settings to continue. Your current KYC level is 1 (Low)	2026-11-15 19:50:21.605141+05:30	2026-11-15 19:50:21.605141+05:30	ENT_O1-9MaAyCZYzGv1C-x9-H	P2P_TRANSFER	9b6e9da5-e0db-41e6-9884-6ba1c2ecc28f	a17b8137-fb14-4cda-a701-aad96cd1ed49	Desire Musarafu	Testing test	GHS	GHS	+233123456780_GHS@zentrapay	Wallet transfer	musa@gmail.com	+233123456789	test@gmail.com	+233123456780	ZP_20261115142020_RA043	\N	\N	22.3000	\N	\N	0.0000	0	legacy:77df3f93-6c4a-4722-b05b-4e1f4012308b	\N	\N
23908c82-1b60-49f3-ad5d-8db972575677	10.0000	SUCCESS	\N	\N	2026-11-15 19:50:35.124143+05:30	2026-11-15 19:50:35.124143+05:30	ENT_-zb3c5rnxT8XQOzE3T-S9	P2P_TRANSFER	9b6e9da5-e0db-41e6-9884-6ba1c2ecc28f	a17b8137-fb14-4cda-a701-aad96cd1ed49	Desire Musarafu	Testing test	GHS	GHS	+233123456780_GHS@zentrapay	Wallet transfer	musa@gmail.com	+233123456789	test@gmail.com	+233123456780	ZP_20261115142035_THJM6	\N	\N	10.0000	\N	\N	0.0000	0	legacy:23908c82-1b60-49f3-ad5d-8db972575677	\N	\N
9c3451db-dafc-41e4-af1b-f94ebc5cae32	2.3000	FAILED	\N	Flutterwave rejected the request: Beneficiary already added to your account	2026-11-04 04:51:17.026169+05:30	2026-11-04 04:51:18.16117+05:30	ENT_liZrEWAeGhi2oC58hl7ek	CASH_OUT_BANK	a17b8137-fb14-4cda-a701-aad96cd1ed49	\N	Testing test	Pastor Bright	GHS	GHS	******0032	Wallet transfer	test@gmail.com	+233123456780	\N	\N	ZP_20261103232113_PEHYB	zp-9c3451db-dafc-41e4-af1b-f94ebc5cae32	70000000-0000-0000-0000-000000000001	2.3000	\N	\N	0.0000	0	legacy:9c3451db-dafc-41e4-af1b-f94ebc5cae32	PAYSTACK	\N
\.


--
-- TOC entry 5830 (class 0 OID 126072)
-- Dependencies: 252
-- Data for Name: transfer_recipients; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.transfer_recipients (recipient_id, user_id, recipient_name, destination_type, account_identifier, provider_code, provider_name, country_code, currency_code, created_at, updated_at) FROM stdin;
\.


--
-- TOC entry 5843 (class 0 OID 126403)
-- Dependencies: 265
-- Data for Name: tutorials; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.tutorials (id, title, type, description, video_url, thumbnail_url, duration_seconds, is_active, created_at, updated_at) FROM stdin;
1	Budgeting Basics: The 50/30/20 Rule	BUDGETING	Split every paycheck into needs, wants and savings with the classic 50/30/20 rule — with a GHS example budget you can copy.	https://videos.zentrapay.app/tutorials/budgeting-50-30-20.mp4	https://images.zentrapay.app/tutorials/budgeting-50-30-20.png	240	t	2026-10-23 14:22:17.143393	2026-10-23 14:22:17.143393
2	Start Your Emergency Fund	SAVING	Why three months of expenses matters, and how GHS 10 a day gets you to your first GHS 1,000 cushion.	https://videos.zentrapay.app/tutorials/emergency-fund.mp4	https://images.zentrapay.app/tutorials/emergency-fund.png	180	t	2026-10-23 14:22:17.143393	2026-10-23 14:22:17.143393
3	Investing 101: Risk vs Return	INVESTING	Stocks, bonds, treasury bills and money-market funds explained in plain language — plus how risk grows with return.	https://videos.zentrapay.app/tutorials/investing-101.mp4	https://images.zentrapay.app/tutorials/investing-101.png	300	t	2026-10-23 14:22:17.143393	2026-10-23 14:22:17.143393
4	Kill Bad Debt First	DEBT_MANAGEMENT	The avalanche vs snowball payoff methods, and a worked example clearing a GHS 2,000 balance.	https://videos.zentrapay.app/tutorials/debt-payoff.mp4	https://images.zentrapay.app/tutorials/debt-payoff.png	210	t	2026-10-23 14:22:17.143393	2026-10-23 14:22:17.143393
5	Plan Your Money Year	FINANCIAL_PLANNING	Set one-year money goals, automate transfers on payday, and review quarterly — a complete annual planning walkthrough.	https://videos.zentrapay.app/tutorials/money-plan-year.mp4	https://images.zentrapay.app/tutorials/money-plan-year.png	260	t	2026-10-23 14:22:17.143393	2026-10-23 14:22:17.143393
6	Grow With ZentaPay: App Tour	GENERAL	A two-minute tour of wallets, transfers, challenges and rewards inside the ZentaPay app.	https://videos.zentrapay.app/tutorials/app-tour.mp4	https://images.zentrapay.app/tutorials/app-tour.png	120	t	2026-10-23 14:22:17.143393	2026-10-23 14:22:17.143393
\.


--
-- TOC entry 5824 (class 0 OID 125967)
-- Dependencies: 246
-- Data for Name: user_bank; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.user_bank (id, user_id, balance, bank_id, last_digits, connection_status, connection_id, linked_at, updated_at, is_primary, link_label, provider, provider_account_id, institution_id, institution_name, account_type, currency_code, country_code, balance_synced_at) FROM stdin;
\.


--
-- TOC entry 5820 (class 0 OID 125793)
-- Dependencies: 242
-- Data for Name: user_bill_providers; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.user_bill_providers (id, user_id, provider_id, account_reference, linked_at, updated_at, active, label, currency_code, customer_name) FROM stdin;
\.


--
-- TOC entry 5834 (class 0 OID 126158)
-- Dependencies: 256
-- Data for Name: user_budgets; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.user_budgets (user_id, limit_amount, currency_code, created_at, updated_at, id, period, version) FROM stdin;
\.


--
-- TOC entry 5815 (class 0 OID 125672)
-- Dependencies: 237
-- Data for Name: user_cards; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.user_cards (id, user_id, card_id, wallet_id, last4, balance, exp_month, exp_year, nfc_enabled, qr_enabled, status, issued_at, updated_at, currency_code, provider_id, account_id, billing_country, is_default, last_used_at, provider, brand, signature, token_encrypted, name, type) FROM stdin;
\.


--
-- TOC entry 5838 (class 0 OID 126325)
-- Dependencies: 260
-- Data for Name: user_challenges; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.user_challenges (id, user_id, challenge_id, status, current_amount, target_amount, started_at, ends_at, completed_at, created_at, updated_at) FROM stdin;
7f6ccbc2-2819-4da2-a812-85d90815a179	11111111-1111-1111-1111-111111111111	11111111-1111-1111-1111-111111111111	IN_PROGRESS	20.0000	100.0000	2026-10-23 14:22:17.753589	2026-11-22 14:22:17.753589	\N	2026-11-29 13:37:26.327096	2026-11-29 13:37:26.327096
8bbc83f0-4c3f-41d6-be4c-5b6f35337e89	22222222-2222-2222-2222-222222222222	11111111-1111-1111-1111-111111111111	IN_PROGRESS	20.0000	100.0000	2026-10-23 14:22:17.753589	2026-11-22 14:22:17.753589	\N	2026-11-29 13:37:26.327096	2026-11-29 13:37:26.327096
fe233a50-49be-431b-b699-244c11fc3fee	33333333-3333-3333-3333-333333333333	11111111-1111-1111-1111-111111111111	IN_PROGRESS	20.0000	100.0000	2026-10-23 14:22:17.753589	2026-11-22 14:22:17.753589	\N	2026-11-29 13:37:26.327096	2026-11-29 13:37:26.327096
4e8d9469-939d-4c18-9705-d1ed458c46cc	55555555-5555-5555-5555-555555555555	11111111-1111-1111-1111-111111111111	IN_PROGRESS	20.0000	100.0000	2026-10-23 14:22:17.753589	2026-11-22 14:22:17.753589	\N	2026-11-29 13:37:26.327096	2026-11-29 13:37:26.327096
50fa8a37-fdaf-4469-b7e8-59e50b2a0132	44444444-4444-4444-4444-444444444444	11111111-1111-1111-1111-111111111111	IN_PROGRESS	20.0000	100.0000	2026-10-23 14:22:17.753589	2026-11-22 14:22:17.753589	\N	2026-11-29 13:37:26.327096	2026-11-29 13:37:26.327096
\.


--
-- TOC entry 5808 (class 0 OID 125513)
-- Dependencies: 230
-- Data for Name: user_consents; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.user_consents (id, user_id, document_id, ip_address, accepted_at, device_info) FROM stdin;
\.


--
-- TOC entry 5841 (class 0 OID 126371)
-- Dependencies: 263
-- Data for Name: user_gamification_settings; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.user_gamification_settings (user_id, challenges_enabled, created_at, updated_at, id) FROM stdin;
\.


--
-- TOC entry 5863 (class 0 OID 164037)
-- Dependencies: 285
-- Data for Name: user_identity_verifications; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.user_identity_verifications (id, user_id, country_code, identity_type_key, identity_number_encrypted, masked_identity_number, verification_status, provider_reference, rejection_reason, front_image_url, back_image_url, selfie_image_url, issue_date, expiry_date, verified_at, created_at, updated_at) FROM stdin;
\.


--
-- TOC entry 5864 (class 0 OID 164061)
-- Dependencies: 286
-- Data for Name: user_kyc_documents; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.user_kyc_documents (id, user_id, verification_id, document_type, document_number, document_issuing_country, document_expiration_date, kyc_status, front_image_url, back_image_url, selfie_image_url, verification_status, rejection_reason, kyc_reviewed_at, kyc_reviewed_by, kyc_review_note, version, submitted_at, updated_at) FROM stdin;
94aad0c8-b7d1-428e-99e6-cddf4291dd4e	ad1e48fb-2bfd-4e85-9144-ea5afe05d4d7	\N	NATIONAL_ID	GHA-123456789-0	GH	\N	SUBMITTED	https://img.example.test/passport_scan_id-front.png	https://img.example.test/passport_scan_id-back.png	https://img.example.test/passport_scan_selfie.png	SUBMITTED	\N	2026-11-07 22:04:48.979191	e21861bf-fb47-4af2-9950-200b0594b56c	\N	0	2026-11-07 22:05:15.427858	2026-11-07 22:05:15.428857
\.


--
-- TOC entry 5806 (class 0 OID 125481)
-- Dependencies: 228
-- Data for Name: user_profiles; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.user_profiles (user_id, date_of_birth, identity_document_type, identity_document_number, identity_document_issuing_country_code, address_1, address_2, city_name, state_or_region, postal_code, occupation_title, anti_money_laundering_status, politically_exposed_person, created_at, updated_at, nationality_country_code, identity_document_expiration_date, kyc_status, id_document_front_path, id_document_back_path, selfie_path, id_document_front_image_url, id_document_back_image_url, selfie_image_url, risk_score_level, kyc_submitted_at, kyc_reviewed_at, kyc_reviewed_by, kyc_review_note, country_code) FROM stdin;
ad1e48fb-2bfd-4e85-9144-ea5afe05d4d7	1995-04-12	NATIONAL_ID	GHA-123456789-0	GH	12 Test Street	\N	Accra	Greater Accra	\N	Engineer	IN_REVIEW	f	2026-11-07 22:04:43.423359+05:30	2026-11-07 22:05:15.428857+05:30	GH	\N	submitted	\N	\N	\N	https://img.example.test/passport_scan_id-front.png	https://img.example.test/passport_scan_id-back.png	https://img.example.test/passport_scan_selfie.png	\N	2026-11-07 22:05:15.427858+05:30	2026-11-07 22:04:48.979191+05:30	e21861bf-fb47-4af2-9950-200b0594b56c	\N	GH
\.


--
-- TOC entry 5842 (class 0 OID 126383)
-- Dependencies: 264
-- Data for Name: user_savings; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.user_savings (saving_id, user_id, currency_code, amount, source, reference_id, note, created_at, updated_at) FROM stdin;
5a6497a8-c022-4040-bcc3-e7b339adf375	11111111-1111-1111-1111-111111111111	GHS	300.0000	DEPOSIT	\N	Seeded savings	2026-10-23 14:22:17.767688	2026-10-23 14:22:17.767688
8d7a59e2-efdc-4d57-bc7f-93fce1a923df	22222222-2222-2222-2222-222222222222	GHS	300.0000	DEPOSIT	\N	Seeded savings	2026-10-23 14:22:17.767688	2026-10-23 14:22:17.767688
579095e9-5133-4ba8-89fe-b63543c6c5a7	33333333-3333-3333-3333-333333333333	ZAR	300.0000	DEPOSIT	\N	Seeded savings	2026-10-23 14:22:17.767688	2026-10-23 14:22:17.767688
5a6ede92-05d2-436b-b26f-cc003f1a320f	44444444-4444-4444-4444-444444444444	NGN	300.0000	DEPOSIT	\N	Seeded savings	2026-10-23 14:22:17.767688	2026-10-23 14:22:17.767688
58087406-4c92-42d4-9ed7-95812e661f3d	55555555-5555-5555-5555-555555555555	KES	300.0000	DEPOSIT	\N	Seeded savings	2026-10-23 14:22:17.767688	2026-10-23 14:22:17.767688
32ba47b8-5f38-4681-9e6f-2a7dfcd5ebaf	a17b8137-fb14-4cda-a701-aad96cd1ed49	GHS	10.0000	MILESTONE	93dc40ea-064e-4b9a-8e0c-c2e7c3c0d70f	Goal: Rent fund	2026-11-04 12:36:30.998608	2026-11-04 12:36:30.998608
aecddec2-5e1a-46d6-9d8f-cf517b51634a	a17b8137-fb14-4cda-a701-aad96cd1ed49	GHS	12.0000	MILESTONE	93dc40ea-064e-4b9a-8e0c-c2e7c3c0d70f	Goal: Rent fund	2026-11-04 14:36:55.253306	2026-11-04 14:36:55.253306
a39b4a13-4349-46c2-abd5-c23cc126f719	a17b8137-fb14-4cda-a701-aad96cd1ed49	GHS	-22.0000	MILESTONE	93dc40ea-064e-4b9a-8e0c-c2e7c3c0d70f	Withdrawn from goal: Rent fund	2026-11-04 14:37:14.046792	2026-11-04 14:37:14.046792
6e82a749-f225-4d8d-b6bd-b4cb26301c7f	a17b8137-fb14-4cda-a701-aad96cd1ed49	GHS	15.3200	MILESTONE	4f4efe2e-3e8e-4c69-8f44-90ed63206989	Goal: testing	2026-11-04 14:37:55.472056	2026-11-04 14:37:55.472056
\.


--
-- TOC entry 5858 (class 0 OID 128529)
-- Dependencies: 280
-- Data for Name: user_services; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.user_services (id, created_at, provider_id, service_kind, user_id) FROM stdin;
\.


--
-- TOC entry 5805 (class 0 OID 125450)
-- Dependencies: 227
-- Data for Name: users; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.users (id, first_name, last_name, email, phone_number, country_code, password_hash, transaction_pin_hash, user_type, status, kyc_tier, created_at, updated_at, version) FROM stdin;
9b6e9da5-e0db-41e6-9884-6ba1c2ecc28f	Desire	Musarafu	musa@gmail.com	+233123456789	GH	$2a$10$XRvlW5Drixaj9cRxrL2i2Obba9GOaoCltbzv7UK9fyYCtoN1yEPP.	$2a$10$UFN9JSJ85UXol/KRwUcQX.NTcpZK7wdrpghHT/1B1rf.MZoI1tWbW	APP_USER	ACTIVE	1	2026-10-28 20:54:24.175547+05:30	2026-10-28 20:54:24.175547+05:30	0
a17b8137-fb14-4cda-a701-aad96cd1ed49	Testing	test	test@gmail.com	+233123456780	GH	$2a$10$8kNJbl5c33.S.uNMVrUjN.tcvDP5xrWqf2jw0JX1BFql/MnRXNaly	$2a$10$b1JKOtNs27cQvm7hij.Mnu6DME8WoYmCQh7JfgGyceDq8mgHmJ/dS	APP_USER	ACTIVE	1	2026-10-28 21:14:49.225859+05:30	2026-11-04 12:44:08.436419+05:30	0
dfd680b2-84b1-4f4b-9efb-227d9a5b1f33	Hero	test	hero@gmail.com	+233123456700	GH	$2a$10$LjhHPFD2a9P9R6cqRZ490.l7o60Bw3P/b2iwzk053ex5cSFhlBk5.	$2a$10$EBDUDKqpzIdBtfA6w.DFFOpzpPHCagZ/iXLscI7BIZ3wlHn7o0gZO	APP_USER	ACTIVE	1	2026-11-04 17:54:03.390308+05:30	2026-11-04 17:54:03.390308+05:30	0
45dae0dc-4321-4f5d-900e-3126023488ae	Evans	Ackaah	ackaahevans1@gmail.com	+233547133073	GH	$2a$10$/Aca3NmO/HbwMOe4krqw6unOldFuoPN6Gogtu4881b8dQj2mVQ6p.	$2a$10$RCmpUNhFZnd1rmsgJd2MZu01kXim9OCRcq.7Jdv3jjCqfE5uauzPu	APP_USER	ACTIVE	1	2026-11-07 14:19:58.319813+05:30	2026-11-07 14:19:58.319813+05:30	0
ad1e48fb-2bfd-4e85-9144-ea5afe05d4d7	Gateway	Tester	gateway.tester.claude@example.com	+233245550199	GH	$2a$10$swS4jve5pTxaXzZFwxsfTeoC.dYT8tZWdC9QEcoc/fjR5.WWCOJVK	$2a$10$jpp8uUnR5eZh6hvGNQtqduwthJx7XhXM1X5Z1Y3WPn7KSx8HqRkSy	APP_USER	ACTIVE	2	2026-11-07 21:50:11.155439+05:30	2026-11-07 22:04:49.088714+05:30	0
e21861bf-fb47-4af2-9950-200b0594b56c	Kyc	Officer	kyc.officer.claude@example.com	+233245550188	GH	$2a$10$cC2T5ofGn9AEOlb.JsQyI..s7VAXc9ISGA6NpP6eFZLVlkm1Ry89K	$2a$10$w3HGiLnN1bbJEPDuo1TdqudXrT/Cadt999LbhZDNZGYBJKK1sS1Xm	APP_USER	ACTIVE	1	2026-11-07 21:58:50.243875+05:30	2026-11-07 21:58:50.243875+05:30	0
\.


--
-- TOC entry 5811 (class 0 OID 125585)
-- Dependencies: 233
-- Data for Name: virtual_accounts; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.virtual_accounts (id, wallet_id, label, currency_code, zentag, balance, is_default, status, created_at, updated_at, user_id, account_type, phone_number, email, version) FROM stdin;
9fada7c9-3453-461b-8be5-df9675bf997b	ab0995e5-5636-470f-b004-d1befe499dd4	Testing	ZWL	+233123456789_ZWL@zentrapay	0.00	f	ACTIVE	2026-11-01 13:25:30.084123+05:30	2026-11-01 13:25:30.084123+05:30	9b6e9da5-e0db-41e6-9884-6ba1c2ecc28f	USER	+233123456789	musa@gmail.com	0
3e7d55ab-5a89-4dc9-bb41-1699c7abb813	ab0995e5-5636-470f-b004-d1befe499dd4	Default Account	GHS	+233123456789_GHS@zentrapay	416.75	t	ACTIVE	2026-10-28 20:54:24.191547+05:30	2026-10-28 20:54:24.191547+05:30	9b6e9da5-e0db-41e6-9884-6ba1c2ecc28f	USER	+233123456789	musa@gmail.com	0
098e5a5f-3995-4cbe-8066-c99737e3698f	3289e326-0d8e-46fd-a65c-1c508f6d237d	Default Account	GHS	+233123456780_GHS@zentrapay	477.93	t	ACTIVE	2026-10-28 21:14:49.246864+05:30	2026-10-28 21:14:49.246864+05:30	a17b8137-fb14-4cda-a701-aad96cd1ed49	USER	+233123456780	test@gmail.com	0
3d26c34e-24fe-4661-8e20-9603a8ecf238	92628c2f-6c26-4dbb-a465-e0faae2628e0	Default Account	GHS	+233123456700_GHS@zentrapay	0.00	t	ACTIVE	2026-11-04 17:54:03.459301+05:30	2026-11-04 17:54:03.459301+05:30	dfd680b2-84b1-4f4b-9efb-227d9a5b1f33	USER	+233123456700	hero@gmail.com	0
9a795180-38ed-4bc2-9ded-ec401011a3b2	8788422a-7726-489e-8449-33d8f875eaac	Default Account	GHS	+233547133073_GHS@zentrapay	1990.00	t	ACTIVE	2026-11-07 14:19:58.364815+05:30	2026-11-07 14:19:58.364815+05:30	45dae0dc-4321-4f5d-900e-3126023488ae	USER	+233547133073	ackaahevans1@gmail.com	0
b23091aa-54ca-444b-9ced-e68108377598	ed3302b2-1b79-4ae0-93b2-65104638b4f2	Default Account	GHS	+233245550199_GHS@zentrapay	0.00	t	ACTIVE	2026-11-07 21:50:11.223953+05:30	2026-11-07 21:50:11.223953+05:30	ad1e48fb-2bfd-4e85-9144-ea5afe05d4d7	USER	+233245550199	gateway.tester.claude@example.com	0
31bb4cc7-fcc8-4ebf-989f-87ad11391f31	a0d7a66b-7cc0-4562-b8c2-9f36f3e37c1e	Default Account	GHS	+233245550188_GHS@zentrapay	0.00	t	ACTIVE	2026-11-07 21:58:50.292876+05:30	2026-11-07 21:58:50.292876+05:30	e21861bf-fb47-4af2-9950-200b0594b56c	USER	+233245550188	kyc.officer.claude@example.com	0
\.


--
-- TOC entry 5851 (class 0 OID 126602)
-- Dependencies: 273
-- Data for Name: voice_ai_commands; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.voice_ai_commands (id, user_id, command_type, language, transcript, response_text, status, fraud_alert, fraud_reason, created_at, updated_at, intent, duration_ms, confidence) FROM stdin;
7526b607-c0d3-48d2-ac38-7a4d8719ff7e	a17b8137-fb14-4cda-a701-aad96cd1ed49	CHAT	en	Did I receive money today?	I have saved that. I can help with your balance, recent activity, sending money, bills and security. Try asking: What is my balance?	PROCESSED	f	\N	2026-11-04 04:09:45.046711+05:30	2026-11-04 04:09:45.047711+05:30	UNKNOWN	\N	\N
285b6461-afb1-4cc9-839c-af75b4c23169	a17b8137-fb14-4cda-a701-aad96cd1ed49	VOICE	en	what is my balance	Your balance is GHS 487.75.	PROCESSED	f	\N	2026-11-04 04:10:10.895759+05:30	2026-11-04 04:10:10.895759+05:30	BALANCE	7095	\N
083d0ea8-20b0-4bf4-afaf-aab79020dd3a	45dae0dc-4321-4f5d-900e-3126023488ae	CHAT	en	What is my balance?	Your balance is GHS 1990.00.	PROCESSED	f	\N	2026-11-07 14:35:53.24569+05:30	2026-11-07 14:35:53.246688+05:30	BALANCE	\N	\N
842c15a6-f3f2-48e2-bb19-97c1858eecb4	45dae0dc-4321-4f5d-900e-3126023488ae	CHAT	en	Show my recent transactions	Your latest transaction: you sent GHS 10.00 to Desire Musarafu, status success.	PROCESSED	f	\N	2026-11-07 14:36:10.815703+05:30	2026-11-07 14:36:10.815703+05:30	HISTORY	\N	\N
a5c13d91-ba8a-4573-a96f-dede0c3834be	9b6e9da5-e0db-41e6-9884-6ba1c2ecc28f	VOICE	en	what is my balance	Your balance is ZWL 0.00 and GHS 416.75.	PROCESSED	f	\N	2026-11-15 19:55:09.722146+05:30	2026-11-15 19:55:09.723142+05:30	BALANCE	7791	\N
\.


--
-- TOC entry 5810 (class 0 OID 125569)
-- Dependencies: 232
-- Data for Name: wallets; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.wallets (wallet_id, user_id, wallet_name, country_code, created_at, updated_at) FROM stdin;
ab0995e5-5636-470f-b004-d1befe499dd4	9b6e9da5-e0db-41e6-9884-6ba1c2ecc28f	Zentrapay_Wallet	GH	2026-10-28 20:54:24.182546+05:30	2026-10-28 20:54:24.182546+05:30
3289e326-0d8e-46fd-a65c-1c508f6d237d	a17b8137-fb14-4cda-a701-aad96cd1ed49	Zentrapay_Wallet	GH	2026-10-28 21:14:49.234862+05:30	2026-10-28 21:14:49.234862+05:30
92628c2f-6c26-4dbb-a465-e0faae2628e0	dfd680b2-84b1-4f4b-9efb-227d9a5b1f33	Zentrapay_Wallet	GH	2026-11-04 17:54:03.426302+05:30	2026-11-04 17:54:03.426302+05:30
8788422a-7726-489e-8449-33d8f875eaac	45dae0dc-4321-4f5d-900e-3126023488ae	Zentrapay_Wallet	GH	2026-11-07 14:19:58.347817+05:30	2026-11-07 14:19:58.347817+05:30
ed3302b2-1b79-4ae0-93b2-65104638b4f2	ad1e48fb-2bfd-4e85-9144-ea5afe05d4d7	Zentrapay_Wallet	GH	2026-11-07 21:50:11.213954+05:30	2026-11-07 21:50:11.213954+05:30
a0d7a66b-7cc0-4562-b8c2-9f36f3e37c1e	e21861bf-fb47-4af2-9950-200b0594b56c	Zentrapay_Wallet	GH	2026-11-07 21:58:50.284876+05:30	2026-11-07 21:58:50.284876+05:30
\.


--
-- TOC entry 5879 (class 0 OID 0)
-- Dependencies: 287
-- Name: supported_identity_types_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.supported_identity_types_id_seq', 1, false);


--
-- TOC entry 5578 (class 2606 OID 164033)
-- Name: accounts_limits accounts_limits_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.accounts_limits
    ADD CONSTRAINT accounts_limits_pkey PRIMARY KEY (id);


--
-- TOC entry 5370 (class 2606 OID 125606)
-- Name: virtual_accounts accounts_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.virtual_accounts
    ADD CONSTRAINT accounts_pkey PRIMARY KEY (id);


--
-- TOC entry 5440 (class 2606 OID 125964)
-- Name: banks banks_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.banks
    ADD CONSTRAINT banks_pkey PRIMARY KEY (id);


--
-- TOC entry 5417 (class 2606 OID 125789)
-- Name: bill_payments bill_payments_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.bill_payments
    ADD CONSTRAINT bill_payments_pkey PRIMARY KEY (id);


--
-- TOC entry 5419 (class 2606 OID 125791)
-- Name: bill_payments bill_payments_transaction_id_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.bill_payments
    ADD CONSTRAINT bill_payments_transaction_id_key UNIQUE (transaction_id);


--
-- TOC entry 5407 (class 2606 OID 125744)
-- Name: bill_providers bill_providers_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.bill_providers
    ADD CONSTRAINT bill_providers_pkey PRIMARY KEY (id);


--
-- TOC entry 5593 (class 2606 OID 164119)
-- Name: business_branches business_branches_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.business_branches
    ADD CONSTRAINT business_branches_pkey PRIMARY KEY (id);


--
-- TOC entry 5388 (class 2606 OID 125670)
-- Name: cards cards_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.cards
    ADD CONSTRAINT cards_pkey PRIMARY KEY (id);


--
-- TOC entry 5489 (class 2606 OID 126308)
-- Name: challenges challenges_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.challenges
    ADD CONSTRAINT challenges_pkey PRIMARY KEY (id);


--
-- TOC entry 5499 (class 2606 OID 126356)
-- Name: challenges_progress challenges_progress_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.challenges_progress
    ADD CONSTRAINT challenges_progress_pkey PRIMARY KEY (id);


--
-- TOC entry 5491 (class 2606 OID 126323)
-- Name: challenges_targets challenges_targets_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.challenges_targets
    ADD CONSTRAINT challenges_targets_pkey PRIMARY KEY (id);


--
-- TOC entry 5520 (class 2606 OID 126455)
-- Name: content_completions content_completions_content_id_user_id_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.content_completions
    ADD CONSTRAINT content_completions_content_id_user_id_key UNIQUE (content_id, user_id);


--
-- TOC entry 5522 (class 2606 OID 126457)
-- Name: content_completions content_completions_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.content_completions
    ADD CONSTRAINT content_completions_pkey PRIMARY KEY (completion_id);


--
-- TOC entry 5437 (class 2606 OID 125944)
-- Name: conversions conversions_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.conversions
    ADD CONSTRAINT conversions_pkey PRIMARY KEY (id);


--
-- TOC entry 5574 (class 2606 OID 163972)
-- Name: countries countries_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.countries
    ADD CONSTRAINT countries_pkey PRIMARY KEY (code);


--
-- TOC entry 5555 (class 2606 OID 126726)
-- Name: credential_reset_requests credential_reset_requests_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.credential_reset_requests
    ADD CONSTRAINT credential_reset_requests_pkey PRIMARY KEY (id);


--
-- TOC entry 5383 (class 2606 OID 125647)
-- Name: crypto_accounts crypto_accounts_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.crypto_accounts
    ADD CONSTRAINT crypto_accounts_pkey PRIMARY KEY (id);


--
-- TOC entry 5385 (class 2606 OID 125649)
-- Name: crypto_accounts crypto_accounts_wallet_address_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.crypto_accounts
    ADD CONSTRAINT crypto_accounts_wallet_address_key UNIQUE (address);


--
-- TOC entry 5380 (class 2606 OID 125626)
-- Name: crypto_wallets crypto_wallets_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.crypto_wallets
    ADD CONSTRAINT crypto_wallets_pkey PRIMARY KEY (wallet_id);


--
-- TOC entry 5576 (class 2606 OID 163986)
-- Name: currencies currencies_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.currencies
    ADD CONSTRAINT currencies_pkey PRIMARY KEY (code);


--
-- TOC entry 5501 (class 2606 OID 126367)
-- Name: declined_challenges declined_challenges_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.declined_challenges
    ADD CONSTRAINT declined_challenges_pkey PRIMARY KEY (id);


--
-- TOC entry 5503 (class 2606 OID 126369)
-- Name: declined_challenges declined_challenges_user_id_challenge_id_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.declined_challenges
    ADD CONSTRAINT declined_challenges_user_id_challenge_id_key UNIQUE (user_id, challenge_id);


--
-- TOC entry 5334 (class 2606 OID 126950)
-- Name: exchange_rates exchange_rates_base_currency_code_quote_currency_code_effec_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.exchange_rates
    ADD CONSTRAINT exchange_rates_base_currency_code_quote_currency_code_effec_key UNIQUE (base_currency_code, quote_currency_code, effective_at);


--
-- TOC entry 5336 (class 2606 OID 125418)
-- Name: exchange_rates exchange_rates_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.exchange_rates
    ADD CONSTRAINT exchange_rates_pkey PRIMARY KEY (id);


--
-- TOC entry 5518 (class 2606 OID 126442)
-- Name: financial_literacy_content financial_literacy_content_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.financial_literacy_content
    ADD CONSTRAINT financial_literacy_content_pkey PRIMARY KEY (content_id);


--
-- TOC entry 5323 (class 2606 OID 125336)
-- Name: flyway_schema_history flyway_schema_history_pk; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.flyway_schema_history
    ADD CONSTRAINT flyway_schema_history_pk PRIMARY KEY (installed_rank);


--
-- TOC entry 5538 (class 2606 OID 126600)
-- Name: alerts fraud_alerts_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.alerts
    ADD CONSTRAINT fraud_alerts_pkey PRIMARY KEY (id);


--
-- TOC entry 5558 (class 2606 OID 127880)
-- Name: funding_sources funding_sources_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.funding_sources
    ADD CONSTRAINT funding_sources_pkey PRIMARY KEY (source_id);


--
-- TOC entry 5595 (class 2606 OID 164278)
-- Name: fx_quotes fx_quotes_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.fx_quotes
    ADD CONSTRAINT fx_quotes_pkey PRIMARY KEY (id);


--
-- TOC entry 5330 (class 2606 OID 125373)
-- Name: gateway_countries gateway_countries_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.gateway_countries
    ADD CONSTRAINT gateway_countries_pkey PRIMARY KEY (country_code);


--
-- TOC entry 5461 (class 2606 OID 164190)
-- Name: gateway_customers gateway_customers_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.gateway_customers
    ADD CONSTRAINT gateway_customers_pkey PRIMARY KEY (id);


--
-- TOC entry 5326 (class 2606 OID 125350)
-- Name: gateway_providers gateway_providers_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.gateway_providers
    ADD CONSTRAINT gateway_providers_pkey PRIMARY KEY (provider_id);


--
-- TOC entry 5328 (class 2606 OID 125352)
-- Name: gateway_providers gateway_providers_provider_name_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.gateway_providers
    ADD CONSTRAINT gateway_providers_provider_name_key UNIQUE (provider_name);


--
-- TOC entry 5465 (class 2606 OID 164207)
-- Name: gateway_recipients gateway_recipients_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.gateway_recipients
    ADD CONSTRAINT gateway_recipients_pkey PRIMARY KEY (id);


--
-- TOC entry 5570 (class 2606 OID 163959)
-- Name: gateways gateways_code_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.gateways
    ADD CONSTRAINT gateways_code_key UNIQUE (code);


--
-- TOC entry 5572 (class 2606 OID 163957)
-- Name: gateways gateways_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.gateways
    ADD CONSTRAINT gateways_pkey PRIMARY KEY (id);


--
-- TOC entry 5532 (class 2606 OID 126505)
-- Name: investment_price_snapshots investment_price_snapshots_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.investment_price_snapshots
    ADD CONSTRAINT investment_price_snapshots_pkey PRIMARY KEY (id);


--
-- TOC entry 5529 (class 2606 OID 126493)
-- Name: investments investments_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.investments
    ADD CONSTRAINT investments_pkey PRIMARY KEY (id);


--
-- TOC entry 5551 (class 2606 OID 126662)
-- Name: ledger_entries ledger_entries_entry_id_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.ledger_entries
    ADD CONSTRAINT ledger_entries_entry_id_key UNIQUE (entry_id);


--
-- TOC entry 5553 (class 2606 OID 126664)
-- Name: ledger_entries ledger_entries_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.ledger_entries
    ADD CONSTRAINT ledger_entries_pkey PRIMARY KEY (id);


--
-- TOC entry 5341 (class 2606 OID 127010)
-- Name: documents legal_documents_file_url_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.documents
    ADD CONSTRAINT legal_documents_file_url_key UNIQUE (file_url);


--
-- TOC entry 5343 (class 2606 OID 125447)
-- Name: documents legal_documents_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.documents
    ADD CONSTRAINT legal_documents_pkey PRIMARY KEY (id);


--
-- TOC entry 5476 (class 2606 OID 126131)
-- Name: loan_repayments loan_repayments_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.loan_repayments
    ADD CONSTRAINT loan_repayments_pkey PRIMARY KEY (repayment_id);


--
-- TOC entry 5478 (class 2606 OID 126133)
-- Name: loan_repayments loan_repayments_transaction_id_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.loan_repayments
    ADD CONSTRAINT loan_repayments_transaction_id_key UNIQUE (transaction_id);


--
-- TOC entry 5473 (class 2606 OID 126117)
-- Name: loans loans_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.loans
    ADD CONSTRAINT loans_pkey PRIMARY KEY (id);


--
-- TOC entry 5363 (class 2606 OID 125537)
-- Name: login_history login_history_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.login_history
    ADD CONSTRAINT login_history_pkey PRIMARY KEY (id);


--
-- TOC entry 5357 (class 2606 OID 125512)
-- Name: merchant_profiles merchant_profiles_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.merchant_profiles
    ADD CONSTRAINT merchant_profiles_pkey PRIMARY KEY (id);


--
-- TOC entry 5459 (class 2606 OID 126035)
-- Name: momo_gateway_mappings momo_gateway_mappings_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.momo_gateway_mappings
    ADD CONSTRAINT momo_gateway_mappings_pkey PRIMARY KEY (id);


--
-- TOC entry 5454 (class 2606 OID 126019)
-- Name: momo_providers momo_providers_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.momo_providers
    ADD CONSTRAINT momo_providers_pkey PRIMARY KEY (id);


--
-- TOC entry 5546 (class 2606 OID 126644)
-- Name: notifications notifications_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.notifications
    ADD CONSTRAINT notifications_pkey PRIMARY KEY (id);


--
-- TOC entry 5449 (class 2606 OID 164168)
-- Name: payment_channels payment_channels_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.payment_channels
    ADD CONSTRAINT payment_channels_pkey PRIMARY KEY (id);


--
-- TOC entry 5516 (class 2606 OID 126422)
-- Name: tutorials pk_tutorials; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.tutorials
    ADD CONSTRAINT pk_tutorials PRIMARY KEY (id);


--
-- TOC entry 5512 (class 2606 OID 126400)
-- Name: user_savings pk_user_savings; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_savings
    ADD CONSTRAINT pk_user_savings PRIMARY KEY (saving_id);


--
-- TOC entry 5526 (class 2606 OID 126470)
-- Name: points_ledger points_ledger_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.points_ledger
    ADD CONSTRAINT points_ledger_pkey PRIMARY KEY (ledger_id);


--
-- TOC entry 5338 (class 2606 OID 125425)
-- Name: provider_categories provider_categories_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.provider_categories
    ADD CONSTRAINT provider_categories_pkey PRIMARY KEY (category_code);


--
-- TOC entry 5429 (class 2606 OID 125924)
-- Name: remittances remittances_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.remittances
    ADD CONSTRAINT remittances_pkey PRIMARY KEY (id);


--
-- TOC entry 5431 (class 2606 OID 125926)
-- Name: remittances remittances_reference_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.remittances
    ADD CONSTRAINT remittances_reference_key UNIQUE (reference);


--
-- TOC entry 5433 (class 2606 OID 125928)
-- Name: remittances remittances_transaction_id_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.remittances
    ADD CONSTRAINT remittances_transaction_id_key UNIQUE (transaction_id);


--
-- TOC entry 5487 (class 2606 OID 164312)
-- Name: rewards rewards_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.rewards
    ADD CONSTRAINT rewards_pkey PRIMARY KEY (id);


--
-- TOC entry 5565 (class 2606 OID 128123)
-- Name: saved_cards saved_cards_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.saved_cards
    ADD CONSTRAINT saved_cards_pkey PRIMARY KEY (id);


--
-- TOC entry 5481 (class 2606 OID 126156)
-- Name: savings_accounts savings_accounts_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.savings_accounts
    ADD CONSTRAINT savings_accounts_pkey PRIMARY KEY (savings_id);


--
-- TOC entry 5562 (class 2606 OID 127917)
-- Name: goals savings_goals_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.goals
    ADD CONSTRAINT savings_goals_pkey PRIMARY KEY (id);


--
-- TOC entry 5534 (class 2606 OID 126579)
-- Name: settings security_settings_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.settings
    ADD CONSTRAINT security_settings_pkey PRIMARY KEY (id);


--
-- TOC entry 5536 (class 2606 OID 126581)
-- Name: settings security_settings_user_id_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.settings
    ADD CONSTRAINT security_settings_user_id_key UNIQUE (user_id);


--
-- TOC entry 5413 (class 2606 OID 125767)
-- Name: service_providers service_providers_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.service_providers
    ADD CONSTRAINT service_providers_pkey PRIMARY KEY (id);


--
-- TOC entry 5415 (class 2606 OID 125769)
-- Name: service_providers service_providers_provider_code_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.service_providers
    ADD CONSTRAINT service_providers_provider_code_key UNIQUE (code);


--
-- TOC entry 5589 (class 2606 OID 164103)
-- Name: supported_identity_types supported_identity_types_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.supported_identity_types
    ADD CONSTRAINT supported_identity_types_pkey PRIMARY KEY (id);


--
-- TOC entry 5403 (class 2606 OID 125717)
-- Name: transactions transactions_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.transactions
    ADD CONSTRAINT transactions_pkey PRIMARY KEY (id);


--
-- TOC entry 5468 (class 2606 OID 126090)
-- Name: transfer_recipients transfer_recipients_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.transfer_recipients
    ADD CONSTRAINT transfer_recipients_pkey PRIMARY KEY (recipient_id);


--
-- TOC entry 5580 (class 2606 OID 164035)
-- Name: accounts_limits uk_accounts_limits_tier_currency; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.accounts_limits
    ADD CONSTRAINT uk_accounts_limits_tier_currency UNIQUE (kyc_tier, currency_code);


--
-- TOC entry 5422 (class 2606 OID 164255)
-- Name: bill_payments uk_bill_payments_idempotency_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.bill_payments
    ADD CONSTRAINT uk_bill_payments_idempotency_key UNIQUE (idempotency_key);


--
-- TOC entry 5345 (class 2606 OID 164128)
-- Name: documents uk_documents_doc_key_version; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.documents
    ADD CONSTRAINT uk_documents_doc_key_version UNIQUE (doc_key, version);


--
-- TOC entry 5463 (class 2606 OID 164192)
-- Name: gateway_customers uk_gateway_customers_user_gateway; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.gateway_customers
    ADD CONSTRAINT uk_gateway_customers_user_gateway UNIQUE (user_id, gateway);


--
-- TOC entry 5456 (class 2606 OID 164156)
-- Name: momo_providers uk_momo_providers_gateway_code_country; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.momo_providers
    ADD CONSTRAINT uk_momo_providers_gateway_code_country UNIQUE (gateway_id, code, country_code);


--
-- TOC entry 5451 (class 2606 OID 164170)
-- Name: payment_channels uk_payment_channels_gateway_code_country; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.payment_channels
    ADD CONSTRAINT uk_payment_channels_gateway_code_country UNIQUE (gateway, channel_code, country_code);


--
-- TOC entry 5435 (class 2606 OID 164258)
-- Name: remittances uk_remittances_sender_idempotency; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.remittances
    ADD CONSTRAINT uk_remittances_sender_idempotency UNIQUE (sender_id, idempotency_key);


--
-- TOC entry 5591 (class 2606 OID 164105)
-- Name: supported_identity_types uk_supported_id_types_country_currency_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.supported_identity_types
    ADD CONSTRAINT uk_supported_id_types_country_currency_key UNIQUE (country_code, currency_code, identity_type_key);


--
-- TOC entry 5405 (class 2606 OID 164235)
-- Name: transactions uk_transactions_idempotency_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.transactions
    ADD CONSTRAINT uk_transactions_idempotency_key UNIQUE (idempotency_key);


--
-- TOC entry 5424 (class 2606 OID 164215)
-- Name: user_bill_providers uk_user_bill_providers_user_provider_ref; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_bill_providers
    ADD CONSTRAINT uk_user_bill_providers_user_provider_ref UNIQUE (user_id, provider_id, account_reference);


--
-- TOC entry 5483 (class 2606 OID 164303)
-- Name: user_budgets uk_user_budgets_user_currency_period; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_budgets
    ADD CONSTRAINT uk_user_budgets_user_currency_period UNIQUE (user_id, currency_code, period);


--
-- TOC entry 5392 (class 2606 OID 164227)
-- Name: user_cards uk_user_cards_user_provider_signature; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_cards
    ADD CONSTRAINT uk_user_cards_user_provider_signature UNIQUE (user_id, provider, signature);


--
-- TOC entry 5506 (class 2606 OID 164326)
-- Name: user_gamification_settings uk_user_gamification_settings_user; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_gamification_settings
    ADD CONSTRAINT uk_user_gamification_settings_user UNIQUE (user_id);


--
-- TOC entry 5374 (class 2606 OID 164013)
-- Name: virtual_accounts uk_virtual_accounts_user_currency; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.virtual_accounts
    ADD CONSTRAINT uk_virtual_accounts_user_currency UNIQUE (user_id, currency_code);


--
-- TOC entry 5495 (class 2606 OID 126341)
-- Name: user_challenges unique_user_active_challenge; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_challenges
    ADD CONSTRAINT unique_user_active_challenge UNIQUE (user_id, challenge_id);


--
-- TOC entry 5376 (class 2606 OID 125608)
-- Name: virtual_accounts uq_accounts_wallet_currency; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.virtual_accounts
    ADD CONSTRAINT uq_accounts_wallet_currency UNIQUE (wallet_id, currency_code);


--
-- TOC entry 5378 (class 2606 OID 164000)
-- Name: virtual_accounts uq_accounts_zentag; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.virtual_accounts
    ADD CONSTRAINT uq_accounts_zentag UNIQUE (zentag);


--
-- TOC entry 5470 (class 2606 OID 126092)
-- Name: transfer_recipients uq_recipient_owner_destination; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.transfer_recipients
    ADD CONSTRAINT uq_recipient_owner_destination UNIQUE (user_id, destination_type, account_identifier);


--
-- TOC entry 5446 (class 2606 OID 125987)
-- Name: user_bank user_bank_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_bank
    ADD CONSTRAINT user_bank_pkey PRIMARY KEY (id);


--
-- TOC entry 5426 (class 2606 OID 125808)
-- Name: user_bill_providers user_bill_providers_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_bill_providers
    ADD CONSTRAINT user_bill_providers_pkey PRIMARY KEY (id);


--
-- TOC entry 5485 (class 2606 OID 164301)
-- Name: user_budgets user_budgets_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_budgets
    ADD CONSTRAINT user_budgets_pkey PRIMARY KEY (id);


--
-- TOC entry 5394 (class 2606 OID 125697)
-- Name: user_cards user_cards_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_cards
    ADD CONSTRAINT user_cards_pkey PRIMARY KEY (id);


--
-- TOC entry 5497 (class 2606 OID 126343)
-- Name: user_challenges user_challenges_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_challenges
    ADD CONSTRAINT user_challenges_pkey PRIMARY KEY (id);


--
-- TOC entry 5360 (class 2606 OID 125524)
-- Name: user_consents user_consents_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_consents
    ADD CONSTRAINT user_consents_pkey PRIMARY KEY (id);


--
-- TOC entry 5508 (class 2606 OID 164324)
-- Name: user_gamification_settings user_gamification_settings_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_gamification_settings
    ADD CONSTRAINT user_gamification_settings_pkey PRIMARY KEY (id);


--
-- TOC entry 5583 (class 2606 OID 164054)
-- Name: user_identity_verifications user_identity_verifications_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_identity_verifications
    ADD CONSTRAINT user_identity_verifications_pkey PRIMARY KEY (id);


--
-- TOC entry 5587 (class 2606 OID 164078)
-- Name: user_kyc_documents user_kyc_documents_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_kyc_documents
    ADD CONSTRAINT user_kyc_documents_pkey PRIMARY KEY (id);


--
-- TOC entry 5355 (class 2606 OID 125500)
-- Name: user_profiles user_profiles_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_profiles
    ADD CONSTRAINT user_profiles_pkey PRIMARY KEY (user_id);


--
-- TOC entry 5568 (class 2606 OID 128538)
-- Name: user_services user_services_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_services
    ADD CONSTRAINT user_services_pkey PRIMARY KEY (id);


--
-- TOC entry 5348 (class 2606 OID 125475)
-- Name: users users_email_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_email_key UNIQUE (email);


--
-- TOC entry 5350 (class 2606 OID 125477)
-- Name: users users_phone_number_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_phone_number_key UNIQUE (phone_number);


--
-- TOC entry 5352 (class 2606 OID 125479)
-- Name: users users_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_pkey PRIMARY KEY (id);


--
-- TOC entry 5543 (class 2606 OID 126624)
-- Name: voice_ai_commands voice_commands_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.voice_ai_commands
    ADD CONSTRAINT voice_commands_pkey PRIMARY KEY (id);


--
-- TOC entry 5366 (class 2606 OID 125581)
-- Name: wallets wallets_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.wallets
    ADD CONSTRAINT wallets_pkey PRIMARY KEY (wallet_id);


--
-- TOC entry 5368 (class 2606 OID 127247)
-- Name: wallets wallets_user_id_wallet_name_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.wallets
    ADD CONSTRAINT wallets_user_id_wallet_name_key UNIQUE (user_id, wallet_name);


--
-- TOC entry 5324 (class 1259 OID 125337)
-- Name: flyway_schema_history_s_idx; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX flyway_schema_history_s_idx ON public.flyway_schema_history USING btree (success);


--
-- TOC entry 5371 (class 1259 OID 125611)
-- Name: idx_accounts_wallet; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_accounts_wallet ON public.virtual_accounts USING btree (wallet_id);


--
-- TOC entry 5441 (class 1259 OID 126894)
-- Name: idx_banks_code_gateway_country; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_banks_code_gateway_country ON public.banks USING btree (code, gateway, country_code);


--
-- TOC entry 5420 (class 1259 OID 125792)
-- Name: idx_bill_payments_user; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_bill_payments_user ON public.bill_payments USING btree (user_id);


--
-- TOC entry 5408 (class 1259 OID 126906)
-- Name: idx_bill_providers_category; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_bill_providers_category ON public.bill_providers USING btree (category_code);


--
-- TOC entry 5409 (class 1259 OID 125746)
-- Name: idx_bill_providers_country; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_bill_providers_country ON public.bill_providers USING btree (country_code);


--
-- TOC entry 5389 (class 1259 OID 125671)
-- Name: idx_cards_active; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_cards_active ON public.cards USING btree (active);


--
-- TOC entry 5492 (class 1259 OID 126324)
-- Name: idx_challenge_targets_challenge; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_challenge_targets_challenge ON public.challenges_targets USING btree (challenge_id);


--
-- TOC entry 5523 (class 1259 OID 126458)
-- Name: idx_content_completions_user; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_content_completions_user ON public.content_completions USING btree (user_id);


--
-- TOC entry 5438 (class 1259 OID 125945)
-- Name: idx_conversions_user; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_conversions_user ON public.conversions USING btree (user_id, created_at DESC);


--
-- TOC entry 5556 (class 1259 OID 126732)
-- Name: idx_credential_reset_user; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_credential_reset_user ON public.credential_reset_requests USING btree (user_id, purpose, created_at DESC);


--
-- TOC entry 5386 (class 1259 OID 125650)
-- Name: idx_crypto_accounts_wallet; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_crypto_accounts_wallet ON public.crypto_accounts USING btree (wallet_id);


--
-- TOC entry 5381 (class 1259 OID 125627)
-- Name: idx_crypto_wallets_user; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_crypto_wallets_user ON public.crypto_wallets USING btree (user_id);


--
-- TOC entry 5504 (class 1259 OID 126370)
-- Name: idx_declined_challenges_user; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_declined_challenges_user ON public.declined_challenges USING btree (user_id);


--
-- TOC entry 5339 (class 1259 OID 164129)
-- Name: idx_documents_service_active; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_documents_service_active ON public.documents USING btree (service_code, is_active);


--
-- TOC entry 5539 (class 1259 OID 126601)
-- Name: idx_fraud_alerts_user; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_fraud_alerts_user ON public.alerts USING btree (user_id, created_at DESC);


--
-- TOC entry 5596 (class 1259 OID 164284)
-- Name: idx_fx_quotes_user; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_fx_quotes_user ON public.fx_quotes USING btree (user_id, created_at);


--
-- TOC entry 5331 (class 1259 OID 125374)
-- Name: idx_gateway_countries_active; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_gateway_countries_active ON public.gateway_countries USING btree (active);


--
-- TOC entry 5332 (class 1259 OID 128227)
-- Name: idx_gateway_countries_default_currency; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_gateway_countries_default_currency ON public.gateway_countries USING btree (default_currency);


--
-- TOC entry 5527 (class 1259 OID 126494)
-- Name: idx_investments_user; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_investments_user ON public.investments USING btree (user_id);


--
-- TOC entry 5547 (class 1259 OID 164236)
-- Name: idx_ledger_account_created; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_ledger_account_created ON public.ledger_entries USING btree (account_reference, created_at DESC);


--
-- TOC entry 5548 (class 1259 OID 126666)
-- Name: idx_ledger_entry_id_prefix; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_ledger_entry_id_prefix ON public.ledger_entries USING btree (entry_id varchar_pattern_ops);


--
-- TOC entry 5549 (class 1259 OID 126667)
-- Name: idx_ledger_transaction; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_ledger_transaction ON public.ledger_entries USING btree (transaction_id);


--
-- TOC entry 5474 (class 1259 OID 126134)
-- Name: idx_loan_repayments_loan; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_loan_repayments_loan ON public.loan_repayments USING btree (loan_id);


--
-- TOC entry 5471 (class 1259 OID 126118)
-- Name: idx_loans_user; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_loans_user ON public.loans USING btree (user_id);


--
-- TOC entry 5361 (class 1259 OID 125538)
-- Name: idx_login_history_user; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_login_history_user ON public.login_history USING btree (user_id, created_at DESC);


--
-- TOC entry 5457 (class 1259 OID 127020)
-- Name: idx_momo_gateway_mappings_provider; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_momo_gateway_mappings_provider ON public.momo_gateway_mappings USING btree (provider_id, gateway);


--
-- TOC entry 5452 (class 1259 OID 164147)
-- Name: idx_momo_providers_global_code; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_momo_providers_global_code ON public.momo_providers USING btree (code);


--
-- TOC entry 5544 (class 1259 OID 126645)
-- Name: idx_notifications_user_created; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_notifications_user_created ON public.notifications USING btree (user_id, created_at DESC);


--
-- TOC entry 5447 (class 1259 OID 127026)
-- Name: idx_payment_channels_country; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_payment_channels_country ON public.payment_channels USING btree (country_code);


--
-- TOC entry 5524 (class 1259 OID 126471)
-- Name: idx_points_ledger_user; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_points_ledger_user ON public.points_ledger USING btree (user_id, created_at DESC);


--
-- TOC entry 5530 (class 1259 OID 126506)
-- Name: idx_price_snapshots_investment; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_price_snapshots_investment ON public.investment_price_snapshots USING btree (investment_id, recorded_at DESC);


--
-- TOC entry 5427 (class 1259 OID 125929)
-- Name: idx_remittances_sender; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_remittances_sender ON public.remittances USING btree (sender_id, created_at DESC);


--
-- TOC entry 5563 (class 1259 OID 128184)
-- Name: idx_saved_cards_user; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_saved_cards_user ON public.saved_cards USING btree (user_id, status);


--
-- TOC entry 5559 (class 1259 OID 128523)
-- Name: idx_savings_goals_auto_due; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_savings_goals_auto_due ON public.goals USING btree (auto_next_run) WHERE auto_enabled;


--
-- TOC entry 5560 (class 1259 OID 128068)
-- Name: idx_savings_goals_user; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_savings_goals_user ON public.goals USING btree (user_id, created_at DESC);


--
-- TOC entry 5479 (class 1259 OID 126157)
-- Name: idx_savings_user; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_savings_user ON public.savings_accounts USING btree (user_id);


--
-- TOC entry 5410 (class 1259 OID 125770)
-- Name: idx_service_providers_category; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_service_providers_category ON public.service_providers USING btree (category_code);


--
-- TOC entry 5411 (class 1259 OID 127058)
-- Name: idx_service_providers_country; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_service_providers_country ON public.service_providers USING btree (country_code);


--
-- TOC entry 5395 (class 1259 OID 128524)
-- Name: idx_transactions_savings_activity; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_transactions_savings_activity ON public.transactions USING btree (created_at DESC) WHERE ((transaction_type)::text = ANY ((ARRAY['SAVINGS_DEPOSIT'::character varying, 'SAVINGS_WITHDRAWAL'::character varying])::text[]));


--
-- TOC entry 5466 (class 1259 OID 126093)
-- Name: idx_transfer_recipients_user; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_transfer_recipients_user ON public.transfer_recipients USING btree (user_id);


--
-- TOC entry 5513 (class 1259 OID 126423)
-- Name: idx_tutorials_active; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_tutorials_active ON public.tutorials USING btree (is_active);


--
-- TOC entry 5514 (class 1259 OID 127211)
-- Name: idx_tutorials_type; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_tutorials_type ON public.tutorials USING btree (type);


--
-- TOC entry 5396 (class 1259 OID 127091)
-- Name: idx_txn_external_ref; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_txn_external_ref ON public.transactions USING btree (external_reference_id);


--
-- TOC entry 5397 (class 1259 OID 127103)
-- Name: idx_txn_internal_ref; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX idx_txn_internal_ref ON public.transactions USING btree (internal_reference_id);


--
-- TOC entry 5398 (class 1259 OID 125720)
-- Name: idx_txn_open_status; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_txn_open_status ON public.transactions USING btree (status, updated_at) WHERE ((status)::text = ANY (ARRAY[('INITIATED'::character varying)::text, ('PENDING'::character varying)::text]));


--
-- TOC entry 5399 (class 1259 OID 125721)
-- Name: idx_txn_receiver_created; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_txn_receiver_created ON public.transactions USING btree (receiver_id, created_at DESC);


--
-- TOC entry 5400 (class 1259 OID 125722)
-- Name: idx_txn_sender_created; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_txn_sender_created ON public.transactions USING btree (sender_id, created_at DESC);


--
-- TOC entry 5401 (class 1259 OID 127249)
-- Name: idx_txn_status_created; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_txn_status_created ON public.transactions USING btree (status, created_at);


--
-- TOC entry 5442 (class 1259 OID 125988)
-- Name: idx_user_bank_user; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_user_bank_user ON public.user_bank USING btree (user_id);


--
-- TOC entry 5390 (class 1259 OID 125698)
-- Name: idx_user_cards_user; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_user_cards_user ON public.user_cards USING btree (user_id);


--
-- TOC entry 5493 (class 1259 OID 126344)
-- Name: idx_user_challenges_user_status; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_user_challenges_user_status ON public.user_challenges USING btree (user_id, status);


--
-- TOC entry 5358 (class 1259 OID 125525)
-- Name: idx_user_consents_user; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_user_consents_user ON public.user_consents USING btree (user_id);


--
-- TOC entry 5581 (class 1259 OID 164060)
-- Name: idx_user_id_verifications_user_status; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_user_id_verifications_user_status ON public.user_identity_verifications USING btree (user_id, verification_status);


--
-- TOC entry 5584 (class 1259 OID 164084)
-- Name: idx_user_kyc_documents_user_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_user_kyc_documents_user_id ON public.user_kyc_documents USING btree (user_id);


--
-- TOC entry 5585 (class 1259 OID 164085)
-- Name: idx_user_kyc_documents_user_status; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_user_kyc_documents_user_status ON public.user_kyc_documents USING btree (user_id, verification_status);


--
-- TOC entry 5353 (class 1259 OID 128545)
-- Name: idx_user_profiles_kyc_status; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_user_profiles_kyc_status ON public.user_profiles USING btree (kyc_status);


--
-- TOC entry 5509 (class 1259 OID 126401)
-- Name: idx_user_savings_user_created; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_user_savings_user_created ON public.user_savings USING btree (user_id, created_at DESC);


--
-- TOC entry 5510 (class 1259 OID 126402)
-- Name: idx_user_savings_user_currency; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_user_savings_user_currency ON public.user_savings USING btree (user_id, currency_code);


--
-- TOC entry 5566 (class 1259 OID 128540)
-- Name: idx_user_services_user; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_user_services_user ON public.user_services USING btree (user_id, created_at);


--
-- TOC entry 5346 (class 1259 OID 163987)
-- Name: idx_users_country; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_users_country ON public.users USING btree (country_code);


--
-- TOC entry 5372 (class 1259 OID 164019)
-- Name: idx_virtual_accounts_user_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_virtual_accounts_user_id ON public.virtual_accounts USING btree (user_id);


--
-- TOC entry 5540 (class 1259 OID 126625)
-- Name: idx_voice_commands_user; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_voice_commands_user ON public.voice_ai_commands USING btree (user_id, created_at DESC);


--
-- TOC entry 5541 (class 1259 OID 126710)
-- Name: idx_voice_commands_user_type; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_voice_commands_user_type ON public.voice_ai_commands USING btree (user_id, command_type, created_at DESC);


--
-- TOC entry 5364 (class 1259 OID 125584)
-- Name: idx_wallets_user; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_wallets_user ON public.wallets USING btree (user_id);


--
-- TOC entry 5443 (class 1259 OID 125989)
-- Name: uq_user_bank_primary_per_user; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX uq_user_bank_primary_per_user ON public.user_bank USING btree (user_id) WHERE is_primary;


--
-- TOC entry 5444 (class 1259 OID 127864)
-- Name: uq_user_bank_provider_account; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX uq_user_bank_provider_account ON public.user_bank USING btree (provider, provider_account_id) WHERE (provider_account_id IS NOT NULL);


--
-- TOC entry 5610 (class 2606 OID 125874)
-- Name: bill_payments bill_payments_provider_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.bill_payments
    ADD CONSTRAINT bill_payments_provider_id_fkey FOREIGN KEY (provider_id) REFERENCES public.bill_providers(id);


--
-- TOC entry 5611 (class 2606 OID 125879)
-- Name: bill_payments bill_payments_transaction_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.bill_payments
    ADD CONSTRAINT bill_payments_transaction_id_fkey FOREIGN KEY (transaction_id) REFERENCES public.transactions(id);


--
-- TOC entry 5612 (class 2606 OID 125884)
-- Name: bill_payments bill_payments_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.bill_payments
    ADD CONSTRAINT bill_payments_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- TOC entry 5634 (class 2606 OID 126522)
-- Name: challenges_progress challenges_progress_user_challenge_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.challenges_progress
    ADD CONSTRAINT challenges_progress_user_challenge_id_fkey FOREIGN KEY (user_challenge_id) REFERENCES public.user_challenges(id) ON DELETE CASCADE;


--
-- TOC entry 5632 (class 2606 OID 126512)
-- Name: challenges_targets challenges_targets_challenge_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.challenges_targets
    ADD CONSTRAINT challenges_targets_challenge_id_fkey FOREIGN KEY (challenge_id) REFERENCES public.challenges(id) ON DELETE CASCADE;


--
-- TOC entry 5637 (class 2606 OID 126537)
-- Name: content_completions content_completions_content_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.content_completions
    ADD CONSTRAINT content_completions_content_id_fkey FOREIGN KEY (content_id) REFERENCES public.financial_literacy_content(content_id) ON DELETE CASCADE;


--
-- TOC entry 5638 (class 2606 OID 126542)
-- Name: content_completions content_completions_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.content_completions
    ADD CONSTRAINT content_completions_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- TOC entry 5618 (class 2606 OID 126185)
-- Name: conversions conversions_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.conversions
    ADD CONSTRAINT conversions_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- TOC entry 5648 (class 2606 OID 126727)
-- Name: credential_reset_requests credential_reset_requests_user_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.credential_reset_requests
    ADD CONSTRAINT credential_reset_requests_user_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- TOC entry 5604 (class 2606 OID 125819)
-- Name: crypto_wallets crypto_wallets_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.crypto_wallets
    ADD CONSTRAINT crypto_wallets_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- TOC entry 5635 (class 2606 OID 126527)
-- Name: declined_challenges declined_challenges_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.declined_challenges
    ADD CONSTRAINT declined_challenges_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- TOC entry 5622 (class 2606 OID 126205)
-- Name: gateway_customers fk_gateway_customers_user; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.gateway_customers
    ADD CONSTRAINT fk_gateway_customers_user FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- TOC entry 5623 (class 2606 OID 126220)
-- Name: gateway_recipients fk_gateway_recipients_user; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.gateway_recipients
    ADD CONSTRAINT fk_gateway_recipients_user FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- TOC entry 5646 (class 2606 OID 126688)
-- Name: notifications fk_notifications_user; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.notifications
    ADD CONSTRAINT fk_notifications_user FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- TOC entry 5608 (class 2606 OID 125844)
-- Name: transactions fk_transactions_receiver; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.transactions
    ADD CONSTRAINT fk_transactions_receiver FOREIGN KEY (receiver_id) REFERENCES public.users(id);


--
-- TOC entry 5609 (class 2606 OID 125849)
-- Name: transactions fk_transactions_sender; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.transactions
    ADD CONSTRAINT fk_transactions_sender FOREIGN KEY (sender_id) REFERENCES public.users(id);


--
-- TOC entry 5624 (class 2606 OID 126230)
-- Name: transfer_recipients fk_transfer_recipients_user; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.transfer_recipients
    ADD CONSTRAINT fk_transfer_recipients_user FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- TOC entry 5636 (class 2606 OID 126532)
-- Name: user_gamification_settings fk_ugs_user; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_gamification_settings
    ADD CONSTRAINT fk_ugs_user FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- TOC entry 5619 (class 2606 OID 126190)
-- Name: user_bank fk_user_bank_bank; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_bank
    ADD CONSTRAINT fk_user_bank_bank FOREIGN KEY (bank_id) REFERENCES public.banks(id);


--
-- TOC entry 5620 (class 2606 OID 126195)
-- Name: user_bank fk_user_bank_user; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_bank
    ADD CONSTRAINT fk_user_bank_user FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- TOC entry 5613 (class 2606 OID 125889)
-- Name: user_bill_providers fk_user_bill_providers_provider; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_bill_providers
    ADD CONSTRAINT fk_user_bill_providers_provider FOREIGN KEY (provider_id) REFERENCES public.bill_providers(id);


--
-- TOC entry 5614 (class 2606 OID 125894)
-- Name: user_bill_providers fk_user_bill_providers_user; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_bill_providers
    ADD CONSTRAINT fk_user_bill_providers_user FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- TOC entry 5599 (class 2606 OID 125554)
-- Name: user_consents fk_user_consents_document; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_consents
    ADD CONSTRAINT fk_user_consents_document FOREIGN KEY (document_id) REFERENCES public.documents(id);


--
-- TOC entry 5600 (class 2606 OID 125559)
-- Name: user_consents fk_user_consents_user; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_consents
    ADD CONSTRAINT fk_user_consents_user FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- TOC entry 5603 (class 2606 OID 164014)
-- Name: virtual_accounts fk_virtual_accounts_user; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.virtual_accounts
    ADD CONSTRAINT fk_virtual_accounts_user FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- TOC entry 5643 (class 2606 OID 126673)
-- Name: alerts fraud_alerts_related_transaction_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.alerts
    ADD CONSTRAINT fraud_alerts_related_transaction_id_fkey FOREIGN KEY (related_transaction_id) REFERENCES public.transactions(id);


--
-- TOC entry 5644 (class 2606 OID 126678)
-- Name: alerts fraud_alerts_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.alerts
    ADD CONSTRAINT fraud_alerts_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- TOC entry 5651 (class 2606 OID 164279)
-- Name: fx_quotes fx_quotes_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.fx_quotes
    ADD CONSTRAINT fx_quotes_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- TOC entry 5641 (class 2606 OID 126557)
-- Name: investment_price_snapshots investment_price_snapshots_investment_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.investment_price_snapshots
    ADD CONSTRAINT investment_price_snapshots_investment_id_fkey FOREIGN KEY (investment_id) REFERENCES public.investments(id) ON DELETE CASCADE;


--
-- TOC entry 5640 (class 2606 OID 126552)
-- Name: investments investments_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.investments
    ADD CONSTRAINT investments_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- TOC entry 5647 (class 2606 OID 126693)
-- Name: ledger_entries ledger_entries_transaction_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.ledger_entries
    ADD CONSTRAINT ledger_entries_transaction_id_fkey FOREIGN KEY (transaction_id) REFERENCES public.transactions(id) ON DELETE RESTRICT;


--
-- TOC entry 5627 (class 2606 OID 126245)
-- Name: loan_repayments loan_repayments_loan_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.loan_repayments
    ADD CONSTRAINT loan_repayments_loan_id_fkey FOREIGN KEY (loan_id) REFERENCES public.loans(id) ON DELETE CASCADE;


--
-- TOC entry 5628 (class 2606 OID 126250)
-- Name: loan_repayments loan_repayments_transaction_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.loan_repayments
    ADD CONSTRAINT loan_repayments_transaction_id_fkey FOREIGN KEY (transaction_id) REFERENCES public.transactions(id);


--
-- TOC entry 5625 (class 2606 OID 126235)
-- Name: loans loans_disbursement_transaction_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.loans
    ADD CONSTRAINT loans_disbursement_transaction_id_fkey FOREIGN KEY (disbursement_transaction_id) REFERENCES public.transactions(id);


--
-- TOC entry 5626 (class 2606 OID 126240)
-- Name: loans loans_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.loans
    ADD CONSTRAINT loans_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- TOC entry 5601 (class 2606 OID 125564)
-- Name: login_history login_history_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.login_history
    ADD CONSTRAINT login_history_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- TOC entry 5598 (class 2606 OID 125549)
-- Name: merchant_profiles merchant_profiles_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.merchant_profiles
    ADD CONSTRAINT merchant_profiles_user_id_fkey FOREIGN KEY (id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- TOC entry 5621 (class 2606 OID 126200)
-- Name: momo_gateway_mappings momo_gateway_mappings_provider_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.momo_gateway_mappings
    ADD CONSTRAINT momo_gateway_mappings_provider_id_fkey FOREIGN KEY (provider_id) REFERENCES public.momo_providers(id) ON DELETE CASCADE;


--
-- TOC entry 5639 (class 2606 OID 126547)
-- Name: points_ledger points_ledger_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.points_ledger
    ADD CONSTRAINT points_ledger_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- TOC entry 5615 (class 2606 OID 126170)
-- Name: remittances remittances_receiver_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.remittances
    ADD CONSTRAINT remittances_receiver_id_fkey FOREIGN KEY (receiver_id) REFERENCES public.users(id);


--
-- TOC entry 5616 (class 2606 OID 126175)
-- Name: remittances remittances_sender_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.remittances
    ADD CONSTRAINT remittances_sender_id_fkey FOREIGN KEY (sender_id) REFERENCES public.users(id);


--
-- TOC entry 5617 (class 2606 OID 126180)
-- Name: remittances remittances_transaction_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.remittances
    ADD CONSTRAINT remittances_transaction_id_fkey FOREIGN KEY (transaction_id) REFERENCES public.transactions(id);


--
-- TOC entry 5629 (class 2606 OID 126255)
-- Name: savings_accounts savings_accounts_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.savings_accounts
    ADD CONSTRAINT savings_accounts_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- TOC entry 5630 (class 2606 OID 126260)
-- Name: savings_accounts savings_accounts_wallet_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.savings_accounts
    ADD CONSTRAINT savings_accounts_wallet_id_fkey FOREIGN KEY (wallet_id) REFERENCES public.wallets(wallet_id);


--
-- TOC entry 5642 (class 2606 OID 126668)
-- Name: settings security_settings_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.settings
    ADD CONSTRAINT security_settings_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- TOC entry 5631 (class 2606 OID 126265)
-- Name: user_budgets user_budgets_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_budgets
    ADD CONSTRAINT user_budgets_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- TOC entry 5605 (class 2606 OID 125829)
-- Name: user_cards user_cards_card_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_cards
    ADD CONSTRAINT user_cards_card_id_fkey FOREIGN KEY (card_id) REFERENCES public.cards(id) ON DELETE RESTRICT;


--
-- TOC entry 5606 (class 2606 OID 125834)
-- Name: user_cards user_cards_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_cards
    ADD CONSTRAINT user_cards_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- TOC entry 5607 (class 2606 OID 125839)
-- Name: user_cards user_cards_wallet_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_cards
    ADD CONSTRAINT user_cards_wallet_id_fkey FOREIGN KEY (wallet_id) REFERENCES public.wallets(wallet_id) ON DELETE SET NULL;


--
-- TOC entry 5633 (class 2606 OID 126517)
-- Name: user_challenges user_challenges_challenge_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_challenges
    ADD CONSTRAINT user_challenges_challenge_id_fkey FOREIGN KEY (challenge_id) REFERENCES public.challenges(id) ON DELETE CASCADE;


--
-- TOC entry 5649 (class 2606 OID 164055)
-- Name: user_identity_verifications user_identity_verifications_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_identity_verifications
    ADD CONSTRAINT user_identity_verifications_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- TOC entry 5650 (class 2606 OID 164079)
-- Name: user_kyc_documents user_kyc_documents_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_kyc_documents
    ADD CONSTRAINT user_kyc_documents_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- TOC entry 5597 (class 2606 OID 125539)
-- Name: user_profiles user_profiles_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_profiles
    ADD CONSTRAINT user_profiles_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- TOC entry 5645 (class 2606 OID 126683)
-- Name: voice_ai_commands voice_commands_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.voice_ai_commands
    ADD CONSTRAINT voice_commands_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- TOC entry 5602 (class 2606 OID 125809)
-- Name: wallets wallets_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.wallets
    ADD CONSTRAINT wallets_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


-- Completed on 2026-12-03 02:32:01

--
-- PostgreSQL database dump complete
--

\unrestrict 0Gw6FIAM4m8Ex6SrNwc82f2zOKhAQ7Fk4bFMTR1j2gxxs1v4M8fG9myZIu4Iojs

