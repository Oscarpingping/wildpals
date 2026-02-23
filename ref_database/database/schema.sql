-- ============================================
-- AI Math Tutor Database Schema
-- Generated: 2025-12-09T00:13:50.503Z
-- Database: ai_math_tutor
-- ============================================
-- 
-- This file contains the complete database structure
-- Use this for initializing new databases from scratch
-- For existing databases, use migrations instead
--
-- ============================================

--

--

--
-- Name: uuid-ossp; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS "uuid-ossp" WITH SCHEMA public;

--
-- Name: cleanup_expired_verification_codes(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.cleanup_expired_verification_codes() RETURNS integer
    LANGUAGE plpgsql
    AS $$
DECLARE
    deleted_count INTEGER;
BEGIN
    DELETE FROM verification_codes 
    WHERE expires_at < NOW() - INTERVAL '1 day';
    
    GET DIAGNOSTICS deleted_count = ROW_COUNT;
    RETURN deleted_count;
END;
$$;

--
-- Name: cleanup_expired_wechat_login_sessions(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.cleanup_expired_wechat_login_sessions() RETURNS integer
    LANGUAGE plpgsql
    AS $$
DECLARE
    deleted_count INTEGER;
BEGIN
    DELETE FROM wechat_login_sessions 
    WHERE expires_at < NOW() - INTERVAL '1 hour';
    
    GET DIAGNOSTICS deleted_count = ROW_COUNT;
    
    RETURN deleted_count;
END;
$$;

--
-- Name: update_credit_transactions_updated_at(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.update_credit_transactions_updated_at() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  NEW.updated_at = CURRENT_TIMESTAMP;
  RETURN NEW;
END;
$$;

--
-- Name: update_updated_at_column(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.update_updated_at_column() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    NEW.updated_at = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$;

--
-- Name: update_wechat_login_sessions_updated_at(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.update_wechat_login_sessions_updated_at() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    NEW.updated_at = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$;

--
-- Name: admin_logs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.admin_logs (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    admin_id uuid,
    action character varying(100) NOT NULL,
    target_type character varying(50),
    target_id uuid,
    details jsonb,
    ip_address inet,
    user_agent text,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);

--
-- Name: consumption_details; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.consumption_details (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    topic_id uuid,
    credits_consumed integer DEFAULT 1,
    balance_before integer NOT NULL,
    balance_after integer NOT NULL,
    consumed_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);

--
-- Name: content_moderation; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.content_moderation (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    type character varying(20) NOT NULL,
    content text NOT NULL,
    user_id uuid,
    topic_id uuid,
    status character varying(20) DEFAULT 'pending'::character varying,
    flag_reason text,
    moderated_by uuid,
    moderated_at timestamp without time zone,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);

--
-- Name: credit_transactions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.credit_transactions (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    type character varying(20) NOT NULL,
    credits_change integer NOT NULL,
    balance_before integer NOT NULL,
    balance_after integer NOT NULL,
    payment_order_id uuid,
    referral_user_id uuid,
    admin_user_id uuid,
    description text,
    metadata jsonb,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT credit_transactions_type_check CHECK (((type)::text = ANY ((ARRAY['initial_bonus'::character varying, 'referral_reward'::character varying, 'admin_grant'::character varying, 'recharge'::character varying, 'refund'::character varying])::text[])))
);

--
-- Name: image_analyses; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.image_analyses (
    id uuid NOT NULL,
    user_id uuid,
    file_path character varying(500) NOT NULL,
    filename character varying(255) NOT NULL,
    mime_type character varying(100) NOT NULL,
    file_size integer,
    title character varying(100) NOT NULL,
    description text NOT NULL,
    category character varying(20) NOT NULL,
    reasoning text,
    supported boolean DEFAULT false NOT NULL,
    difficulty jsonb,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);

--
-- Name: knowledge_points; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.knowledge_points (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    subject character varying(20) NOT NULL,
    knowledge_point character varying(100) NOT NULL,
    grade_levels text[],
    difficulty_base integer DEFAULT 1,
    description text,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);

--
-- Name: messages; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.messages (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    conversation_id uuid NOT NULL,
    role character varying(20) NOT NULL,
    content text NOT NULL,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT messages_role_check CHECK (((role)::text = ANY ((ARRAY['user'::character varying, 'assistant'::character varying, 'system'::character varying])::text[])))
);

--
-- Name: migrations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.migrations (
    id character varying(255) NOT NULL,
    filename character varying(255) NOT NULL,
    executed_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);

--
-- Name: payment_orders; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.payment_orders (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid,
    order_type character varying(20) NOT NULL,
    status character varying(20) DEFAULT 'pending'::character varying,
    total_fee integer NOT NULL,
    credits_amount integer,
    subscription_type character varying(20),
    subscription_starts_at timestamp without time zone,
    subscription_expires_at timestamp without time zone,
    appid character varying(32),
    mch_id character varying(32),
    out_trade_no character varying(32),
    transaction_id character varying(32),
    prepay_id character varying(64),
    trade_type character varying(16) DEFAULT 'JSAPI'::character varying,
    openid character varying(128),
    body character varying(128),
    detail text,
    attach character varying(127),
    time_start character varying(14),
    time_expire character varying(14),
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    paid_at timestamp without time zone,
    updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);

--
-- Name: referral_records; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.referral_records (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    referrer_id uuid NOT NULL,
    referred_id uuid NOT NULL,
    referral_code character varying(20) NOT NULL,
    reward_amount integer DEFAULT 0 NOT NULL,
    status character varying(20) DEFAULT 'pending'::character varying,
    completed_at timestamp without time zone,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);

--
-- Name: schema_migrations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.schema_migrations (
    id integer NOT NULL,
    migration_name character varying(255) NOT NULL,
    executed_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);

--
-- Name: schema_migrations_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.schema_migrations_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

--
-- Name: schema_migrations_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.schema_migrations_id_seq OWNED BY public.schema_migrations.id;

--
-- Name: session_ratings; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.session_ratings (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    topic_id uuid NOT NULL,
    user_id uuid,
    overall_rating integer NOT NULL,
    ai_helpfulness integer,
    explanation_clarity integer,
    response_speed integer,
    problem_solving integer,
    feedback_text text,
    suggestions text,
    helpful_tags text[],
    improvement_tags text[],
    rating_source character varying(20) DEFAULT 'manual'::character varying,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT session_ratings_ai_helpfulness_check CHECK (((ai_helpfulness >= 1) AND (ai_helpfulness <= 5))),
    CONSTRAINT session_ratings_explanation_clarity_check CHECK (((explanation_clarity >= 1) AND (explanation_clarity <= 5))),
    CONSTRAINT session_ratings_overall_rating_check CHECK (((overall_rating >= 1) AND (overall_rating <= 5))),
    CONSTRAINT session_ratings_problem_solving_check CHECK (((problem_solving >= 1) AND (problem_solving <= 5))),
    CONSTRAINT session_ratings_response_speed_check CHECK (((response_speed >= 1) AND (response_speed <= 5)))
);

--
-- Name: system_configs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.system_configs (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    config_key character varying(100) NOT NULL,
    config_value text NOT NULL,
    description text,
    updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);

--
-- Name: system_settings; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.system_settings (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    category character varying(50) NOT NULL,
    key character varying(100) NOT NULL,
    value jsonb NOT NULL,
    description text,
    type character varying(20) DEFAULT 'string'::character varying,
    updated_by uuid,
    updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);

--
-- Name: topic_messages; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.topic_messages (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    topic_id uuid,
    role character varying(20) NOT NULL,
    content text NOT NULL,
    message_order integer NOT NULL,
    token_count integer,
    model_used character varying(20),
    response_time_ms integer,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);

--
-- Name: topics; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.topics (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid,
    image_analysis_id uuid,
    topic_type character varying(20) NOT NULL,
    title character varying(100) NOT NULL,
    initial_question text,
    category character varying(20) NOT NULL,
    model_type character varying(20),
    status character varying(20) DEFAULT 'pending'::character varying,
    conversation_summary text,
    last_ai_response text,
    user_rating integer,
    user_feedback text,
    total_messages integer DEFAULT 0,
    session_duration integer DEFAULT 0,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    completed_at timestamp without time zone,
    last_activity timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    knowledge_points jsonb DEFAULT '{}'::jsonb,
    current_score integer DEFAULT 0,
    max_possible_score integer DEFAULT 0,
    completion_percentage integer DEFAULT 0,
    rating integer,
    feedback text,
    rated_at timestamp without time zone,
    CONSTRAINT check_topic_data CHECK (((((topic_type)::text = 'image'::text) AND (image_analysis_id IS NOT NULL)) OR (((topic_type)::text = 'text'::text) AND (((status)::text = 'pending'::text) OR (initial_question IS NOT NULL))))),
    CONSTRAINT topics_rating_check CHECK (((rating >= 1) AND (rating <= 5))),
    CONSTRAINT topics_user_rating_check CHECK (((user_rating >= 1) AND (user_rating <= 5)))
);

--
-- Name: transaction_logs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.transaction_logs (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid,
    order_id uuid,
    type character varying(20) NOT NULL,
    amount numeric(10,2) NOT NULL,
    balance_before numeric(10,2) NOT NULL,
    balance_after numeric(10,2) NOT NULL,
    description text,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);

--
-- Name: user_abilities; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_abilities (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid,
    subject character varying(20) NOT NULL,
    knowledge_point character varying(100) NOT NULL,
    total_score integer DEFAULT 0,
    attempt_count integer DEFAULT 0,
    ability_level numeric(3,2) DEFAULT 0.00,
    last_updated timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);

--
-- Name: user_accounts; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_accounts (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid,
    balance integer DEFAULT 0 NOT NULL,
    membership_type character varying(20) DEFAULT 'creditPay'::character varying,
    membership_expires_at timestamp without time zone,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    awarded_balance integer DEFAULT 0,
    referred_by uuid,
    referral_code_used character varying(20),
    referral_count integer DEFAULT 0,
    referral_credit_earned integer DEFAULT 0,
    referral_qr_url text,
    referral_scan_count integer DEFAULT 0,
    referred_at timestamp without time zone,
    CONSTRAINT user_accounts_membership_type_check CHECK (((membership_type)::text = ANY ((ARRAY['creditPay'::character varying, 'monthly'::character varying, 'yearly'::character varying])::text[])))
);

--
-- Name: user_sessions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_sessions (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    session_token character varying(255) NOT NULL,
    refresh_token character varying(255),
    device_id character varying(100),
    device_type character varying(20),
    device_name character varying(100),
    user_agent text,
    ip_address inet,
    is_active boolean DEFAULT true,
    expires_at timestamp without time zone NOT NULL,
    last_activity timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    login_method character varying(20),
    two_factor_verified boolean DEFAULT false,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);

--
-- Name: user_stats; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_stats (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid,
    total_sessions integer DEFAULT 0,
    total_study_time integer DEFAULT 0,
    total_messages integer DEFAULT 0,
    math_sessions integer DEFAULT 0,
    physics_sessions integer DEFAULT 0,
    chemistry_sessions integer DEFAULT 0,
    average_rating numeric(2,1) DEFAULT 0.0,
    updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);

--
-- Name: users; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.users (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    phone character varying(20),
    email character varying(255),
    password_hash character varying(255),
    nickname character varying(50),
    avatar_url character varying(500),
    grade character varying(20),
    bio text,
    is_active boolean DEFAULT true,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    phone_verified boolean DEFAULT false,
    email_verified boolean DEFAULT false,
    wechat_openid character varying(100),
    wechat_unionid character varying(100),
    wechat_session_key character varying(255),
    gender integer,
    country character varying(50),
    province character varying(50),
    city character varying(50),
    language character varying(10) DEFAULT 'zh_CN'::character varying,
    referral_code character varying(20),
    referred_by uuid,
    last_login_at timestamp without time zone,
    role character varying(20) DEFAULT 'user'::character varying,
    permissions text[],
    last_admin_login_at timestamp without time zone,
    ai_avatar_gemini character varying(500) DEFAULT 'uploads/xid_teacher1.jpg'::character varying,
    ai_avatar_deepseek character varying(500) DEFAULT 'uploads/xid_teacher2.jpg'::character varying,
    CONSTRAINT check_role CHECK (((role)::text = ANY ((ARRAY['user'::character varying, 'admin'::character varying, 'super_admin'::character varying])::text[]))),
    CONSTRAINT chk_required_contact_or_wechat CHECK (((phone IS NOT NULL) OR (email IS NOT NULL) OR (wechat_openid IS NOT NULL)))
);

--
-- Name: verification_codes; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.verification_codes (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    contact character varying(255) NOT NULL,
    code character varying(10) NOT NULL,
    type character varying(20) NOT NULL,
    expires_at timestamp without time zone NOT NULL,
    used_at timestamp without time zone,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);

--
-- Name: wechat_login_sessions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.wechat_login_sessions (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    session_id character varying(64) NOT NULL,
    status character varying(20) DEFAULT 'pending'::character varying,
    user_id uuid,
    access_token text,
    refresh_token text,
    expires_at timestamp without time zone DEFAULT (now() + '00:05:00'::interval),
    created_at timestamp without time zone DEFAULT now(),
    updated_at timestamp without time zone DEFAULT now(),
    qr_code_url text,
    confirmed_at timestamp without time zone,
    short_session_id character varying(32),
    session_type character varying(20) DEFAULT 'qr_login'::character varying,
    CONSTRAINT wechat_login_sessions_session_type_check CHECK (((session_type)::text = ANY ((ARRAY['qr_login'::character varying, 'account_binding'::character varying])::text[]))),
    CONSTRAINT wechat_login_sessions_status_check CHECK (((status)::text = ANY ((ARRAY['pending'::character varying, 'confirmed'::character varying, 'expired'::character varying, 'cancelled'::character varying])::text[])))
);

--
-- Name: schema_migrations id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.schema_migrations ALTER COLUMN id SET DEFAULT nextval('public.schema_migrations_id_seq'::regclass);

--
-- Name: admin_logs admin_logs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.admin_logs
    ADD CONSTRAINT admin_logs_pkey PRIMARY KEY (id);

--
-- Name: consumption_details consumption_details_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.consumption_details
    ADD CONSTRAINT consumption_details_pkey PRIMARY KEY (id);

--
-- Name: content_moderation content_moderation_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.content_moderation
    ADD CONSTRAINT content_moderation_pkey PRIMARY KEY (id);

--
-- Name: credit_transactions credit_transactions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.credit_transactions
    ADD CONSTRAINT credit_transactions_pkey PRIMARY KEY (id);

--
-- Name: image_analyses image_analyses_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.image_analyses
    ADD CONSTRAINT image_analyses_pkey PRIMARY KEY (id);

--
-- Name: knowledge_points knowledge_points_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.knowledge_points
    ADD CONSTRAINT knowledge_points_pkey PRIMARY KEY (id);

--
-- Name: knowledge_points knowledge_points_subject_knowledge_point_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.knowledge_points
    ADD CONSTRAINT knowledge_points_subject_knowledge_point_key UNIQUE (subject, knowledge_point);

--
-- Name: messages messages_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.messages
    ADD CONSTRAINT messages_pkey PRIMARY KEY (id);

--
-- Name: migrations migrations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.migrations
    ADD CONSTRAINT migrations_pkey PRIMARY KEY (id);

--
-- Name: payment_orders payment_orders_out_trade_no_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.payment_orders
    ADD CONSTRAINT payment_orders_out_trade_no_key UNIQUE (out_trade_no);

--
-- Name: payment_orders payment_orders_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.payment_orders
    ADD CONSTRAINT payment_orders_pkey PRIMARY KEY (id);

--
-- Name: referral_records referral_records_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.referral_records
    ADD CONSTRAINT referral_records_pkey PRIMARY KEY (id);

--
-- Name: referral_records referral_records_referred_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.referral_records
    ADD CONSTRAINT referral_records_referred_id_key UNIQUE (referred_id);

--
-- Name: schema_migrations schema_migrations_migration_name_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.schema_migrations
    ADD CONSTRAINT schema_migrations_migration_name_key UNIQUE (migration_name);

--
-- Name: schema_migrations schema_migrations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.schema_migrations
    ADD CONSTRAINT schema_migrations_pkey PRIMARY KEY (id);

--
-- Name: session_ratings session_ratings_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.session_ratings
    ADD CONSTRAINT session_ratings_pkey PRIMARY KEY (id);

--
-- Name: system_configs system_configs_config_key_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.system_configs
    ADD CONSTRAINT system_configs_config_key_key UNIQUE (config_key);

--
-- Name: system_configs system_configs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.system_configs
    ADD CONSTRAINT system_configs_pkey PRIMARY KEY (id);

--
-- Name: system_settings system_settings_category_key_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.system_settings
    ADD CONSTRAINT system_settings_category_key_key UNIQUE (category, key);

--
-- Name: system_settings system_settings_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.system_settings
    ADD CONSTRAINT system_settings_pkey PRIMARY KEY (id);

--
-- Name: topic_messages topic_messages_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.topic_messages
    ADD CONSTRAINT topic_messages_pkey PRIMARY KEY (id);

--
-- Name: topics topics_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.topics
    ADD CONSTRAINT topics_pkey PRIMARY KEY (id);

--
-- Name: transaction_logs transaction_logs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.transaction_logs
    ADD CONSTRAINT transaction_logs_pkey PRIMARY KEY (id);

--
-- Name: user_abilities user_abilities_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_abilities
    ADD CONSTRAINT user_abilities_pkey PRIMARY KEY (id);

--
-- Name: user_abilities user_abilities_user_id_subject_knowledge_point_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_abilities
    ADD CONSTRAINT user_abilities_user_id_subject_knowledge_point_key UNIQUE (user_id, subject, knowledge_point);

--
-- Name: user_accounts user_accounts_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_accounts
    ADD CONSTRAINT user_accounts_pkey PRIMARY KEY (id);

--
-- Name: user_accounts user_accounts_user_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_accounts
    ADD CONSTRAINT user_accounts_user_id_key UNIQUE (user_id);

--
-- Name: user_sessions user_sessions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_sessions
    ADD CONSTRAINT user_sessions_pkey PRIMARY KEY (id);

--
-- Name: user_sessions user_sessions_refresh_token_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_sessions
    ADD CONSTRAINT user_sessions_refresh_token_key UNIQUE (refresh_token);

--
-- Name: user_sessions user_sessions_session_token_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_sessions
    ADD CONSTRAINT user_sessions_session_token_key UNIQUE (session_token);

--
-- Name: user_stats user_stats_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_stats
    ADD CONSTRAINT user_stats_pkey PRIMARY KEY (id);

--
-- Name: user_stats user_stats_user_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_stats
    ADD CONSTRAINT user_stats_user_id_key UNIQUE (user_id);

--
-- Name: users users_email_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_email_key UNIQUE (email);

--
-- Name: users users_phone_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_phone_key UNIQUE (phone);

--
-- Name: users users_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_pkey PRIMARY KEY (id);

--
-- Name: users users_referral_code_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_referral_code_key UNIQUE (referral_code);

--
-- Name: users users_wechat_openid_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_wechat_openid_key UNIQUE (wechat_openid);

--
-- Name: verification_codes verification_codes_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.verification_codes
    ADD CONSTRAINT verification_codes_pkey PRIMARY KEY (id);

--
-- Name: wechat_login_sessions wechat_login_sessions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.wechat_login_sessions
    ADD CONSTRAINT wechat_login_sessions_pkey PRIMARY KEY (id);

--
-- Name: wechat_login_sessions wechat_login_sessions_session_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.wechat_login_sessions
    ADD CONSTRAINT wechat_login_sessions_session_id_key UNIQUE (session_id);

--
-- Name: idx_admin_logs_action; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_admin_logs_action ON public.admin_logs USING btree (action);

--
-- Name: idx_admin_logs_admin_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_admin_logs_admin_id ON public.admin_logs USING btree (admin_id);

--
-- Name: idx_admin_logs_created_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_admin_logs_created_at ON public.admin_logs USING btree (created_at);

--
-- Name: idx_admin_logs_target_type; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_admin_logs_target_type ON public.admin_logs USING btree (target_type);

--
-- Name: idx_consumption_details_cleanup; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_consumption_details_cleanup ON public.consumption_details USING btree (consumed_at);

--
-- Name: idx_consumption_details_consumed_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_consumption_details_consumed_at ON public.consumption_details USING btree (consumed_at);

--
-- Name: idx_consumption_details_topic_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_consumption_details_topic_id ON public.consumption_details USING btree (topic_id);

--
-- Name: idx_consumption_details_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_consumption_details_user_id ON public.consumption_details USING btree (user_id);

--
-- Name: idx_content_moderation_created_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_content_moderation_created_at ON public.content_moderation USING btree (created_at);

--
-- Name: idx_content_moderation_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_content_moderation_status ON public.content_moderation USING btree (status);

--
-- Name: idx_content_moderation_type; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_content_moderation_type ON public.content_moderation USING btree (type);

--
-- Name: idx_content_moderation_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_content_moderation_user_id ON public.content_moderation USING btree (user_id);

--
-- Name: idx_credit_transactions_created_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_credit_transactions_created_at ON public.credit_transactions USING btree (created_at);

--
-- Name: idx_credit_transactions_referral_user; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_credit_transactions_referral_user ON public.credit_transactions USING btree (referral_user_id);

--
-- Name: idx_credit_transactions_type; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_credit_transactions_type ON public.credit_transactions USING btree (type);

--
-- Name: idx_credit_transactions_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_credit_transactions_user_id ON public.credit_transactions USING btree (user_id);

--
-- Name: idx_image_analyses_category; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_image_analyses_category ON public.image_analyses USING btree (category);

--
-- Name: idx_image_analyses_created_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_image_analyses_created_at ON public.image_analyses USING btree (created_at);

--
-- Name: idx_image_analyses_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_image_analyses_user_id ON public.image_analyses USING btree (user_id);

--
-- Name: idx_knowledge_points_subject; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_knowledge_points_subject ON public.knowledge_points USING btree (subject);

--
-- Name: idx_messages_conversation_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_messages_conversation_id ON public.messages USING btree (conversation_id);

--
-- Name: idx_messages_created_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_messages_created_at ON public.messages USING btree (created_at);

--
-- Name: idx_payment_orders_created_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_payment_orders_created_at ON public.payment_orders USING btree (created_at);

--
-- Name: idx_payment_orders_out_trade_no; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_payment_orders_out_trade_no ON public.payment_orders USING btree (out_trade_no);

--
-- Name: idx_payment_orders_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_payment_orders_status ON public.payment_orders USING btree (status);

--
-- Name: idx_payment_orders_transaction_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_payment_orders_transaction_id ON public.payment_orders USING btree (transaction_id);

--
-- Name: idx_payment_orders_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_payment_orders_user_id ON public.payment_orders USING btree (user_id);

--
-- Name: idx_referral_records_created_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_referral_records_created_at ON public.referral_records USING btree (created_at);

--
-- Name: idx_referral_records_referred_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_referral_records_referred_id ON public.referral_records USING btree (referred_id);

--
-- Name: idx_referral_records_referrer_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_referral_records_referrer_id ON public.referral_records USING btree (referrer_id);

--
-- Name: idx_referral_records_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_referral_records_status ON public.referral_records USING btree (status);

--
-- Name: idx_session_ratings_created_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_session_ratings_created_at ON public.session_ratings USING btree (created_at);

--
-- Name: idx_session_ratings_overall_rating; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_session_ratings_overall_rating ON public.session_ratings USING btree (overall_rating);

--
-- Name: idx_session_ratings_topic_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_session_ratings_topic_id ON public.session_ratings USING btree (topic_id);

--
-- Name: idx_session_ratings_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_session_ratings_user_id ON public.session_ratings USING btree (user_id);

--
-- Name: idx_system_settings_category; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_system_settings_category ON public.system_settings USING btree (category);

--
-- Name: idx_system_settings_key; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_system_settings_key ON public.system_settings USING btree (key);

--
-- Name: idx_topic_messages_created_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_topic_messages_created_at ON public.topic_messages USING btree (created_at);

--
-- Name: idx_topic_messages_order; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_topic_messages_order ON public.topic_messages USING btree (topic_id, message_order);

--
-- Name: idx_topic_messages_topic_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_topic_messages_topic_id ON public.topic_messages USING btree (topic_id);

--
-- Name: idx_topics_category; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_topics_category ON public.topics USING btree (category);

--
-- Name: idx_topics_completion_percentage; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_topics_completion_percentage ON public.topics USING btree (completion_percentage);

--
-- Name: idx_topics_created_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_topics_created_at ON public.topics USING btree (created_at);

--
-- Name: idx_topics_current_score; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_topics_current_score ON public.topics USING btree (current_score);

--
-- Name: idx_topics_knowledge_points; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_topics_knowledge_points ON public.topics USING gin (knowledge_points);

--
-- Name: idx_topics_last_activity; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_topics_last_activity ON public.topics USING btree (last_activity);

--
-- Name: idx_topics_type_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_topics_type_status ON public.topics USING btree (topic_type, status);

--
-- Name: idx_topics_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_topics_user_id ON public.topics USING btree (user_id);

--
-- Name: idx_transaction_logs_created_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_transaction_logs_created_at ON public.transaction_logs USING btree (created_at);

--
-- Name: idx_transaction_logs_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_transaction_logs_user_id ON public.transaction_logs USING btree (user_id);

--
-- Name: idx_user_abilities_user_subject; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_user_abilities_user_subject ON public.user_abilities USING btree (user_id, subject);

--
-- Name: idx_user_accounts_referral_count; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_user_accounts_referral_count ON public.user_accounts USING btree (referral_count);

--
-- Name: idx_user_accounts_referral_credit_earned; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_user_accounts_referral_credit_earned ON public.user_accounts USING btree (referral_credit_earned);

--
-- Name: idx_user_accounts_referred_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_user_accounts_referred_by ON public.user_accounts USING btree (referred_by);

--
-- Name: idx_user_sessions_expires_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_user_sessions_expires_at ON public.user_sessions USING btree (expires_at);

--
-- Name: idx_user_sessions_is_active; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_user_sessions_is_active ON public.user_sessions USING btree (is_active);

--
-- Name: idx_user_sessions_refresh_token; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_user_sessions_refresh_token ON public.user_sessions USING btree (refresh_token);

--
-- Name: idx_user_sessions_session_token; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_user_sessions_session_token ON public.user_sessions USING btree (session_token);

--
-- Name: idx_user_sessions_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_user_sessions_user_id ON public.user_sessions USING btree (user_id);

--
-- Name: idx_users_created_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_users_created_at ON public.users USING btree (created_at);

--
-- Name: idx_users_email; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_users_email ON public.users USING btree (email);

--
-- Name: idx_users_is_active; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_users_is_active ON public.users USING btree (is_active);

--
-- Name: idx_users_last_login_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_users_last_login_at ON public.users USING btree (last_login_at);

--
-- Name: idx_users_phone; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_users_phone ON public.users USING btree (phone);

--
-- Name: idx_users_referral_code; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_users_referral_code ON public.users USING btree (referral_code) WHERE (referral_code IS NOT NULL);

--
-- Name: idx_users_referred_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_users_referred_by ON public.users USING btree (referred_by) WHERE (referred_by IS NOT NULL);

--
-- Name: idx_users_role; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_users_role ON public.users USING btree (role);

--
-- Name: idx_users_wechat_openid; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_users_wechat_openid ON public.users USING btree (wechat_openid) WHERE (wechat_openid IS NOT NULL);

--
-- Name: idx_users_wechat_unionid; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_users_wechat_unionid ON public.users USING btree (wechat_unionid) WHERE (wechat_unionid IS NOT NULL);

--
-- Name: idx_verification_codes_contact; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_verification_codes_contact ON public.verification_codes USING btree (contact);

--
-- Name: idx_verification_codes_contact_type; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_verification_codes_contact_type ON public.verification_codes USING btree (contact, type);

--
-- Name: idx_verification_codes_created_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_verification_codes_created_at ON public.verification_codes USING btree (created_at);

--
-- Name: idx_verification_codes_expires_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_verification_codes_expires_at ON public.verification_codes USING btree (expires_at);

--
-- Name: idx_verification_codes_type; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_verification_codes_type ON public.verification_codes USING btree (type);

--
-- Name: idx_wechat_login_sessions_expires_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_wechat_login_sessions_expires_at ON public.wechat_login_sessions USING btree (expires_at);

--
-- Name: idx_wechat_login_sessions_session_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_wechat_login_sessions_session_id ON public.wechat_login_sessions USING btree (session_id);

--
-- Name: idx_wechat_login_sessions_short_session_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_wechat_login_sessions_short_session_id ON public.wechat_login_sessions USING btree (short_session_id);

--
-- Name: idx_wechat_login_sessions_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_wechat_login_sessions_status ON public.wechat_login_sessions USING btree (status);

--
-- Name: idx_wechat_login_sessions_type; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_wechat_login_sessions_type ON public.wechat_login_sessions USING btree (session_type);

--
-- Name: idx_wechat_login_sessions_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_wechat_login_sessions_user_id ON public.wechat_login_sessions USING btree (user_id);

--
-- Name: credit_transactions trigger_update_credit_transactions_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trigger_update_credit_transactions_updated_at BEFORE UPDATE ON public.credit_transactions FOR EACH ROW EXECUTE FUNCTION public.update_credit_transactions_updated_at();

--
-- Name: wechat_login_sessions trigger_update_wechat_login_sessions_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trigger_update_wechat_login_sessions_updated_at BEFORE UPDATE ON public.wechat_login_sessions FOR EACH ROW EXECUTE FUNCTION public.update_wechat_login_sessions_updated_at();

--
-- Name: user_accounts update_user_accounts_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER update_user_accounts_updated_at BEFORE UPDATE ON public.user_accounts FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

--
-- Name: users update_users_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER update_users_updated_at BEFORE UPDATE ON public.users FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

--
-- Name: wechat_login_sessions update_wechat_login_sessions_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER update_wechat_login_sessions_updated_at BEFORE UPDATE ON public.wechat_login_sessions FOR EACH ROW EXECUTE FUNCTION public.update_wechat_login_sessions_updated_at();

--
-- Name: admin_logs admin_logs_admin_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.admin_logs
    ADD CONSTRAINT admin_logs_admin_id_fkey FOREIGN KEY (admin_id) REFERENCES public.users(id) ON DELETE SET NULL;

--
-- Name: consumption_details consumption_details_topic_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.consumption_details
    ADD CONSTRAINT consumption_details_topic_id_fkey FOREIGN KEY (topic_id) REFERENCES public.topics(id) ON DELETE SET NULL;

--
-- Name: consumption_details consumption_details_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.consumption_details
    ADD CONSTRAINT consumption_details_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;

--
-- Name: content_moderation content_moderation_moderated_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.content_moderation
    ADD CONSTRAINT content_moderation_moderated_by_fkey FOREIGN KEY (moderated_by) REFERENCES public.users(id) ON DELETE SET NULL;

--
-- Name: content_moderation content_moderation_topic_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.content_moderation
    ADD CONSTRAINT content_moderation_topic_id_fkey FOREIGN KEY (topic_id) REFERENCES public.topics(id) ON DELETE CASCADE;

--
-- Name: content_moderation content_moderation_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.content_moderation
    ADD CONSTRAINT content_moderation_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;

--
-- Name: credit_transactions credit_transactions_admin_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.credit_transactions
    ADD CONSTRAINT credit_transactions_admin_user_id_fkey FOREIGN KEY (admin_user_id) REFERENCES public.users(id);

--
-- Name: credit_transactions credit_transactions_payment_order_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.credit_transactions
    ADD CONSTRAINT credit_transactions_payment_order_id_fkey FOREIGN KEY (payment_order_id) REFERENCES public.payment_orders(id);

--
-- Name: credit_transactions credit_transactions_referral_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.credit_transactions
    ADD CONSTRAINT credit_transactions_referral_user_id_fkey FOREIGN KEY (referral_user_id) REFERENCES public.users(id);

--
-- Name: credit_transactions credit_transactions_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.credit_transactions
    ADD CONSTRAINT credit_transactions_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;

--
-- Name: image_analyses image_analyses_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.image_analyses
    ADD CONSTRAINT image_analyses_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;

--
-- Name: payment_orders payment_orders_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.payment_orders
    ADD CONSTRAINT payment_orders_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;

--
-- Name: referral_records referral_records_referred_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.referral_records
    ADD CONSTRAINT referral_records_referred_id_fkey FOREIGN KEY (referred_id) REFERENCES public.users(id) ON DELETE CASCADE;

--
-- Name: referral_records referral_records_referrer_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.referral_records
    ADD CONSTRAINT referral_records_referrer_id_fkey FOREIGN KEY (referrer_id) REFERENCES public.users(id) ON DELETE CASCADE;

--
-- Name: session_ratings session_ratings_topic_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.session_ratings
    ADD CONSTRAINT session_ratings_topic_id_fkey FOREIGN KEY (topic_id) REFERENCES public.topics(id) ON DELETE CASCADE;

--
-- Name: session_ratings session_ratings_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.session_ratings
    ADD CONSTRAINT session_ratings_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE SET NULL;

--
-- Name: system_settings system_settings_updated_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.system_settings
    ADD CONSTRAINT system_settings_updated_by_fkey FOREIGN KEY (updated_by) REFERENCES public.users(id) ON DELETE SET NULL;

--
-- Name: topic_messages topic_messages_topic_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.topic_messages
    ADD CONSTRAINT topic_messages_topic_id_fkey FOREIGN KEY (topic_id) REFERENCES public.topics(id) ON DELETE CASCADE;

--
-- Name: topics topics_image_analysis_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.topics
    ADD CONSTRAINT topics_image_analysis_id_fkey FOREIGN KEY (image_analysis_id) REFERENCES public.image_analyses(id) ON DELETE CASCADE;

--
-- Name: topics topics_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.topics
    ADD CONSTRAINT topics_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;

--
-- Name: transaction_logs transaction_logs_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.transaction_logs
    ADD CONSTRAINT transaction_logs_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;

--
-- Name: user_abilities user_abilities_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_abilities
    ADD CONSTRAINT user_abilities_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;

--
-- Name: user_accounts user_accounts_referred_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_accounts
    ADD CONSTRAINT user_accounts_referred_by_fkey FOREIGN KEY (referred_by) REFERENCES public.users(id);

--
-- Name: user_accounts user_accounts_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_accounts
    ADD CONSTRAINT user_accounts_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;

--
-- Name: user_sessions user_sessions_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_sessions
    ADD CONSTRAINT user_sessions_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;

--
-- Name: user_stats user_stats_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_stats
    ADD CONSTRAINT user_stats_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;

--
-- Name: users users_referred_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_referred_by_fkey FOREIGN KEY (referred_by) REFERENCES public.users(id);

--
-- Name: wechat_login_sessions wechat_login_sessions_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.wechat_login_sessions
    ADD CONSTRAINT wechat_login_sessions_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;

--
-- PostgreSQL database dump complete
--
