-- Apply after restoring the supplied assignment archive to add the review/comment feature.
-- This migration keeps the restored member, product, and order tables intact.
BEGIN;

CREATE TABLE IF NOT EXISTS public.review (
    id SERIAL PRIMARY KEY,
    member_id INTEGER NOT NULL REFERENCES public.member(id),
    product_id INTEGER NOT NULL REFERENCES public.product(id),
    rating INTEGER NOT NULL CHECK (rating BETWEEN 1 AND 5),
    review_text TEXT NOT NULL,
    created_at TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT ck_review_text_not_blank
        CHECK (length(regexp_replace(review_text, '[[:space:]]', '', 'g')) > 0)
);

ALTER TABLE public.review
    ADD COLUMN IF NOT EXISTS created_at TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE public.review
    ADD COLUMN IF NOT EXISTS updated_at TIMESTAMP WITHOUT TIME ZONE DEFAULT CURRENT_TIMESTAMP;

UPDATE public.review
SET updated_at = COALESCE(updated_at, created_at, CURRENT_TIMESTAMP)
WHERE updated_at IS NULL;

ALTER TABLE public.review
    ALTER COLUMN updated_at SET NOT NULL;

ALTER TABLE public.review
    DROP CONSTRAINT IF EXISTS ck_review_text_not_blank;

ALTER TABLE public.review
    ADD CONSTRAINT ck_review_text_not_blank
    CHECK (length(regexp_replace(review_text, '[[:space:]]', '', 'g')) > 0);

CREATE TABLE IF NOT EXISTS public.comment (
    id SERIAL PRIMARY KEY,
    review_id INTEGER NOT NULL REFERENCES public.review(id) ON DELETE CASCADE,
    member_id INTEGER NOT NULL REFERENCES public.member(id),
    parent_comment_id INTEGER REFERENCES public.comment(id) ON DELETE SET NULL,
    comment_text TEXT NOT NULL,
    created_at TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT ck_comment_text_not_blank
        CHECK (length(regexp_replace(comment_text, '[[:space:]]', '', 'g')) > 0)
);

ALTER TABLE public.comment
    DROP CONSTRAINT IF EXISTS ck_comment_text_not_blank;

ALTER TABLE public.comment
    ADD CONSTRAINT ck_comment_text_not_blank
    CHECK (length(regexp_replace(comment_text, '[[:space:]]', '', 'g')) > 0);

CREATE INDEX IF NOT EXISTS idx_review_member_updated_id
    ON public.review(member_id, updated_at DESC, id DESC);
CREATE INDEX IF NOT EXISTS idx_comment_review_created_id
    ON public.comment(review_id, created_at, id);
CREATE INDEX IF NOT EXISTS idx_comment_parent_id
    ON public.comment(parent_comment_id);
DROP INDEX IF EXISTS public.idx_review_member_id;
DROP INDEX IF EXISTS public.idx_comment_review_id;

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

DROP FUNCTION IF EXISTS public.get_reviews(INTEGER);
CREATE FUNCTION public.get_reviews(p_member_id INTEGER)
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

COMMIT;
