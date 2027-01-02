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
-- Name: public; Type: SCHEMA; Schema: -; Owner: -
--

-- *not* creating schema, since initdb creates it


--
-- Name: SCHEMA public; Type: COMMENT; Schema: -; Owner: -
--

COMMENT ON SCHEMA public IS '';


--
-- Name: prevent_audit_event_mutation(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.prevent_audit_event_mutation() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  RAISE EXCEPTION
    'Audit events are immutable: UPDATE and DELETE are prohibited.';
END;
$$;


--
-- Name: prevent_donation_request_event_mutation(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.prevent_donation_request_event_mutation() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  RAISE EXCEPTION
    'Donation request events are immutable: UPDATE and DELETE are prohibited.';
END;
$$;


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: ar_internal_metadata; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ar_internal_metadata (
    key character varying NOT NULL,
    value character varying,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: audit_events; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.audit_events (
    id bigint NOT NULL,
    auditable_type character varying NOT NULL,
    auditable_id bigint NOT NULL,
    action character varying NOT NULL,
    actor_id bigint NOT NULL,
    actor_name character varying NOT NULL,
    actor_email character varying NOT NULL,
    reason text NOT NULL,
    metadata jsonb DEFAULT '{}'::jsonb NOT NULL,
    event_hash character varying,
    fabric_tx_id character varying,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT check_audit_events_action CHECK (((action)::text = ANY ((ARRAY['archived'::character varying, 'restored'::character varying])::text[])))
);


--
-- Name: audit_events_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.audit_events_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: audit_events_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.audit_events_id_seq OWNED BY public.audit_events.id;


--
-- Name: donation_request_events; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.donation_request_events (
    id bigint NOT NULL,
    donation_request_id bigint NOT NULL,
    event_type character varying NOT NULL,
    description text,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT check_donation_request_events_event_type CHECK (((event_type)::text = ANY ((ARRAY['created'::character varying, 'confirmed'::character varying, 'rejected'::character varying])::text[])))
);


--
-- Name: donation_request_events_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.donation_request_events_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: donation_request_events_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.donation_request_events_id_seq OWNED BY public.donation_request_events.id;


--
-- Name: donation_requests; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.donation_requests (
    id bigint NOT NULL,
    orphanage_id bigint NOT NULL,
    request_code character varying NOT NULL,
    donor_name character varying NOT NULL,
    donor_email character varying,
    proposed_amount numeric(15,2) NOT NULL,
    status character varying DEFAULT 'pending'::character varying NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    donation_date date,
    payment_method character varying,
    description text,
    deleted_at timestamp(6) without time zone,
    deletion_reason text,
    deleted_by_id bigint,
    CONSTRAINT check_donation_requests_payment_method CHECK (((payment_method IS NULL) OR ((payment_method)::text = ANY ((ARRAY['transfer'::character varying, 'cash'::character varying, 'e_wallet'::character varying, 'other'::character varying])::text[])))),
    CONSTRAINT check_donation_requests_proposed_amount_positive CHECK ((proposed_amount > (0)::numeric)),
    CONSTRAINT check_donation_requests_soft_delete_consistency CHECK ((((deleted_at IS NULL) AND (deleted_by_id IS NULL) AND (deletion_reason IS NULL)) OR ((deleted_at IS NOT NULL) AND (deleted_by_id IS NOT NULL) AND (deletion_reason IS NOT NULL) AND (length(TRIM(BOTH FROM deletion_reason)) > 0)))),
    CONSTRAINT check_donation_requests_status CHECK (((status)::text = ANY ((ARRAY['pending'::character varying, 'confirmed'::character varying, 'rejected'::character varying])::text[])))
);


--
-- Name: donation_requests_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.donation_requests_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: donation_requests_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.donation_requests_id_seq OWNED BY public.donation_requests.id;


--
-- Name: donations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.donations (
    id bigint NOT NULL,
    orphanage_id bigint NOT NULL,
    donation_code character varying NOT NULL,
    donor_name character varying NOT NULL,
    donor_email character varying,
    amount numeric(15,2) NOT NULL,
    donation_date date NOT NULL,
    payment_method character varying NOT NULL,
    description text,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    donation_request_id bigint,
    deleted_at timestamp(6) without time zone,
    deletion_reason text,
    deleted_by_id bigint,
    CONSTRAINT check_donations_payment_method CHECK (((payment_method)::text = ANY ((ARRAY['transfer'::character varying, 'cash'::character varying, 'e_wallet'::character varying, 'other'::character varying])::text[]))),
    CONSTRAINT check_donations_soft_delete_consistency CHECK ((((deleted_at IS NULL) AND (deleted_by_id IS NULL) AND (deletion_reason IS NULL)) OR ((deleted_at IS NOT NULL) AND (deleted_by_id IS NOT NULL) AND (deletion_reason IS NOT NULL) AND (length(TRIM(BOTH FROM deletion_reason)) > 0)))),
    CONSTRAINT donations_amount_positive CHECK ((amount > (0)::numeric))
);


--
-- Name: donations_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.donations_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: donations_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.donations_id_seq OWNED BY public.donations.id;


--
-- Name: orphanages; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.orphanages (
    id bigint NOT NULL,
    name character varying NOT NULL,
    address text NOT NULL,
    phone character varying,
    email character varying,
    description text,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    deleted_at timestamp(6) without time zone,
    deletion_reason text,
    deleted_by_id bigint,
    archive_type character varying,
    CONSTRAINT check_orphanages_archive_type_consistency CHECK ((((deleted_at IS NULL) AND (archive_type IS NULL)) OR ((deleted_at IS NOT NULL) AND ((archive_type)::text = ANY ((ARRAY['temporary'::character varying, 'permanent'::character varying])::text[]))))),
    CONSTRAINT check_orphanages_soft_delete_consistency CHECK ((((deleted_at IS NULL) AND (deleted_by_id IS NULL) AND (deletion_reason IS NULL)) OR ((deleted_at IS NOT NULL) AND (deleted_by_id IS NOT NULL) AND (deletion_reason IS NOT NULL) AND (length(TRIM(BOTH FROM deletion_reason)) > 0))))
);


--
-- Name: orphanages_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.orphanages_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: orphanages_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.orphanages_id_seq OWNED BY public.orphanages.id;


--
-- Name: schema_migrations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.schema_migrations (
    version character varying NOT NULL
);


--
-- Name: users; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.users (
    id bigint NOT NULL,
    orphanage_id bigint,
    name character varying NOT NULL,
    email character varying NOT NULL,
    password_digest character varying NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    role character varying DEFAULT 'admin'::character varying NOT NULL,
    auth_version integer DEFAULT 0 NOT NULL,
    CONSTRAINT users_role_valid CHECK (((role)::text = ANY ((ARRAY['admin'::character varying, 'staff'::character varying])::text[])))
);


--
-- Name: users_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.users_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: users_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.users_id_seq OWNED BY public.users.id;


--
-- Name: audit_events id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.audit_events ALTER COLUMN id SET DEFAULT nextval('public.audit_events_id_seq'::regclass);


--
-- Name: donation_request_events id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.donation_request_events ALTER COLUMN id SET DEFAULT nextval('public.donation_request_events_id_seq'::regclass);


--
-- Name: donation_requests id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.donation_requests ALTER COLUMN id SET DEFAULT nextval('public.donation_requests_id_seq'::regclass);


--
-- Name: donations id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.donations ALTER COLUMN id SET DEFAULT nextval('public.donations_id_seq'::regclass);


--
-- Name: orphanages id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.orphanages ALTER COLUMN id SET DEFAULT nextval('public.orphanages_id_seq'::regclass);


--
-- Name: users id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users ALTER COLUMN id SET DEFAULT nextval('public.users_id_seq'::regclass);


--
-- Name: ar_internal_metadata ar_internal_metadata_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ar_internal_metadata
    ADD CONSTRAINT ar_internal_metadata_pkey PRIMARY KEY (key);


--
-- Name: audit_events audit_events_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.audit_events
    ADD CONSTRAINT audit_events_pkey PRIMARY KEY (id);


--
-- Name: donation_request_events donation_request_events_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.donation_request_events
    ADD CONSTRAINT donation_request_events_pkey PRIMARY KEY (id);


--
-- Name: donation_requests donation_requests_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.donation_requests
    ADD CONSTRAINT donation_requests_pkey PRIMARY KEY (id);


--
-- Name: donations donations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.donations
    ADD CONSTRAINT donations_pkey PRIMARY KEY (id);


--
-- Name: orphanages orphanages_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.orphanages
    ADD CONSTRAINT orphanages_pkey PRIMARY KEY (id);


--
-- Name: schema_migrations schema_migrations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.schema_migrations
    ADD CONSTRAINT schema_migrations_pkey PRIMARY KEY (version);


--
-- Name: users users_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_pkey PRIMARY KEY (id);


--
-- Name: index_audit_events_on_actor_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_audit_events_on_actor_id ON public.audit_events USING btree (actor_id);


--
-- Name: index_audit_events_on_auditable_and_created_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_audit_events_on_auditable_and_created_at ON public.audit_events USING btree (auditable_type, auditable_id, created_at);


--
-- Name: index_audit_events_on_fabric_tx_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_audit_events_on_fabric_tx_id ON public.audit_events USING btree (fabric_tx_id);


--
-- Name: index_donation_request_events_on_donation_request_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_donation_request_events_on_donation_request_id ON public.donation_request_events USING btree (donation_request_id);


--
-- Name: index_donation_requests_on_deleted_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_donation_requests_on_deleted_at ON public.donation_requests USING btree (deleted_at);


--
-- Name: index_donation_requests_on_deleted_by_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_donation_requests_on_deleted_by_id ON public.donation_requests USING btree (deleted_by_id);


--
-- Name: index_donation_requests_on_orphanage_and_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_donation_requests_on_orphanage_and_status ON public.donation_requests USING btree (orphanage_id, status);


--
-- Name: index_donation_requests_on_request_code; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_donation_requests_on_request_code ON public.donation_requests USING btree (request_code);


--
-- Name: index_donations_on_deleted_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_donations_on_deleted_at ON public.donations USING btree (deleted_at);


--
-- Name: index_donations_on_deleted_by_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_donations_on_deleted_by_id ON public.donations USING btree (deleted_by_id);


--
-- Name: index_donations_on_donation_code; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_donations_on_donation_code ON public.donations USING btree (donation_code);


--
-- Name: index_donations_on_donation_request_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_donations_on_donation_request_id ON public.donations USING btree (donation_request_id);


--
-- Name: index_donations_on_orphanage_and_date; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_donations_on_orphanage_and_date ON public.donations USING btree (orphanage_id, donation_date);


--
-- Name: index_donations_on_orphanage_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_donations_on_orphanage_id ON public.donations USING btree (orphanage_id);


--
-- Name: index_orphanages_on_deleted_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_orphanages_on_deleted_at ON public.orphanages USING btree (deleted_at);


--
-- Name: index_orphanages_on_deleted_by_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_orphanages_on_deleted_by_id ON public.orphanages USING btree (deleted_by_id);


--
-- Name: index_users_on_email; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_users_on_email ON public.users USING btree (email);


--
-- Name: index_users_on_lower_email; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_users_on_lower_email ON public.users USING btree (lower((email)::text));


--
-- Name: index_users_on_orphanage_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_users_on_orphanage_id ON public.users USING btree (orphanage_id);


--
-- Name: audit_events audit_events_immutable; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER audit_events_immutable BEFORE DELETE OR UPDATE ON public.audit_events FOR EACH ROW EXECUTE FUNCTION public.prevent_audit_event_mutation();


--
-- Name: donation_request_events donation_request_events_immutable; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER donation_request_events_immutable BEFORE DELETE OR UPDATE ON public.donation_request_events FOR EACH ROW EXECUTE FUNCTION public.prevent_donation_request_event_mutation();


--
-- Name: donations fk_rails_2064cc4718; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.donations
    ADD CONSTRAINT fk_rails_2064cc4718 FOREIGN KEY (deleted_by_id) REFERENCES public.users(id) ON DELETE RESTRICT;


--
-- Name: donation_requests fk_rails_56b1006183; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.donation_requests
    ADD CONSTRAINT fk_rails_56b1006183 FOREIGN KEY (orphanage_id) REFERENCES public.orphanages(id);


--
-- Name: orphanages fk_rails_6648b634a6; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.orphanages
    ADD CONSTRAINT fk_rails_6648b634a6 FOREIGN KEY (deleted_by_id) REFERENCES public.users(id) ON DELETE RESTRICT;


--
-- Name: donation_request_events fk_rails_6673b733d2; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.donation_request_events
    ADD CONSTRAINT fk_rails_6673b733d2 FOREIGN KEY (donation_request_id) REFERENCES public.donation_requests(id);


--
-- Name: donations fk_rails_82fd8ef626; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.donations
    ADD CONSTRAINT fk_rails_82fd8ef626 FOREIGN KEY (donation_request_id) REFERENCES public.donation_requests(id);


--
-- Name: donations fk_rails_95a98fe44b; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.donations
    ADD CONSTRAINT fk_rails_95a98fe44b FOREIGN KEY (orphanage_id) REFERENCES public.orphanages(id);


--
-- Name: donation_requests fk_rails_d3b48cfd8a; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.donation_requests
    ADD CONSTRAINT fk_rails_d3b48cfd8a FOREIGN KEY (deleted_by_id) REFERENCES public.users(id) ON DELETE RESTRICT;


--
-- Name: audit_events fk_rails_dd1f3a471a; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.audit_events
    ADD CONSTRAINT fk_rails_dd1f3a471a FOREIGN KEY (actor_id) REFERENCES public.users(id) ON DELETE RESTRICT;


--
-- Name: users fk_rails_e34f9de76d; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT fk_rails_e34f9de76d FOREIGN KEY (orphanage_id) REFERENCES public.orphanages(id);


--
-- PostgreSQL database dump complete
--

SET search_path TO "$user", public;

INSERT INTO "schema_migrations" (version) VALUES
('20261229124639'),
('20261229124007'),
('20261228140438'),
('20261228122256'),
('20261228114013'),
('20261228113609'),
('20261228101539'),
('20261225114541'),
('20261213191218'),
('20261213132945'),
('20261211100930'),
('20261205090744'),
('20261129123544'),
('20261129072636'),
('20261127112915'),
('20261127075606'),
('20261122210232'),
('20261122205444');
