--
-- PostgreSQL database dump
--

\restrict f9KdaXVcet2u75JDxpo1DwKUF7Or4cgLmNm5zbNeVCBZDOGYuDw9XSsCzn9RW2P

-- Dumped from database version 18.6
-- Dumped by pg_dump version 18.6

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

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: comment; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.comment (
    id integer NOT NULL,
    review_id integer NOT NULL,
    member_id integer NOT NULL,
    parent_comment_id integer,
    comment_text text NOT NULL,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT ck_comment_text_not_blank CHECK ((length(regexp_replace(comment_text, '[[:space:]]'::text, ''::text, 'g'::text)) > 0))
);


--
-- Name: create_comment(integer, integer, integer, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.create_comment(p_review_id integer, p_member_id integer, p_parent_comment_id integer, p_comment_text text) RETURNS SETOF public.comment
    LANGUAGE sql
    AS $$
    INSERT INTO public.comment (review_id, member_id, parent_comment_id, comment_text)
    SELECT p_review_id, p_member_id, p_parent_comment_id, btrim(p_comment_text)
    WHERE p_review_id > 0
      AND p_member_id > 0
      AND NULLIF(regexp_replace(p_comment_text, '[[:space:]]', '', 'g'), '') IS NOT NULL
      AND EXISTS (
          SELECT 1
          FROM public.review AS target_review
          WHERE target_review.id = p_review_id
            AND (
                target_review.member_id <> p_member_id
                OR (
                    p_parent_comment_id IS NOT NULL
                    AND EXISTS (
                        SELECT 1
                        FROM public.comment AS parent
                        WHERE parent.id = p_parent_comment_id
                          AND parent.review_id = p_review_id
                          AND parent.member_id <> p_member_id
                    )
                )
            )
      )
      AND (p_parent_comment_id IS NULL
       OR EXISTS (
           SELECT 1
           FROM public.comment AS parent
           WHERE parent.id = p_parent_comment_id
             AND parent.review_id = p_review_id
       ))
    RETURNING *;
$$;


--
-- Name: review; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.review (
    id integer NOT NULL,
    member_id integer NOT NULL,
    product_id integer NOT NULL,
    rating integer NOT NULL,
    review_text text NOT NULL,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT ck_review_text_not_blank CHECK ((length(regexp_replace(review_text, '[[:space:]]'::text, ''::text, 'g'::text)) > 0)),
    CONSTRAINT review_rating_check CHECK (((rating >= 1) AND (rating <= 5)))
);


--
-- Name: create_review(integer, integer, integer, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.create_review(p_member_id integer, p_product_id integer, p_rating integer, p_review_text text) RETURNS SETOF public.review
    LANGUAGE sql
    AS $$
    INSERT INTO public.review (member_id, product_id, rating, review_text)
    SELECT p_member_id, p_product_id, p_rating, btrim(p_review_text)
    WHERE p_member_id > 0
      AND p_product_id > 0
      AND p_rating BETWEEN 1 AND 5
      AND NULLIF(regexp_replace(p_review_text, '[[:space:]]', '', 'g'), '') IS NOT NULL
      AND EXISTS (
          SELECT 1
          FROM public.sale_order AS so
          JOIN public.sale_order_item AS soi ON soi.sale_order_id = so.id
          WHERE so.member_id = p_member_id
            AND soi.product_id = p_product_id
            AND so.status = 'COMPLETED'
      )
    RETURNING *;
$$;


--
-- Name: delete_comment(integer, integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.delete_comment(p_comment_id integer, p_member_id integer) RETURNS SETOF public.comment
    LANGUAGE sql
    AS $$
    DELETE FROM public.comment
    WHERE id = p_comment_id AND member_id = p_member_id
    RETURNING *;
$$;


--
-- Name: delete_review(integer, integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.delete_review(p_review_id integer, p_member_id integer) RETURNS SETOF public.review
    LANGUAGE sql
    AS $$
    DELETE FROM public.review
    WHERE id = p_review_id AND member_id = p_member_id
    RETURNING *;
$$;


--
-- Name: get_comments(integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_comments(p_review_id integer) RETURNS SETOF public.comment
    LANGUAGE sql STABLE
    AS $$
    SELECT *
    FROM public.comment
    WHERE review_id = p_review_id
    ORDER BY created_at, id;
$$;


--
-- Name: get_reviews(integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_reviews(p_member_id integer) RETURNS TABLE(id integer, member_id integer, product_id integer, rating integer, review_text text, created_at timestamp without time zone, updated_at timestamp without time zone, product_name character varying)
    LANGUAGE sql STABLE
    AS $$
    SELECT r.id, r.member_id, r.product_id, r.rating, r.review_text,
           r.created_at, r.updated_at, p.name
    FROM public.review AS r
    JOIN public.product AS p ON p.id = r.product_id
    WHERE r.member_id = p_member_id
    ORDER BY r.updated_at DESC, r.id DESC;
$$;


--
-- Name: get_sale_order_summary(date, date, character varying, character, character varying, character varying, character varying, character varying, character varying); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_sale_order_summary(p_start_date date DEFAULT NULL::date, p_end_date date DEFAULT NULL::date, p_product_category character varying DEFAULT NULL::character varying, p_gender character DEFAULT NULL::bpchar, p_age_group character varying DEFAULT NULL::character varying, p_status character varying DEFAULT NULL::character varying, p_group_by character varying DEFAULT 'product_type'::character varying, p_sort_by character varying DEFAULT 'total_spending'::character varying, p_sort_direction character varying DEFAULT 'DESC'::character varying) RETURNS TABLE(group_dimension character varying, group_key character varying, group_name character varying, order_count bigint, member_count bigint, quantity_sold numeric, total_spending numeric, average_order_value numeric, latest_order_date timestamp without time zone, overall_order_count bigint, overall_member_count bigint, overall_total_spending numeric, overall_average_order_value numeric)
    LANGUAGE sql STABLE
    AS $$
    WITH filtered_orders AS (
        SELECT so.id AS order_id,
               so.order_datetime AS order_date,
               m.id AS member_id,
               m.username AS customer_name,
               m.gender,
               DATE_PART('year', AGE(CURRENT_DATE, m.dob))::INTEGER AS age_years,
               p.id AS product_id,
               p.name AS product_name,
               p.product_type,
               soi.quantity,
               p.unit_price,
               soi.quantity * p.unit_price AS line_spending
        FROM public.sale_order AS so
        JOIN public.member AS m ON m.id = so.member_id
        JOIN public.sale_order_item AS soi ON soi.sale_order_id = so.id
        JOIN public.product AS p ON p.id = soi.product_id
        WHERE (p_start_date IS NULL OR so.order_datetime >= p_start_date::TIMESTAMP)
          AND (p_end_date IS NULL OR so.order_datetime < (p_end_date + 1)::TIMESTAMP)
          AND (p_product_category IS NULL OR p.product_type = p_product_category)
          AND (p_gender IS NULL OR m.gender = p_gender)
          AND (p_age_group IS NULL OR
               CASE
                   WHEN DATE_PART('year', AGE(CURRENT_DATE, m.dob)) < 18 THEN 'under_18'
                   WHEN DATE_PART('year', AGE(CURRENT_DATE, m.dob)) < 25 THEN '18_24'
                   WHEN DATE_PART('year', AGE(CURRENT_DATE, m.dob)) < 35 THEN '25_34'
                   WHEN DATE_PART('year', AGE(CURRENT_DATE, m.dob)) < 45 THEN '35_44'
                   ELSE '45_plus'
               END = p_age_group)
          AND (p_status IS NULL OR so.status = p_status)
    ),
    labeled_orders AS (
        SELECT filtered_orders.*,
               CASE
                   WHEN age_years < 18 THEN 'under_18'
                   WHEN age_years < 25 THEN '18_24'
                   WHEN age_years < 35 THEN '25_34'
                   WHEN age_years < 45 THEN '35_44'
                   ELSE '45_plus'
               END AS member_age_group
        FROM filtered_orders
    ),
    grouped AS (
        SELECT
            CASE p_group_by
                WHEN 'product' THEN product_id::TEXT
                WHEN 'member' THEN member_id::TEXT
                WHEN 'gender' THEN gender::TEXT
                WHEN 'age_group' THEN member_age_group
                ELSE product_type
            END AS group_key,
            CASE p_group_by
                WHEN 'product' THEN product_name
                WHEN 'member' THEN customer_name
                WHEN 'gender' THEN CASE gender WHEN 'M' THEN 'Male' WHEN 'F' THEN 'Female' ELSE 'Other' END
                WHEN 'age_group' THEN member_age_group
                ELSE product_type
            END AS group_name,
            COUNT(DISTINCT order_id) AS order_count,
            COUNT(DISTINCT member_id) AS member_count,
            SUM(quantity) AS quantity_sold,
            SUM(line_spending) AS total_spending,
            SUM(line_spending) / NULLIF(COUNT(DISTINCT order_id), 0) AS average_order_value,
            MAX(order_date) AS latest_order_date
        FROM labeled_orders
        GROUP BY
            CASE p_group_by
                WHEN 'product' THEN product_id::TEXT
                WHEN 'member' THEN member_id::TEXT
                WHEN 'gender' THEN gender::TEXT
                WHEN 'age_group' THEN member_age_group
                ELSE product_type
            END,
            CASE p_group_by
                WHEN 'product' THEN product_name
                WHEN 'member' THEN customer_name
                WHEN 'gender' THEN CASE gender WHEN 'M' THEN 'Male' WHEN 'F' THEN 'Female' ELSE 'Other' END
                WHEN 'age_group' THEN member_age_group
                ELSE product_type
            END
    ),
    overall AS (
        SELECT COUNT(DISTINCT order_id) AS order_count,
               COUNT(DISTINCT member_id) AS member_count,
               COALESCE(SUM(line_spending), 0) AS total_spending
        FROM labeled_orders
    )
    SELECT p_group_by,
           grouped.group_key,
           grouped.group_name,
           grouped.order_count,
           grouped.member_count,
           grouped.quantity_sold,
           grouped.total_spending,
           grouped.average_order_value,
           grouped.latest_order_date,
           overall.order_count,
           overall.member_count,
           overall.total_spending,
           overall.total_spending / NULLIF(overall.order_count, 0)
    FROM grouped
    CROSS JOIN overall
    ORDER BY
        CASE WHEN p_sort_by = 'total_spending' AND UPPER(p_sort_direction) = 'DESC' THEN grouped.total_spending END DESC NULLS LAST,
        CASE WHEN p_sort_by = 'total_spending' AND UPPER(p_sort_direction) = 'ASC' THEN grouped.total_spending END ASC NULLS LAST,
        CASE WHEN p_sort_by = 'order_count' AND UPPER(p_sort_direction) = 'DESC' THEN grouped.order_count END DESC NULLS LAST,
        CASE WHEN p_sort_by = 'order_count' AND UPPER(p_sort_direction) = 'ASC' THEN grouped.order_count END ASC NULLS LAST,
        CASE WHEN p_sort_by = 'quantity_sold' AND UPPER(p_sort_direction) = 'DESC' THEN grouped.quantity_sold END DESC NULLS LAST,
        CASE WHEN p_sort_by = 'quantity_sold' AND UPPER(p_sort_direction) = 'ASC' THEN grouped.quantity_sold END ASC NULLS LAST,
        CASE WHEN p_sort_by = 'average_order_value' AND UPPER(p_sort_direction) = 'DESC' THEN grouped.average_order_value END DESC NULLS LAST,
        CASE WHEN p_sort_by = 'average_order_value' AND UPPER(p_sort_direction) = 'ASC' THEN grouped.average_order_value END ASC NULLS LAST,
        CASE WHEN p_sort_by = 'latest_order_date' AND UPPER(p_sort_direction) = 'DESC' THEN grouped.latest_order_date END DESC NULLS LAST,
        CASE WHEN p_sort_by = 'latest_order_date' AND UPPER(p_sort_direction) = 'ASC' THEN grouped.latest_order_date END ASC NULLS LAST,
        grouped.group_name ASC;
$$;


--
-- Name: update_review(integer, integer, integer, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.update_review(p_review_id integer, p_member_id integer, p_rating integer, p_review_text text) RETURNS SETOF public.review
    LANGUAGE sql
    AS $$
    UPDATE public.review
    SET rating = p_rating,
        review_text = btrim(p_review_text),
        updated_at = CURRENT_TIMESTAMP
    WHERE id = p_review_id
      AND member_id = p_member_id
      AND p_review_id > 0
      AND p_member_id > 0
      AND p_rating BETWEEN 1 AND 5
      AND NULLIF(regexp_replace(p_review_text, '[[:space:]]', '', 'g'), '') IS NOT NULL
    RETURNING *;
$$;


--
-- Name: comment_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.comment_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: comment_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.comment_id_seq OWNED BY public.comment.id;


--
-- Name: member; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.member (
    id integer NOT NULL,
    username character varying(50) NOT NULL,
    email character varying(50) NOT NULL,
    dob date NOT NULL,
    password character varying(255) NOT NULL,
    role integer NOT NULL,
    gender character(1) NOT NULL
);


--
-- Name: member_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.member_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: member_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.member_id_seq OWNED BY public.member.id;


--
-- Name: member_role; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.member_role (
    id integer NOT NULL,
    name character varying(25)
);


--
-- Name: member_role_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.member_role_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: member_role_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.member_role_id_seq OWNED BY public.member_role.id;


--
-- Name: product; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.product (
    id integer NOT NULL,
    name character varying(255),
    description text,
    unit_price numeric NOT NULL,
    stock_quantity numeric DEFAULT 0 NOT NULL,
    country character varying(100),
    product_type character varying(50),
    image_url character varying(255) DEFAULT '/images/product.png'::character varying,
    manufactured_on timestamp without time zone
);


--
-- Name: product_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.product_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: product_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.product_id_seq OWNED BY public.product.id;


--
-- Name: review_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.review_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: review_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.review_id_seq OWNED BY public.review.id;


--
-- Name: sale_order; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.sale_order (
    id integer NOT NULL,
    member_id integer,
    order_datetime timestamp without time zone NOT NULL,
    status character varying(10)
);


--
-- Name: sale_order_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.sale_order_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: sale_order_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.sale_order_id_seq OWNED BY public.sale_order.id;


--
-- Name: sale_order_item; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.sale_order_item (
    id integer NOT NULL,
    sale_order_id integer NOT NULL,
    product_id integer NOT NULL,
    quantity numeric NOT NULL
);


--
-- Name: sale_order_item_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.sale_order_item_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: sale_order_item_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.sale_order_item_id_seq OWNED BY public.sale_order_item.id;


--
-- Name: comment id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.comment ALTER COLUMN id SET DEFAULT nextval('public.comment_id_seq'::regclass);


--
-- Name: member id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.member ALTER COLUMN id SET DEFAULT nextval('public.member_id_seq'::regclass);


--
-- Name: member_role id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.member_role ALTER COLUMN id SET DEFAULT nextval('public.member_role_id_seq'::regclass);


--
-- Name: product id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.product ALTER COLUMN id SET DEFAULT nextval('public.product_id_seq'::regclass);


--
-- Name: review id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.review ALTER COLUMN id SET DEFAULT nextval('public.review_id_seq'::regclass);


--
-- Name: sale_order id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sale_order ALTER COLUMN id SET DEFAULT nextval('public.sale_order_id_seq'::regclass);


--
-- Name: sale_order_item id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sale_order_item ALTER COLUMN id SET DEFAULT nextval('public.sale_order_item_id_seq'::regclass);


--
-- Data for Name: comment; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.comment (id, review_id, member_id, parent_comment_id, comment_text, created_at) FROM stdin;
1	1	3	\N	I agree! I have the same bottle and it is fantastic.	2025-01-21 09:00:00
2	1	4	\N	How long does it actually keep drinks cold?	2025-01-21 10:30:00
3	1	5	2	In my experience, about 20 hours in Singapore weather!	2025-01-21 11:00:00
4	2	2	\N	Does it fit in a standard bag bottle pocket?	2025-01-26 08:00:00
5	2	6	4	Yes it does, I use it with my backpack daily.	2025-01-26 09:30:00
6	3	7	\N	Great review! Is the carabiner clip sold separately?	2025-01-29 10:00:00
\.


--
-- Data for Name: member; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.member (id, username, email, dob, password, role, gender) FROM stdin;
1	admin	admin@shop.com	1985-03-15	$2b$10$aNPtYhCEsk3.tzvynpJSneg9h9wksT.6DEfPgqBm2C3KG7m1p.5Bi	1	M
2	johnsmith	john@example.com	1995-06-20	$2b$10$aNPtYhCEsk3.tzvynpJSneg9h9wksT.6DEfPgqBm2C3KG7m1p.5Bi	2	M
3	janetaylor	jane@example.com	1998-11-05	$2b$10$aNPtYhCEsk3.tzvynpJSneg9h9wksT.6DEfPgqBm2C3KG7m1p.5Bi	2	F
4	mikewong	mike@example.com	1990-02-28	$2b$10$aNPtYhCEsk3.tzvynpJSneg9h9wksT.6DEfPgqBm2C3KG7m1p.5Bi	2	M
5	sarahlee	sarah@example.com	2000-07-14	$2b$10$aNPtYhCEsk3.tzvynpJSneg9h9wksT.6DEfPgqBm2C3KG7m1p.5Bi	2	F
6	davidtan	david@example.com	1993-09-30	$2b$10$aNPtYhCEsk3.tzvynpJSneg9h9wksT.6DEfPgqBm2C3KG7m1p.5Bi	2	M
7	emilychua	emily@example.com	1997-04-18	$2b$10$aNPtYhCEsk3.tzvynpJSneg9h9wksT.6DEfPgqBm2C3KG7m1p.5Bi	2	F
8	ryanng	ryan@example.com	1988-12-01	$2b$10$aNPtYhCEsk3.tzvynpJSneg9h9wksT.6DEfPgqBm2C3KG7m1p.5Bi	2	M
9	lisamei	lisa@example.com	2002-08-22	$2b$10$aNPtYhCEsk3.tzvynpJSneg9h9wksT.6DEfPgqBm2C3KG7m1p.5Bi	2	F
10	tomkoh	tom@example.com	1991-01-10	$2b$10$aNPtYhCEsk3.tzvynpJSneg9h9wksT.6DEfPgqBm2C3KG7m1p.5Bi	2	M
11	nancylim	nancy@example.com	1996-05-25	$2b$10$aNPtYhCEsk3.tzvynpJSneg9h9wksT.6DEfPgqBm2C3KG7m1p.5Bi	2	F
12	kevinoh	kevin@example.com	1983-10-08	$2b$10$aNPtYhCEsk3.tzvynpJSneg9h9wksT.6DEfPgqBm2C3KG7m1p.5Bi	2	M
13	gracetan	grace@example.com	1999-03-17	$2b$10$aNPtYhCEsk3.tzvynpJSneg9h9wksT.6DEfPgqBm2C3KG7m1p.5Bi	2	F
14	bennylow	benny@example.com	1987-07-04	$2b$10$aNPtYhCEsk3.tzvynpJSneg9h9wksT.6DEfPgqBm2C3KG7m1p.5Bi	2	M
\.


--
-- Data for Name: member_role; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.member_role (id, name) FROM stdin;
1	ADMIN
2	USER
\.


--
-- Data for Name: product; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.product (id, name, description, unit_price, stock_quantity, country, product_type, image_url, manufactured_on) FROM stdin;
1	HydroMax Classic 500ml	A sleek 500ml single-wall stainless steel bottle, perfect for everyday hydration. Lightweight and durable with a leak-proof lid.	18.90	150	Singapore	Classic Bottle	/images/product.png	2024-01-15 08:00:00
2	HydroMax Insulated 750ml	Double-wall vacuum insulated 750ml bottle. Keeps drinks cold for 24 hours and hot for 12 hours. Features a wide-mouth opening for easy filling.	34.90	120	Singapore	Insulated Bottle	/images/product.png	2024-02-10 09:00:00
3	HydroMax Pro 1 Litre	Heavy-duty 1-litre insulated bottle designed for outdoor adventures. BPA-free, sweat-proof exterior and includes a carabiner clip.	42.90	80	Singapore	Insulated Bottle	/images/product.png	2024-03-05 10:00:00
4	HydroMax Slim 350ml	Compact and slim 350ml bottle that fits in most cup holders and bags. Ideal for children and commuters. Available in brushed steel finish.	15.90	200	Japan	Classic Bottle	/images/product.png	2024-01-20 08:30:00
5	HydroMax Sport 600ml	Ergonomic 600ml sports bottle with a flip-top straw lid. Insulated to keep drinks cold during intense workouts. Includes a non-slip grip sleeve.	38.90	95	South Korea	Sports Bottle	/images/product.png	2024-04-01 11:00:00
6	HydroMax Tumbler 480ml	Wide-mouth 480ml tumbler with a sliding lid. Perfect for coffee, tea or cold beverages. Fits standard car cup holders.	29.90	110	Singapore	Tumbler	/images/product.png	2024-02-28 09:30:00
7	HydroMax Kids 300ml	Fun and colourful 300ml bottle designed for kids. Lightweight, BPA-free and features a secure push-button lid to prevent spills.	14.90	180	Japan	Kids Bottle	/images/product.png	2024-03-15 08:00:00
8	HydroMax Infuser 600ml	600ml bottle with a built-in fruit infuser basket. Stainless steel body with a removable infuser rod. Great for flavoured water and detox drinks.	36.90	70	South Korea	Infuser Bottle	/images/product.png	2024-04-10 10:30:00
9	HydroMax Flask 250ml	Compact 250ml hip flask-style bottle. Fits easily in a jacket pocket. Double-wall insulated to keep espresso or spirits at the right temperature.	22.90	60	Germany	Flask	/images/product.png	2024-01-30 07:00:00
10	HydroMax Straw Bottle 700ml	700ml bottle with a built-in straw and carry handle. Insulated for all-day freshness. Ideal for hiking, cycling and outdoor activities.	39.90	85	Singapore	Sports Bottle	/images/product.png	2024-05-01 09:00:00
11	HydroMax Matte Black 500ml	Stylish matte black 500ml insulated bottle with a powder-coated finish. Keeps drinks cold for 24 hours. A popular choice for office and gym use.	32.90	130	Singapore	Insulated Bottle	/images/product.png	2024-03-20 08:00:00
12	HydroMax Pastel Series 500ml	Limited edition 500ml bottle in pastel colour tones. Double-wall insulated with a soft-touch exterior. Comes in pink, mint and lavender.	33.90	100	Japan	Insulated Bottle	/images/product.png	2024-04-15 10:00:00
13	HydroMax Collapsible 500ml	Innovative collapsible 500ml bottle made from food-grade stainless steel panels. Folds flat when empty for easy storage. Great for travel.	45.90	50	Germany	Travel Bottle	/images/product.png	2024-05-10 11:00:00
14	HydroMax Filtered 800ml	800ml bottle with an integrated carbon filter that removes chlorine and impurities. Ideal for travel and outdoor use where water quality is uncertain.	55.90	40	Germany	Filtered Bottle	/images/product.png	2024-02-05 09:00:00
15	HydroMax Corporate 500ml	Premium 500ml corporate gift bottle with laser-engraving-ready surface. Comes in a gift box. Minimum order of 10 units for custom engraving.	28.90	250	Singapore	Corporate Gift	/images/product.png	2024-01-10 08:00:00
16	HydroMax Titanium 600ml	Ultra-lightweight 600ml bottle made from aerospace-grade titanium-coated stainless steel. Exceptionally durable and corrosion-resistant.	89.90	30	Japan	Premium Bottle	/images/product.png	2024-06-01 10:00:00
17	HydroMax Brew Bottle 500ml	500ml bottle with a built-in tea strainer. Brew loose-leaf tea directly in the bottle. Double-wall insulated to maintain the perfect steeping temperature.	37.90	75	South Korea	Tea Bottle	/images/product.png	2024-03-25 09:30:00
18	HydroMax Protein Shaker 700ml	700ml shaker bottle with a stainless steel mixing ball. Leak-proof and odour-resistant. Ideal for protein shakes and pre-workout drinks.	31.90	90	Singapore	Sports Bottle	/images/product.png	2024-04-20 08:30:00
19	HydroMax Narrow Mouth 1 Litre	1-litre narrow-mouth bottle for easy sipping without a straw. Insulated with a durable stainless steel exterior. Includes a loop cap for carrying.	44.90	65	Germany	Insulated Bottle	/images/product.png	2024-05-15 10:00:00
20	HydroMax Bamboo Cap 500ml	500ml insulated bottle with a sustainable bamboo lid. Eco-friendly design combining stainless steel durability with natural bamboo aesthetics.	35.90	115	Singapore	Eco Bottle	/images/product.png	2024-06-10 09:00:00
\.


--
-- Data for Name: review; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.review (id, member_id, product_id, rating, review_text, created_at, updated_at) FROM stdin;
1	2	1	5	Excellent bottle! Very sturdy and keeps water cold all day.	2025-01-20 10:00:00	2025-01-20 10:00:00
2	3	2	4	Great insulation. The wide mouth makes it easy to clean.	2025-01-25 14:00:00	2025-01-25 14:00:00
3	4	3	5	Perfect for hiking. The carabiner clip is very handy.	2025-01-28 09:00:00	2025-01-28 09:00:00
4	5	4	3	Decent bottle but the lid feels a bit flimsy.	2025-02-01 11:00:00	2025-02-01 11:00:00
5	2	5	4	Love the flip-top straw. Very convenient at the gym.	2025-03-15 10:00:00	2025-03-15 10:00:00
6	3	2	5	Bought a second one. Absolutely worth the price.	2025-03-20 13:00:00	2025-03-20 13:00:00
\.


--
-- Data for Name: sale_order; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.sale_order (id, member_id, order_datetime, status) FROM stdin;
1	2	2025-01-05 10:30:00	COMPLETED
2	3	2025-01-08 14:15:00	COMPLETED
3	4	2025-01-12 09:00:00	COMPLETED
4	5	2025-01-15 16:45:00	COMPLETED
5	6	2025-01-20 11:00:00	COMPLETED
6	7	2025-01-22 13:30:00	COMPLETED
7	8	2025-02-01 10:00:00	COMPLETED
8	9	2025-02-05 15:00:00	COMPLETED
9	10	2025-02-10 09:30:00	COMPLETED
10	11	2025-02-14 12:00:00	COMPLETED
11	12	2025-02-18 14:00:00	COMPLETED
12	13	2025-02-22 10:30:00	COMPLETED
13	14	2025-02-25 16:00:00	COMPLETED
14	2	2025-03-01 11:00:00	COMPLETED
15	3	2025-03-05 13:00:00	COMPLETED
16	4	2025-03-10 09:00:00	PACKING
17	5	2025-03-12 14:30:00	PACKING
18	6	2025-03-15 10:00:00	CANCELLED
19	7	2025-03-18 15:00:00	COMPLETED
20	8	2025-03-20 11:30:00	COMPLETED
21	2	2025-04-01 10:00:00	COMPLETED
22	9	2025-04-05 14:00:00	COMPLETED
23	10	2025-04-08 09:30:00	PACKING
24	11	2025-04-10 12:00:00	COMPLETED
25	12	2025-04-15 16:00:00	COMPLETED
26	13	2025-04-18 10:30:00	CANCELLED
27	14	2025-04-20 13:00:00	COMPLETED
28	3	2025-04-22 11:00:00	COMPLETED
29	5	2025-04-25 14:30:00	COMPLETED
30	6	2025-04-28 09:00:00	COMPLETED
31	2	2025-05-02 10:00:00	PACKING
\.


--
-- Data for Name: sale_order_item; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.sale_order_item (id, sale_order_id, product_id, quantity) FROM stdin;
1	1	1	2
2	1	5	1
3	2	2	1
4	2	7	3
5	3	3	1
6	3	11	2
7	4	4	4
8	4	6	1
9	5	8	1
10	5	12	2
11	6	9	1
12	6	13	1
13	7	10	2
14	7	14	1
15	8	15	5
16	8	1	1
17	9	16	1
18	9	2	2
19	10	17	1
20	10	5	2
21	11	18	2
22	11	6	1
23	12	19	1
24	12	3	1
25	13	20	2
26	13	7	2
27	14	1	3
28	14	11	1
29	15	2	2
30	15	8	1
31	16	4	2
32	17	5	1
33	18	9	1
34	19	10	3
35	19	15	2
36	20	12	1
37	20	16	1
38	21	3	1
39	21	17	2
40	22	6	2
41	22	18	1
42	23	13	1
43	24	14	1
44	24	20	3
45	25	1	2
46	25	4	1
47	26	7	1
48	27	19	1
49	27	2	1
50	28	11	2
51	28	5	1
\.


--
-- Name: comment_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.comment_id_seq', 6, true);


--
-- Name: member_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.member_id_seq', 14, true);


--
-- Name: member_role_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.member_role_id_seq', 2, true);


--
-- Name: product_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.product_id_seq', 20, true);


--
-- Name: review_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.review_id_seq', 6, true);


--
-- Name: sale_order_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.sale_order_id_seq', 31, true);


--
-- Name: sale_order_item_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.sale_order_item_id_seq', 51, true);


--
-- Name: comment comment_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.comment
    ADD CONSTRAINT comment_pkey PRIMARY KEY (id);


--
-- Name: member member_email_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.member
    ADD CONSTRAINT member_email_key UNIQUE (email);


--
-- Name: member member_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.member
    ADD CONSTRAINT member_pkey PRIMARY KEY (id);


--
-- Name: member_role member_role_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.member_role
    ADD CONSTRAINT member_role_pkey PRIMARY KEY (id);


--
-- Name: member member_username_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.member
    ADD CONSTRAINT member_username_key UNIQUE (username);


--
-- Name: product product_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.product
    ADD CONSTRAINT product_pkey PRIMARY KEY (id);


--
-- Name: review review_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.review
    ADD CONSTRAINT review_pkey PRIMARY KEY (id);


--
-- Name: sale_order_item sale_order_item_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sale_order_item
    ADD CONSTRAINT sale_order_item_pkey PRIMARY KEY (id);


--
-- Name: sale_order sale_order_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sale_order
    ADD CONSTRAINT sale_order_pkey PRIMARY KEY (id);


--
-- Name: idx_comment_parent_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_comment_parent_id ON public.comment USING btree (parent_comment_id);


--
-- Name: idx_comment_review_created_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_comment_review_created_id ON public.comment USING btree (review_id, created_at, id);


--
-- Name: idx_review_member_updated_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_review_member_updated_id ON public.review USING btree (member_id, updated_at DESC, id DESC);


--
-- Name: comment comment_member_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.comment
    ADD CONSTRAINT comment_member_id_fkey FOREIGN KEY (member_id) REFERENCES public.member(id);


--
-- Name: comment comment_parent_comment_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.comment
    ADD CONSTRAINT comment_parent_comment_id_fkey FOREIGN KEY (parent_comment_id) REFERENCES public.comment(id) ON DELETE SET NULL;


--
-- Name: comment comment_review_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.comment
    ADD CONSTRAINT comment_review_id_fkey FOREIGN KEY (review_id) REFERENCES public.review(id) ON DELETE CASCADE;


--
-- Name: member fk_member_role_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.member
    ADD CONSTRAINT fk_member_role_id FOREIGN KEY (role) REFERENCES public.member_role(id);


--
-- Name: sale_order_item fk_sale_order_item_product; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sale_order_item
    ADD CONSTRAINT fk_sale_order_item_product FOREIGN KEY (product_id) REFERENCES public.product(id);


--
-- Name: sale_order_item fk_sale_order_item_sale_order; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sale_order_item
    ADD CONSTRAINT fk_sale_order_item_sale_order FOREIGN KEY (sale_order_id) REFERENCES public.sale_order(id);


--
-- Name: sale_order fk_sale_order_member; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sale_order
    ADD CONSTRAINT fk_sale_order_member FOREIGN KEY (member_id) REFERENCES public.member(id);


--
-- Name: review review_member_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.review
    ADD CONSTRAINT review_member_id_fkey FOREIGN KEY (member_id) REFERENCES public.member(id);


--
-- Name: review review_product_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.review
    ADD CONSTRAINT review_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.product(id);


--
-- PostgreSQL database dump complete
--

\unrestrict f9KdaXVcet2u75JDxpo1DwKUF7Or4cgLmNm5zbNeVCBZDOGYuDw9XSsCzn9RW2P

