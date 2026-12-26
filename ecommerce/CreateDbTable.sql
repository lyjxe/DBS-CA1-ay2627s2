-- ============================================
-- CREATE DATABASE (run separately in psql)
-- ============================================
-- CREATE DATABASE ecommerce;

-- ============================================
-- DROP EXISTING TABLES (for clean setup)
-- ============================================

DROP TABLE IF EXISTS public.comment CASCADE;
DROP TABLE IF EXISTS public.review CASCADE;
DROP TABLE IF EXISTS public.sale_order_item CASCADE;
DROP TABLE IF EXISTS public.sale_order CASCADE;
DROP TABLE IF EXISTS public.member CASCADE;
DROP TABLE IF EXISTS public.member_role CASCADE;
DROP TABLE IF EXISTS public.product CASCADE;

-- ============================================
-- CREATE TABLES (Pre-existing schema)
-- ============================================

CREATE TABLE public.member_role (
    id SERIAL PRIMARY KEY,
    name CHARACTER VARYING(25)
);

CREATE TABLE public.member (
    id SERIAL PRIMARY KEY,
    username CHARACTER VARYING(50) NOT NULL UNIQUE,
    email CHARACTER VARYING(50) NOT NULL UNIQUE,
    dob DATE NOT NULL,
    password CHARACTER VARYING(255) NOT NULL,
    role INTEGER NOT NULL,
    gender CHARACTER(1) NOT NULL,
    CONSTRAINT fk_member_role_id FOREIGN KEY (role) REFERENCES public.member_role(id)
);

CREATE TABLE public.product (
    id SERIAL PRIMARY KEY,
    name CHARACTER VARYING(255),
    description TEXT,
    unit_price NUMERIC NOT NULL,
    stock_quantity NUMERIC DEFAULT 0 NOT NULL,
    country CHARACTER VARYING(100),
    product_type CHARACTER VARYING(50),
    image_url CHARACTER VARYING(255) DEFAULT '/images/product.png',
    manufactured_on TIMESTAMP WITHOUT TIME ZONE
);

CREATE TABLE public.sale_order (
    id SERIAL PRIMARY KEY,
    member_id INTEGER,
    order_datetime TIMESTAMP WITHOUT TIME ZONE NOT NULL,
    status CHARACTER VARYING(10),
    CONSTRAINT fk_sale_order_member FOREIGN KEY (member_id) REFERENCES public.member(id)
);

CREATE TABLE public.sale_order_item (
    id SERIAL PRIMARY KEY,
    sale_order_id INTEGER NOT NULL,
    product_id INTEGER NOT NULL,
    quantity NUMERIC NOT NULL,
    CONSTRAINT fk_sale_order_item_sale_order FOREIGN KEY (sale_order_id) REFERENCES public.sale_order(id),
    CONSTRAINT fk_sale_order_item_product FOREIGN KEY (product_id) REFERENCES public.product(id)
);





-- ============================================
-- CREATE REVIEW TABLE
-- ============================================

CREATE TABLE public.review (
    id SERIAL PRIMARY KEY,
    member_id INTEGER NOT NULL,
    product_id INTEGER NOT NULL,
    rating INTEGER NOT NULL CHECK (rating BETWEEN 1 AND 5),
    review_text TEXT NOT NULL,
    created_at TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT ck_review_text_not_blank
        CHECK (length(regexp_replace(review_text, '[[:space:]]', '', 'g')) > 0),
    CONSTRAINT fk_review_member FOREIGN KEY (member_id)
        REFERENCES public.member(id),
    CONSTRAINT fk_review_product FOREIGN KEY (product_id)
        REFERENCES public.product(id)
);

CREATE TABLE public.comment (
    id SERIAL PRIMARY KEY,
    review_id INTEGER NOT NULL,
    member_id INTEGER NOT NULL,
    parent_comment_id INTEGER,
    comment_text TEXT NOT NULL,
    created_at TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT ck_comment_text_not_blank
        CHECK (length(regexp_replace(comment_text, '[[:space:]]', '', 'g')) > 0),
    CONSTRAINT fk_comment_review FOREIGN KEY (review_id)
        REFERENCES public.review(id) ON DELETE CASCADE,
    CONSTRAINT fk_comment_member FOREIGN KEY (member_id)
        REFERENCES public.member(id),
    CONSTRAINT fk_comment_parent FOREIGN KEY (parent_comment_id)
        REFERENCES public.comment(id) ON DELETE SET NULL
);

CREATE INDEX idx_review_member_updated_id
    ON public.review(member_id, updated_at DESC, id DESC);
CREATE INDEX idx_comment_review_created_id
    ON public.comment(review_id, created_at, id);
CREATE INDEX idx_comment_parent_id
    ON public.comment(parent_comment_id);

-- Review database functions
CREATE OR REPLACE FUNCTION public.create_review(
    p_member_id INTEGER,
    p_product_id INTEGER,
    p_rating INTEGER,
    p_review_text TEXT
)
RETURNS SETOF public.review
LANGUAGE SQL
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

CREATE OR REPLACE FUNCTION public.update_review(
    p_review_id INTEGER,
    p_member_id INTEGER,
    p_rating INTEGER,
    p_review_text TEXT
)
RETURNS SETOF public.review
LANGUAGE SQL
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

CREATE OR REPLACE FUNCTION public.delete_review(
    p_review_id INTEGER,
    p_member_id INTEGER
)
RETURNS SETOF public.review
LANGUAGE SQL
AS $$
    DELETE FROM public.review
    WHERE id = p_review_id AND member_id = p_member_id
    RETURNING *;
$$;

-- Its row shape includes product_name, so remove any earlier version before recreating it.
DROP FUNCTION IF EXISTS public.get_reviews(INTEGER);

CREATE OR REPLACE FUNCTION public.get_reviews(p_member_id INTEGER)
RETURNS TABLE (
    id INTEGER,
    member_id INTEGER,
    product_id INTEGER,
    rating INTEGER,
    review_text TEXT,
    created_at TIMESTAMP WITHOUT TIME ZONE,
    updated_at TIMESTAMP WITHOUT TIME ZONE,
    product_name CHARACTER VARYING(255)
)
LANGUAGE SQL
STABLE
AS $$
    SELECT r.id, r.member_id, r.product_id, r.rating, r.review_text,
           r.created_at, r.updated_at, p.name
    FROM public.review AS r
    JOIN public.product AS p ON p.id = r.product_id
    WHERE r.member_id = p_member_id
    ORDER BY r.updated_at DESC, r.id DESC;
$$;

-- Comment database functions
CREATE OR REPLACE FUNCTION public.create_comment(
    p_review_id INTEGER,
    p_member_id INTEGER,
    p_parent_comment_id INTEGER,
    p_comment_text TEXT
)
RETURNS SETOF public.comment
LANGUAGE SQL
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

CREATE OR REPLACE FUNCTION public.get_comments(p_review_id INTEGER)
RETURNS SETOF public.comment
LANGUAGE SQL
STABLE
AS $$
    SELECT *
    FROM public.comment
    WHERE review_id = p_review_id
    ORDER BY created_at, id;
$$;

CREATE OR REPLACE FUNCTION public.delete_comment(
    p_comment_id INTEGER,
    p_member_id INTEGER
)
RETURNS SETOF public.comment
LANGUAGE SQL
AS $$
    DELETE FROM public.comment
    WHERE id = p_comment_id AND member_id = p_member_id
    RETURNING *;
$$;

-- Grouped sales data for the admin dashboard. Filtering, grouping, aggregation,
-- and sorting all happen in the database function.
CREATE OR REPLACE FUNCTION public.get_sale_order_summary(
    p_start_date DATE DEFAULT NULL,
    p_end_date DATE DEFAULT NULL,
    p_product_category CHARACTER VARYING DEFAULT NULL,
    p_gender CHARACTER DEFAULT NULL,
    p_age_group CHARACTER VARYING DEFAULT NULL,
    p_status CHARACTER VARYING DEFAULT NULL,
    p_group_by CHARACTER VARYING DEFAULT 'product_type',
    p_sort_by CHARACTER VARYING DEFAULT 'total_spending',
    p_sort_direction CHARACTER VARYING DEFAULT 'DESC'
)
RETURNS TABLE (
    group_dimension CHARACTER VARYING,
    group_key CHARACTER VARYING,
    group_name CHARACTER VARYING,
    order_count BIGINT,
    member_count BIGINT,
    quantity_sold NUMERIC,
    total_spending NUMERIC,
    average_order_value NUMERIC,
    latest_order_date TIMESTAMP WITHOUT TIME ZONE,
    overall_order_count BIGINT,
    overall_member_count BIGINT,
    overall_total_spending NUMERIC,
    overall_average_order_value NUMERIC
)
LANGUAGE SQL
STABLE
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
