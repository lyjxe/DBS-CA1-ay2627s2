-- Standalone version of the summarized sales function defined in CreateDbTable.sql.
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

