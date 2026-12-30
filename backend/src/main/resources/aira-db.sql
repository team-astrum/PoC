--
-- PostgreSQL database dump
--

\restrict Z6HhpEaEOnQqnHvKCneRUyH4UejhrgdWcJNlvCtfn4liOIvC3BgUQgvQeP2FQzB

-- Dumped from database version 15.3
-- Dumped by pg_dump version 19.0

-- Started on 2026-12-30 18:26:27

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
-- TOC entry 866 (class 1247 OID 60696)
-- Name: azione_op; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.azione_op AS ENUM (
    'cr',
    'mo',
    'de'
);


--
-- TOC entry 917 (class 1247 OID 60973)
-- Name: smail; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.smail AS ENUM (
    'attesa',
    'elaborazione',
    'elaborata',
    'errore'
);


--
-- TOC entry 878 (class 1247 OID 60742)
-- Name: stato; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.stato AS ENUM (
    'attivo',
    'disattivo'
);


--
-- TOC entry 887 (class 1247 OID 60786)
-- Name: tiplog; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.tiplog AS ENUM (
    'er',
    'wa',
    'su'
);


--
-- TOC entry 920 (class 1247 OID 60982)
-- Name: tiprich; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.tiprich AS ENUM (
    'ticket',
    'appuntamento',
    'ordine'
);


--
-- TOC entry 254 (class 1255 OID 60703)
-- Name: update_tmpop(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.update_tmpop() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO 'public', 'pg_temp'
    AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        NEW."operazione" := COALESCE(NEW."operazione", 'cr');
        NEW."timestamp" := CURRENT_TIMESTAMP;
        RETURN NEW;
    END IF;

    IF TG_OP = 'UPDATE' THEN
        IF NEW."operazione" IS DISTINCT FROM OLD."operazione" AND NEW."operazione" = 'de' THEN
            NEW."operazione" := 'de';
        ELSIF OLD."operazione" = 'de' AND NEW."operazione" IS DISTINCT FROM 'mo' AND NEW."operazione" IS DISTINCT FROM 'cr' THEN
            -- Mantiene 'de' se il record era già disattivato e non viene esplicitamente riattivato/modificato
            NEW."operazione" := 'de';
        ELSE
            NEW."operazione" := COALESCE(NEW."operazione", 'mo');
            IF NEW."operazione" <> 'de' THEN
                NEW."operazione" := 'mo';
            END IF;
        END IF;

        NEW."timestamp" := CURRENT_TIMESTAMP;
        RETURN NEW;
    END IF;

    RETURN NEW;
END;
$$;


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- TOC entry 240 (class 1259 OID 61172)
-- Name: allegato; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.allegato (
    id bigint NOT NULL,
    nome character varying(255) NOT NULL,
    sha256 character(64) NOT NULL,
    estensione character varying(10) NOT NULL,
    dimensione bigint NOT NULL,
    percorso text NOT NULL,
    id_richiesta_email bigint,
    id_richiesta_whatsapp bigint,
    CONSTRAINT allegato_check CHECK ((num_nonnulls(id_richiesta_email, id_richiesta_whatsapp) = 1)),
    CONSTRAINT allegato_dimensione_check CHECK ((dimensione >= 0))
);


--
-- TOC entry 239 (class 1259 OID 61171)
-- Name: allegato_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.allegato ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.allegato_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 214 (class 1259 OID 60704)
-- Name: amministratore_aziendale; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.amministratore_aziendale (
    email character varying(50) NOT NULL,
    nome character varying(25) NOT NULL,
    cognome character varying(25) NOT NULL,
    pwd character varying(255) NOT NULL,
    pwd_temp boolean NOT NULL,
    "timestamp" timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    operazione public.azione_op DEFAULT 'cr'::public.azione_op NOT NULL,
    id_tenant bigint NOT NULL
);


--
-- TOC entry 231 (class 1259 OID 60866)
-- Name: amministratore_piattaforma; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.amministratore_piattaforma (
    email character varying(50) NOT NULL,
    nome character varying(25) NOT NULL,
    cognome character varying(25) NOT NULL,
    pwd character varying(255) NOT NULL,
    pwd_temp boolean NOT NULL
);


--
-- TOC entry 227 (class 1259 OID 60823)
-- Name: anagrafica; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.anagrafica (
    id bigint NOT NULL,
    denominazione character varying(255) NOT NULL,
    "CF/P.IVA" character varying(16) NOT NULL,
    telefono character varying(255),
    email character varying(255),
    telefono_hmac character varying(255),
    email_hmac character varying(255),
    CONSTRAINT anagrafica_check CHECK ((num_nonnulls(telefono, email) >= 1)),
    CONSTRAINT anagrafica_check1 CHECK (((telefono IS NULL) = (telefono_hmac IS NULL))),
    CONSTRAINT anagrafica_check2 CHECK (((email IS NULL) = (email_hmac IS NULL)))
);


--
-- TOC entry 226 (class 1259 OID 60822)
-- Name: anagrafica_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.anagrafica ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.anagrafica_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 225 (class 1259 OID 60815)
-- Name: appuntamento; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.appuntamento (
    id bigint NOT NULL,
    descrizione text NOT NULL,
    data date NOT NULL,
    ora time without time zone NOT NULL,
    testo_orig text NOT NULL,
    id_richiesta_email bigint,
    id_richiesta_whatsapp bigint,
    tipologia public.tiprich GENERATED ALWAYS AS ('appuntamento'::public.tiprich) STORED,
    CONSTRAINT appuntamento_check CHECK ((num_nonnulls(id_richiesta_email, id_richiesta_whatsapp) = 1))
);


--
-- TOC entry 224 (class 1259 OID 60814)
-- Name: appuntamento_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.appuntamento ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.appuntamento_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 220 (class 1259 OID 60765)
-- Name: canale_email; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.canale_email (
    id bigint NOT NULL,
    nome character varying(25) NOT NULL,
    stato public.stato DEFAULT 'disattivo'::public.stato NOT NULL,
    test_conn timestamp with time zone,
    esito_testconn boolean NOT NULL,
    email character varying(50) NOT NULL,
    pwd character varying(255) NOT NULL,
    cartelle json DEFAULT '["inbox"]'::json NOT NULL,
    host character varying(25) NOT NULL,
    porta integer DEFAULT 993 NOT NULL,
    frequenza_conn integer DEFAULT 600 NOT NULL,
    id_tenant bigint NOT NULL,
    CONSTRAINT canale_email_frequenza_conn_check CHECK (((frequenza_conn >= 60) AND (frequenza_conn <= 18000))),
    CONSTRAINT canale_email_porta_check CHECK ((porta = ANY (ARRAY[993, 143])))
);


--
-- TOC entry 219 (class 1259 OID 60763)
-- Name: canale_email_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.canale_email ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.canale_email_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 233 (class 1259 OID 60874)
-- Name: canale_whatsapp; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.canale_whatsapp (
    id bigint NOT NULL,
    nome character varying(25) NOT NULL,
    stato public.stato DEFAULT 'disattivo'::public.stato NOT NULL,
    test_conn timestamp with time zone,
    esito_testconn boolean NOT NULL,
    telefono character varying(13) NOT NULL,
    token_api character varying(255) NOT NULL,
    id_tenant bigint NOT NULL
);


--
-- TOC entry 232 (class 1259 OID 60872)
-- Name: canale_whatsapp_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.canale_whatsapp ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.canale_whatsapp_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 221 (class 1259 OID 60794)
-- Name: catalogo; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.catalogo (
    codice character varying(255) NOT NULL,
    descrizione text NOT NULL,
    prezzo numeric(12,2) NOT NULL,
    valuta character varying(3) NOT NULL,
    id_tenant bigint NOT NULL
);


--
-- TOC entry 228 (class 1259 OID 60836)
-- Name: cliente; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.cliente (
    id_tenant bigint NOT NULL,
    id_anagrafica bigint NOT NULL
);


--
-- TOC entry 230 (class 1259 OID 60853)
-- Name: log; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.log (
    id bigint NOT NULL,
    descrizione text NOT NULL,
    tipologia public.tiplog NOT NULL,
    "timestamp" timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    id_tenant bigint NOT NULL
);


--
-- TOC entry 229 (class 1259 OID 60851)
-- Name: log_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.log ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.log_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 234 (class 1259 OID 60889)
-- Name: op_canale; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.op_canale (
    email_amm character varying(50) NOT NULL,
    id_email bigint,
    id_whatsapp bigint,
    "timestamp" timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    operazione public.azione_op DEFAULT 'cr'::public.azione_op NOT NULL,
    tipo_canale text GENERATED ALWAYS AS (
CASE
    WHEN (id_email IS NOT NULL) THEN 'email'::text
    ELSE 'whatsapp'::text
END) STORED NOT NULL,
    id_canale bigint GENERATED ALWAYS AS (COALESCE(id_email, id_whatsapp)) STORED NOT NULL,
    id_tenant bigint NOT NULL,
    CONSTRAINT op_canale_un_solo_canale CHECK ((num_nonnulls(id_email, id_whatsapp) = 1))
);


--
-- TOC entry 216 (class 1259 OID 60723)
-- Name: op_operatore; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.op_operatore (
    email_amm character varying(50) NOT NULL,
    email_op character varying(50) NOT NULL,
    "timestamp" timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    operazione public.azione_op DEFAULT 'cr'::public.azione_op NOT NULL,
    id_tenant bigint NOT NULL
);


--
-- TOC entry 242 (class 1259 OID 61269)
-- Name: op_richiesta; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.op_richiesta (
    email_op character varying(50),
    email_amm character varying(50),
    id_richiesta_email bigint,
    id_richiesta_whatsapp bigint,
    "timestamp" timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    operazione public.azione_op DEFAULT 'cr'::public.azione_op NOT NULL,
    tipo_utente text GENERATED ALWAYS AS (
CASE
    WHEN (email_op IS NOT NULL) THEN 'operatore'::text
    ELSE 'amm_aziendale'::text
END) STORED NOT NULL,
    email_utente character varying(50) GENERATED ALWAYS AS (COALESCE(email_op, email_amm)) STORED NOT NULL,
    tipo_richiesta text GENERATED ALWAYS AS (
CASE
    WHEN (id_richiesta_email IS NOT NULL) THEN 'email'::text
    ELSE 'whatsapp'::text
END) STORED NOT NULL,
    id_richiesta bigint GENERATED ALWAYS AS (COALESCE(id_richiesta_email, id_richiesta_whatsapp)) STORED NOT NULL,
    id_tenant bigint NOT NULL,
    CONSTRAINT op_richiesta_check CHECK ((num_nonnulls(email_op, email_amm) = 1)),
    CONSTRAINT op_richiesta_check1 CHECK ((num_nonnulls(id_richiesta_email, id_richiesta_whatsapp) = 1))
);


--
-- TOC entry 215 (class 1259 OID 60712)
-- Name: operatore; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.operatore (
    email character varying(50) NOT NULL,
    nome character varying(25) NOT NULL,
    cognome character varying(25) NOT NULL,
    pwd character varying(255) NOT NULL,
    pwd_temp boolean NOT NULL,
    id_tenant bigint NOT NULL
);


--
-- TOC entry 241 (class 1259 OID 61232)
-- Name: ordine; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ordine (
    id_richiesta_email bigint,
    id_richiesta_whatsapp bigint,
    codice character varying(255) NOT NULL,
    id_tenant bigint NOT NULL,
    quantita integer NOT NULL,
    tipologia public.tiprich GENERATED ALWAYS AS ('ordine'::public.tiprich) STORED,
    tipo_richiesta text GENERATED ALWAYS AS (
CASE
    WHEN (id_richiesta_email IS NOT NULL) THEN 'email'::text
    ELSE 'whatsapp'::text
END) STORED NOT NULL,
    id_richiesta bigint GENERATED ALWAYS AS (COALESCE(id_richiesta_email, id_richiesta_whatsapp)) STORED NOT NULL,
    CONSTRAINT ordine_check CHECK ((num_nonnulls(id_richiesta_email, id_richiesta_whatsapp) = 1)),
    CONSTRAINT ordine_quantita_check CHECK ((quantita > 0))
);


--
-- TOC entry 236 (class 1259 OID 60996)
-- Name: richieste_email; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.richieste_email (
    id bigint NOT NULL,
    titolo character varying(255) NOT NULL,
    testo_orig text,
    testo_elab text,
    livello_conf integer,
    spam boolean NOT NULL,
    stato public.smail DEFAULT 'attesa'::public.smail NOT NULL,
    tipologia public.tiprich DEFAULT 'ticket'::public.tiprich NOT NULL,
    oggetto character varying(255) NOT NULL,
    id_email bigint NOT NULL,
    id_tenant bigint NOT NULL,
    id_anagrafica bigint NOT NULL,
    CONSTRAINT richieste_email_elaborata_completa CHECK (((stato <> 'elaborata'::public.smail) OR ((testo_elab IS NOT NULL) AND (livello_conf IS NOT NULL)))),
    CONSTRAINT richieste_email_livello_conf_check CHECK (((livello_conf >= 1) AND (livello_conf <= 10)))
);


--
-- TOC entry 235 (class 1259 OID 60989)
-- Name: richieste_email_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.richieste_email ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.richieste_email_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 238 (class 1259 OID 61042)
-- Name: richieste_whatsapp; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.richieste_whatsapp (
    id bigint NOT NULL,
    titolo character varying(255) NOT NULL,
    testo_orig text,
    testo_elab text,
    livello_conf integer,
    spam boolean NOT NULL,
    stato public.smail DEFAULT 'attesa'::public.smail NOT NULL,
    tipologia public.tiprich DEFAULT 'ticket'::public.tiprich NOT NULL,
    id_whatsapp bigint NOT NULL,
    id_tenant bigint NOT NULL,
    id_anagrafica bigint NOT NULL,
    CONSTRAINT richieste_whatsapp_elaborata_completa CHECK (((stato <> 'elaborata'::public.smail) OR ((testo_elab IS NOT NULL) AND (livello_conf IS NOT NULL)))),
    CONSTRAINT richieste_whatsapp_livello_conf_check CHECK (((livello_conf >= 1) AND (livello_conf <= 10)))
);


--
-- TOC entry 237 (class 1259 OID 61036)
-- Name: richieste_whatsapp_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.richieste_whatsapp ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.richieste_whatsapp_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 218 (class 1259 OID 60748)
-- Name: tenant; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.tenant (
    id bigint NOT NULL,
    nome character varying(25) NOT NULL,
    stato public.stato DEFAULT 'disattivo'::public.stato NOT NULL,
    "timestamp" timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    operazione public.azione_op DEFAULT 'cr'::public.azione_op NOT NULL
);


--
-- TOC entry 217 (class 1259 OID 60747)
-- Name: tenant_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.tenant ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.tenant_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 223 (class 1259 OID 60807)
-- Name: ticket; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ticket (
    id bigint NOT NULL,
    testo_orig text NOT NULL,
    testo_elab text NOT NULL,
    id_richiesta_email bigint,
    id_richiesta_whatsapp bigint,
    tipologia public.tiprich GENERATED ALWAYS AS ('ticket'::public.tiprich) STORED,
    CONSTRAINT ticket_check CHECK ((num_nonnulls(id_richiesta_email, id_richiesta_whatsapp) = 1))
);


--
-- TOC entry 222 (class 1259 OID 60806)
-- Name: ticket_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.ticket ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.ticket_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 3387 (class 2606 OID 61180)
-- Name: allegato allegato_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.allegato
    ADD CONSTRAINT allegato_pkey PRIMARY KEY (id);


--
-- TOC entry 3321 (class 2606 OID 61326)
-- Name: amministratore_aziendale amministratore_aziendale_email_id_tenant_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.amministratore_aziendale
    ADD CONSTRAINT amministratore_aziendale_email_id_tenant_key UNIQUE (email, id_tenant);


--
-- TOC entry 3323 (class 2606 OID 60710)
-- Name: amministratore_aziendale amministratore_aziendale_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.amministratore_aziendale
    ADD CONSTRAINT amministratore_aziendale_pkey PRIMARY KEY (email);


--
-- TOC entry 3365 (class 2606 OID 60870)
-- Name: amministratore_piattaforma amministratore_piattaforma_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.amministratore_piattaforma
    ADD CONSTRAINT amministratore_piattaforma_pkey PRIMARY KEY (email);


--
-- TOC entry 3353 (class 2606 OID 60829)
-- Name: anagrafica anagrafica_CF/P.IVA_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.anagrafica
    ADD CONSTRAINT "anagrafica_CF/P.IVA_key" UNIQUE ("CF/P.IVA");


--
-- TOC entry 3355 (class 2606 OID 61168)
-- Name: anagrafica anagrafica_email_hmac_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.anagrafica
    ADD CONSTRAINT anagrafica_email_hmac_key UNIQUE (email_hmac);


--
-- TOC entry 3357 (class 2606 OID 60827)
-- Name: anagrafica anagrafica_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.anagrafica
    ADD CONSTRAINT anagrafica_pkey PRIMARY KEY (id);


--
-- TOC entry 3359 (class 2606 OID 61170)
-- Name: anagrafica anagrafica_telefono_hmac_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.anagrafica
    ADD CONSTRAINT anagrafica_telefono_hmac_key UNIQUE (telefono_hmac);


--
-- TOC entry 3347 (class 2606 OID 61145)
-- Name: appuntamento appuntamento_id_richiesta_email_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.appuntamento
    ADD CONSTRAINT appuntamento_id_richiesta_email_key UNIQUE (id_richiesta_email);


--
-- TOC entry 3349 (class 2606 OID 61147)
-- Name: appuntamento appuntamento_id_richiesta_whatsapp_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.appuntamento
    ADD CONSTRAINT appuntamento_id_richiesta_whatsapp_key UNIQUE (id_richiesta_whatsapp);


--
-- TOC entry 3351 (class 2606 OID 60821)
-- Name: appuntamento appuntamento_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.appuntamento
    ADD CONSTRAINT appuntamento_pkey PRIMARY KEY (id);


--
-- TOC entry 3333 (class 2606 OID 60779)
-- Name: canale_email canale_email_email_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.canale_email
    ADD CONSTRAINT canale_email_email_key UNIQUE (email);


--
-- TOC entry 3335 (class 2606 OID 61307)
-- Name: canale_email canale_email_id_id_tenant_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.canale_email
    ADD CONSTRAINT canale_email_id_id_tenant_key UNIQUE (id, id_tenant);


--
-- TOC entry 3337 (class 2606 OID 60777)
-- Name: canale_email canale_email_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.canale_email
    ADD CONSTRAINT canale_email_pkey PRIMARY KEY (id);


--
-- TOC entry 3367 (class 2606 OID 61309)
-- Name: canale_whatsapp canale_whatsapp_id_id_tenant_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.canale_whatsapp
    ADD CONSTRAINT canale_whatsapp_id_id_tenant_key UNIQUE (id, id_tenant);


--
-- TOC entry 3369 (class 2606 OID 60879)
-- Name: canale_whatsapp canale_whatsapp_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.canale_whatsapp
    ADD CONSTRAINT canale_whatsapp_pkey PRIMARY KEY (id);


--
-- TOC entry 3371 (class 2606 OID 60881)
-- Name: canale_whatsapp canale_whatsapp_telefono_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.canale_whatsapp
    ADD CONSTRAINT canale_whatsapp_telefono_key UNIQUE (telefono);


--
-- TOC entry 3339 (class 2606 OID 60800)
-- Name: catalogo catalogo_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.catalogo
    ADD CONSTRAINT catalogo_pkey PRIMARY KEY (codice, id_tenant);


--
-- TOC entry 3361 (class 2606 OID 60840)
-- Name: cliente cliente_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cliente
    ADD CONSTRAINT cliente_pkey PRIMARY KEY (id_tenant, id_anagrafica);


--
-- TOC entry 3363 (class 2606 OID 60860)
-- Name: log log_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.log
    ADD CONSTRAINT log_pkey PRIMARY KEY (id);


--
-- TOC entry 3373 (class 2606 OID 61093)
-- Name: op_canale op_canale_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.op_canale
    ADD CONSTRAINT op_canale_pkey PRIMARY KEY (email_amm, "timestamp", tipo_canale, id_canale);


--
-- TOC entry 3329 (class 2606 OID 61096)
-- Name: op_operatore op_operatore_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.op_operatore
    ADD CONSTRAINT op_operatore_pkey PRIMARY KEY (email_amm, email_op, "timestamp");


--
-- TOC entry 3391 (class 2606 OID 61283)
-- Name: op_richiesta op_richiesta_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.op_richiesta
    ADD CONSTRAINT op_richiesta_pkey PRIMARY KEY (tipo_utente, email_utente, tipo_richiesta, id_richiesta, "timestamp");


--
-- TOC entry 3325 (class 2606 OID 61328)
-- Name: operatore operatore_email_id_tenant_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.operatore
    ADD CONSTRAINT operatore_email_id_tenant_key UNIQUE (email, id_tenant);


--
-- TOC entry 3327 (class 2606 OID 60716)
-- Name: operatore operatore_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.operatore
    ADD CONSTRAINT operatore_pkey PRIMARY KEY (email);


--
-- TOC entry 3389 (class 2606 OID 61243)
-- Name: ordine ordine_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ordine
    ADD CONSTRAINT ordine_pkey PRIMARY KEY (tipo_richiesta, id_richiesta, codice);


--
-- TOC entry 3375 (class 2606 OID 61219)
-- Name: richieste_email richieste_email_id_id_tenant_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.richieste_email
    ADD CONSTRAINT richieste_email_id_id_tenant_key UNIQUE (id, id_tenant);


--
-- TOC entry 3377 (class 2606 OID 61116)
-- Name: richieste_email richieste_email_id_tipologia_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.richieste_email
    ADD CONSTRAINT richieste_email_id_tipologia_key UNIQUE (id, tipologia);


--
-- TOC entry 3379 (class 2606 OID 61005)
-- Name: richieste_email richieste_email_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.richieste_email
    ADD CONSTRAINT richieste_email_pkey PRIMARY KEY (id);


--
-- TOC entry 3381 (class 2606 OID 61221)
-- Name: richieste_whatsapp richieste_whatsapp_id_id_tenant_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.richieste_whatsapp
    ADD CONSTRAINT richieste_whatsapp_id_id_tenant_key UNIQUE (id, id_tenant);


--
-- TOC entry 3383 (class 2606 OID 61118)
-- Name: richieste_whatsapp richieste_whatsapp_id_tipologia_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.richieste_whatsapp
    ADD CONSTRAINT richieste_whatsapp_id_tipologia_key UNIQUE (id, tipologia);


--
-- TOC entry 3385 (class 2606 OID 61051)
-- Name: richieste_whatsapp richieste_whatsapp_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.richieste_whatsapp
    ADD CONSTRAINT richieste_whatsapp_pkey PRIMARY KEY (id);


--
-- TOC entry 3331 (class 2606 OID 60755)
-- Name: tenant tenant_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tenant
    ADD CONSTRAINT tenant_pkey PRIMARY KEY (id);


--
-- TOC entry 3341 (class 2606 OID 61121)
-- Name: ticket ticket_id_richiesta_email_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ticket
    ADD CONSTRAINT ticket_id_richiesta_email_key UNIQUE (id_richiesta_email);


--
-- TOC entry 3343 (class 2606 OID 61123)
-- Name: ticket ticket_id_richiesta_whatsapp_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ticket
    ADD CONSTRAINT ticket_id_richiesta_whatsapp_key UNIQUE (id_richiesta_whatsapp);


--
-- TOC entry 3345 (class 2606 OID 60813)
-- Name: ticket ticket_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ticket
    ADD CONSTRAINT ticket_pkey PRIMARY KEY (id);


--
-- TOC entry 3439 (class 2620 OID 60711)
-- Name: amministratore_aziendale trg_amm_aziendale_ultimaop; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_amm_aziendale_ultimaop BEFORE INSERT OR UPDATE ON public.amministratore_aziendale FOR EACH ROW EXECUTE FUNCTION public.update_tmpop();


--
-- TOC entry 3442 (class 2620 OID 60909)
-- Name: op_canale trg_op_channel; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_op_channel BEFORE INSERT OR UPDATE ON public.op_canale FOR EACH ROW EXECUTE FUNCTION public.update_tmpop();


--
-- TOC entry 3440 (class 2620 OID 60740)
-- Name: op_operatore trg_op_operator; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_op_operator BEFORE INSERT OR UPDATE ON public.op_operatore FOR EACH ROW EXECUTE FUNCTION public.update_tmpop();


--
-- TOC entry 3443 (class 2620 OID 61304)
-- Name: op_richiesta trg_op_richiesta; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_op_richiesta BEFORE INSERT OR UPDATE ON public.op_richiesta FOR EACH ROW EXECUTE FUNCTION public.update_tmpop();


--
-- TOC entry 3441 (class 2620 OID 60756)
-- Name: tenant trg_tenant; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_tenant BEFORE INSERT OR UPDATE ON public.tenant FOR EACH ROW EXECUTE FUNCTION public.update_tmpop();


--
-- TOC entry 3424 (class 2606 OID 61181)
-- Name: allegato allegato_id_richiesta_email_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.allegato
    ADD CONSTRAINT allegato_id_richiesta_email_fkey FOREIGN KEY (id_richiesta_email) REFERENCES public.richieste_email(id);


--
-- TOC entry 3425 (class 2606 OID 61186)
-- Name: allegato allegato_id_richiesta_whatsapp_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.allegato
    ADD CONSTRAINT allegato_id_richiesta_whatsapp_fkey FOREIGN KEY (id_richiesta_whatsapp) REFERENCES public.richieste_whatsapp(id);


--
-- TOC entry 3392 (class 2606 OID 61102)
-- Name: amministratore_aziendale amministratore_aziendale_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.amministratore_aziendale
    ADD CONSTRAINT amministratore_aziendale_fkey FOREIGN KEY (id_tenant) REFERENCES public.tenant(id);


--
-- TOC entry 3402 (class 2606 OID 61149)
-- Name: appuntamento appuntamento_id_richiesta_email_tipologia_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.appuntamento
    ADD CONSTRAINT appuntamento_id_richiesta_email_tipologia_fkey FOREIGN KEY (id_richiesta_email, tipologia) REFERENCES public.richieste_email(id, tipologia);


--
-- TOC entry 3403 (class 2606 OID 61154)
-- Name: appuntamento appuntamento_id_richiesta_whatsapp_tipologia_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.appuntamento
    ADD CONSTRAINT appuntamento_id_richiesta_whatsapp_tipologia_fkey FOREIGN KEY (id_richiesta_whatsapp, tipologia) REFERENCES public.richieste_whatsapp(id, tipologia);


--
-- TOC entry 3398 (class 2606 OID 60780)
-- Name: canale_email canale_email_id_tenant_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.canale_email
    ADD CONSTRAINT canale_email_id_tenant_fkey FOREIGN KEY (id_tenant) REFERENCES public.tenant(id);


--
-- TOC entry 3407 (class 2606 OID 60882)
-- Name: canale_whatsapp canale_whatsapp_id_tenant_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.canale_whatsapp
    ADD CONSTRAINT canale_whatsapp_id_tenant_fkey FOREIGN KEY (id_tenant) REFERENCES public.tenant(id);


--
-- TOC entry 3399 (class 2606 OID 60801)
-- Name: catalogo catalogo_id_tenant_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.catalogo
    ADD CONSTRAINT catalogo_id_tenant_fkey FOREIGN KEY (id_tenant) REFERENCES public.tenant(id);


--
-- TOC entry 3404 (class 2606 OID 60846)
-- Name: cliente cliente_id_anagrafica_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cliente
    ADD CONSTRAINT cliente_id_anagrafica_fkey FOREIGN KEY (id_anagrafica) REFERENCES public.anagrafica(id);


--
-- TOC entry 3405 (class 2606 OID 60841)
-- Name: cliente cliente_id_tenant_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cliente
    ADD CONSTRAINT cliente_id_tenant_fkey FOREIGN KEY (id_tenant) REFERENCES public.tenant(id);


--
-- TOC entry 3406 (class 2606 OID 60861)
-- Name: log log_id_tenant_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.log
    ADD CONSTRAINT log_id_tenant_fkey FOREIGN KEY (id_tenant) REFERENCES public.tenant(id);


--
-- TOC entry 3408 (class 2606 OID 60894)
-- Name: op_canale op_canale_email_amm_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.op_canale
    ADD CONSTRAINT op_canale_email_amm_fkey FOREIGN KEY (email_amm) REFERENCES public.amministratore_aziendale(email);


--
-- TOC entry 3409 (class 2606 OID 61334)
-- Name: op_canale op_canale_email_amm_id_tenant_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.op_canale
    ADD CONSTRAINT op_canale_email_amm_id_tenant_fkey FOREIGN KEY (email_amm, id_tenant) REFERENCES public.amministratore_aziendale(email, id_tenant);


--
-- TOC entry 3410 (class 2606 OID 60899)
-- Name: op_canale op_canale_id_email_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.op_canale
    ADD CONSTRAINT op_canale_id_email_fkey FOREIGN KEY (id_email) REFERENCES public.canale_email(id);


--
-- TOC entry 3411 (class 2606 OID 61339)
-- Name: op_canale op_canale_id_email_id_tenant_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.op_canale
    ADD CONSTRAINT op_canale_id_email_id_tenant_fkey FOREIGN KEY (id_email, id_tenant) REFERENCES public.canale_email(id, id_tenant);


--
-- TOC entry 3412 (class 2606 OID 60904)
-- Name: op_canale op_canale_id_whatsapp_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.op_canale
    ADD CONSTRAINT op_canale_id_whatsapp_fkey FOREIGN KEY (id_whatsapp) REFERENCES public.canale_whatsapp(id);


--
-- TOC entry 3413 (class 2606 OID 61344)
-- Name: op_canale op_canale_id_whatsapp_id_tenant_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.op_canale
    ADD CONSTRAINT op_canale_id_whatsapp_id_tenant_fkey FOREIGN KEY (id_whatsapp, id_tenant) REFERENCES public.canale_whatsapp(id, id_tenant);


--
-- TOC entry 3394 (class 2606 OID 60730)
-- Name: op_operatore op_operatore_email_amm_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.op_operatore
    ADD CONSTRAINT op_operatore_email_amm_fkey FOREIGN KEY (email_amm) REFERENCES public.amministratore_aziendale(email);


--
-- TOC entry 3395 (class 2606 OID 61369)
-- Name: op_operatore op_operatore_email_amm_id_tenant_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.op_operatore
    ADD CONSTRAINT op_operatore_email_amm_id_tenant_fkey FOREIGN KEY (email_amm, id_tenant) REFERENCES public.amministratore_aziendale(email, id_tenant);


--
-- TOC entry 3396 (class 2606 OID 60735)
-- Name: op_operatore op_operatore_email_op_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.op_operatore
    ADD CONSTRAINT op_operatore_email_op_fkey FOREIGN KEY (email_op) REFERENCES public.operatore(email);


--
-- TOC entry 3397 (class 2606 OID 61374)
-- Name: op_operatore op_operatore_email_op_id_tenant_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.op_operatore
    ADD CONSTRAINT op_operatore_email_op_id_tenant_fkey FOREIGN KEY (email_op, id_tenant) REFERENCES public.operatore(email, id_tenant);


--
-- TOC entry 3431 (class 2606 OID 61289)
-- Name: op_richiesta op_richiesta_email_amm_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.op_richiesta
    ADD CONSTRAINT op_richiesta_email_amm_fkey FOREIGN KEY (email_amm) REFERENCES public.amministratore_aziendale(email);


--
-- TOC entry 3432 (class 2606 OID 61349)
-- Name: op_richiesta op_richiesta_email_amm_id_tenant_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.op_richiesta
    ADD CONSTRAINT op_richiesta_email_amm_id_tenant_fkey FOREIGN KEY (email_amm, id_tenant) REFERENCES public.amministratore_aziendale(email, id_tenant);


--
-- TOC entry 3433 (class 2606 OID 61284)
-- Name: op_richiesta op_richiesta_email_op_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.op_richiesta
    ADD CONSTRAINT op_richiesta_email_op_fkey FOREIGN KEY (email_op) REFERENCES public.operatore(email);


--
-- TOC entry 3434 (class 2606 OID 61354)
-- Name: op_richiesta op_richiesta_email_op_id_tenant_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.op_richiesta
    ADD CONSTRAINT op_richiesta_email_op_id_tenant_fkey FOREIGN KEY (email_op, id_tenant) REFERENCES public.operatore(email, id_tenant);


--
-- TOC entry 3435 (class 2606 OID 61294)
-- Name: op_richiesta op_richiesta_id_richiesta_email_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.op_richiesta
    ADD CONSTRAINT op_richiesta_id_richiesta_email_fkey FOREIGN KEY (id_richiesta_email) REFERENCES public.richieste_email(id);


--
-- TOC entry 3436 (class 2606 OID 61359)
-- Name: op_richiesta op_richiesta_id_richiesta_email_id_tenant_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.op_richiesta
    ADD CONSTRAINT op_richiesta_id_richiesta_email_id_tenant_fkey FOREIGN KEY (id_richiesta_email, id_tenant) REFERENCES public.richieste_email(id, id_tenant);


--
-- TOC entry 3437 (class 2606 OID 61299)
-- Name: op_richiesta op_richiesta_id_richiesta_whatsapp_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.op_richiesta
    ADD CONSTRAINT op_richiesta_id_richiesta_whatsapp_fkey FOREIGN KEY (id_richiesta_whatsapp) REFERENCES public.richieste_whatsapp(id);


--
-- TOC entry 3438 (class 2606 OID 61364)
-- Name: op_richiesta op_richiesta_id_richiesta_whatsapp_id_tenant_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.op_richiesta
    ADD CONSTRAINT op_richiesta_id_richiesta_whatsapp_id_tenant_fkey FOREIGN KEY (id_richiesta_whatsapp, id_tenant) REFERENCES public.richieste_whatsapp(id, id_tenant);


--
-- TOC entry 3393 (class 2606 OID 61329)
-- Name: operatore operatore_id_tenant_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.operatore
    ADD CONSTRAINT operatore_id_tenant_fkey FOREIGN KEY (id_tenant) REFERENCES public.tenant(id);


--
-- TOC entry 3426 (class 2606 OID 61244)
-- Name: ordine ordine_codice_id_tenant_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ordine
    ADD CONSTRAINT ordine_codice_id_tenant_fkey FOREIGN KEY (codice, id_tenant) REFERENCES public.catalogo(codice, id_tenant);


--
-- TOC entry 3427 (class 2606 OID 61259)
-- Name: ordine ordine_id_richiesta_email_id_tenant_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ordine
    ADD CONSTRAINT ordine_id_richiesta_email_id_tenant_fkey FOREIGN KEY (id_richiesta_email, id_tenant) REFERENCES public.richieste_email(id, id_tenant);


--
-- TOC entry 3428 (class 2606 OID 61249)
-- Name: ordine ordine_id_richiesta_email_tipologia_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ordine
    ADD CONSTRAINT ordine_id_richiesta_email_tipologia_fkey FOREIGN KEY (id_richiesta_email, tipologia) REFERENCES public.richieste_email(id, tipologia);


--
-- TOC entry 3429 (class 2606 OID 61264)
-- Name: ordine ordine_id_richiesta_whatsapp_id_tenant_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ordine
    ADD CONSTRAINT ordine_id_richiesta_whatsapp_id_tenant_fkey FOREIGN KEY (id_richiesta_whatsapp, id_tenant) REFERENCES public.richieste_whatsapp(id, id_tenant);


--
-- TOC entry 3430 (class 2606 OID 61254)
-- Name: ordine ordine_id_richiesta_whatsapp_tipologia_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ordine
    ADD CONSTRAINT ordine_id_richiesta_whatsapp_tipologia_fkey FOREIGN KEY (id_richiesta_whatsapp, tipologia) REFERENCES public.richieste_whatsapp(id, tipologia);


--
-- TOC entry 3414 (class 2606 OID 61021)
-- Name: richieste_email richieste_email_id_anagrafica_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.richieste_email
    ADD CONSTRAINT richieste_email_id_anagrafica_fkey FOREIGN KEY (id_anagrafica) REFERENCES public.anagrafica(id);


--
-- TOC entry 3415 (class 2606 OID 61006)
-- Name: richieste_email richieste_email_id_email_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.richieste_email
    ADD CONSTRAINT richieste_email_id_email_fkey FOREIGN KEY (id_email) REFERENCES public.canale_email(id);


--
-- TOC entry 3416 (class 2606 OID 61310)
-- Name: richieste_email richieste_email_id_email_id_tenant_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.richieste_email
    ADD CONSTRAINT richieste_email_id_email_id_tenant_fkey FOREIGN KEY (id_email, id_tenant) REFERENCES public.canale_email(id, id_tenant);


--
-- TOC entry 3417 (class 2606 OID 61016)
-- Name: richieste_email richieste_email_id_tenant_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.richieste_email
    ADD CONSTRAINT richieste_email_id_tenant_fkey FOREIGN KEY (id_tenant) REFERENCES public.tenant(id);


--
-- TOC entry 3418 (class 2606 OID 61222)
-- Name: richieste_email richieste_email_id_tenant_id_anagrafica_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.richieste_email
    ADD CONSTRAINT richieste_email_id_tenant_id_anagrafica_fkey FOREIGN KEY (id_tenant, id_anagrafica) REFERENCES public.cliente(id_tenant, id_anagrafica);


--
-- TOC entry 3419 (class 2606 OID 61062)
-- Name: richieste_whatsapp richieste_whatsapp_id_anagrafica_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.richieste_whatsapp
    ADD CONSTRAINT richieste_whatsapp_id_anagrafica_fkey FOREIGN KEY (id_anagrafica) REFERENCES public.anagrafica(id);


--
-- TOC entry 3420 (class 2606 OID 61057)
-- Name: richieste_whatsapp richieste_whatsapp_id_tenant_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.richieste_whatsapp
    ADD CONSTRAINT richieste_whatsapp_id_tenant_fkey FOREIGN KEY (id_tenant) REFERENCES public.tenant(id);


--
-- TOC entry 3421 (class 2606 OID 61227)
-- Name: richieste_whatsapp richieste_whatsapp_id_tenant_id_anagrafica_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.richieste_whatsapp
    ADD CONSTRAINT richieste_whatsapp_id_tenant_id_anagrafica_fkey FOREIGN KEY (id_tenant, id_anagrafica) REFERENCES public.cliente(id_tenant, id_anagrafica);


--
-- TOC entry 3422 (class 2606 OID 61052)
-- Name: richieste_whatsapp richieste_whatsapp_id_whatsapp_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.richieste_whatsapp
    ADD CONSTRAINT richieste_whatsapp_id_whatsapp_fkey FOREIGN KEY (id_whatsapp) REFERENCES public.canale_whatsapp(id);


--
-- TOC entry 3423 (class 2606 OID 61315)
-- Name: richieste_whatsapp richieste_whatsapp_id_whatsapp_id_tenant_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.richieste_whatsapp
    ADD CONSTRAINT richieste_whatsapp_id_whatsapp_id_tenant_fkey FOREIGN KEY (id_whatsapp, id_tenant) REFERENCES public.canale_whatsapp(id, id_tenant);


--
-- TOC entry 3400 (class 2606 OID 61125)
-- Name: ticket ticket_id_richiesta_email_tipologia_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ticket
    ADD CONSTRAINT ticket_id_richiesta_email_tipologia_fkey FOREIGN KEY (id_richiesta_email, tipologia) REFERENCES public.richieste_email(id, tipologia);


--
-- TOC entry 3401 (class 2606 OID 61130)
-- Name: ticket ticket_id_richiesta_whatsapp_tipologia_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ticket
    ADD CONSTRAINT ticket_id_richiesta_whatsapp_tipologia_fkey FOREIGN KEY (id_richiesta_whatsapp, tipologia) REFERENCES public.richieste_whatsapp(id, tipologia);


-- Completed on 2026-12-30 18:26:28

--
-- PostgreSQL database dump complete
--

\unrestrict Z6HhpEaEOnQqnHvKCneRUyH4UejhrgdWcJNlvCtfn4liOIvC3BgUQgvQeP2FQzB

