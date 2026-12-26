-- Open this file in pgAdmin's Query Tool and run it to show the installed CA1 routines.
SELECT p.proname AS function_name,
       pg_get_function_identity_arguments(p.oid) AS arguments,
       pg_get_function_result(p.oid) AS return_type
FROM pg_proc AS p
JOIN pg_namespace AS n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname IN (
    'create_review', 'update_review', 'delete_review', 'get_reviews',
    'create_comment', 'get_comments', 'delete_comment',
    'get_sale_order_summary'
  )
ORDER BY p.proname;
