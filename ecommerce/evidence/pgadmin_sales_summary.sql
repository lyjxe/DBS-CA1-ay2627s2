-- Read-only combined-filter example for the CA1 administrator summary function.
SELECT group_dimension,
       group_key,
       group_name,
       order_count,
       member_count,
       quantity_sold,
       total_spending,
       average_order_value,
       latest_order_date
FROM public.get_sale_order_summary(
  DATE '2025-01-01',
  DATE '2025-12-31',
  NULL,
  'F',
  NULL,
  NULL,
  'age_group',
  'latest_order_date',
  'ASC'
);
