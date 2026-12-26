# CA1 Demonstration Walkthrough

Use the clean sample database setup in [README.md](README.md) for a repeatable demonstration. It creates the sample users and gives them the documented `Password1!` password. Start the app from this folder with `npm start`.

## Member review flow

1. Sign in as `johnsmith` and open **Products**.
2. Open **My Reviews** at `/review/retrieve/all`. Review 1 is his seeded review for product 1. Edit it and save the change.
3. Open product 1's **Reviews & Comments** and show its seeded comment thread. Sign in as `janetaylor` and add a reply to demonstrate comment creation and nesting.
4. Sign in again as `johnsmith`, choose product 1 (which he has in a completed order), create a new review, then open **My Reviews** and show the new review. Try a product without a completed order to show the database-backed validation message.

## Comment ownership and review deletion

1. Sign in as `janetaylor` and add a top-level comment to John's review. Sign in as `johnsmith` and reply to Janet's comment. Show that the review author cannot add a top-level comment and cannot reply to their own comment.
2. Delete the reply created by `janetaylor` through the UI and show that members can delete their own comments.
3. Sign in as `janetaylor` and send `DELETE /api/comment/delete/4` with her token. Seeded comment 4 belongs to `johnsmith`, so the API should return `404`.
4. Sign in as `johnsmith` and delete seeded review 1 for product 1. Reload product 1's reviews to show the cascade removed its related comments.

## Administrator sales summary

1. Sign in as `admin` and open `/admin/dashboard/salesOrderSummary`.
2. Set the date range to 1 January 2025 through 31 December 2025, set gender to `F`, group by `Age group`, sort by `Latest order date`, choose ascending order, then click **Search**.
3. Show the summary cards and grouped rows. Click **Export CSV** and open the downloaded file to show that the current result is exported.
4. Sign in as a regular member and request `/api/admin/sales-summary`. The API should return `403`.

## Database function evidence

For the report, open and run [`evidence/pgadmin_routines.sql`](evidence/pgadmin_routines.sql) and [`evidence/pgadmin_sales_summary.sql`](evidence/pgadmin_sales_summary.sql) separately in pgAdmin's Query Tool. Capture a screenshot of each query with its returned rows visible.

The routine inventory query is:

```sql
SELECT p.proname AS function_name
FROM pg_proc AS p
JOIN pg_namespace AS n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname IN (
    'create_review', 'update_review', 'delete_review', 'get_reviews',
    'create_comment', 'get_comments', 'delete_comment',
    'get_sale_order_summary'
  )
ORDER BY p.proname;
```

The combined-filter summary query is:

```sql
SELECT *
FROM public.get_sale_order_summary(
  DATE '2025-01-01', DATE '2025-12-31', NULL, 'F', NULL, NULL,
  'age_group', 'latest_order_date', 'ASC'
);
```

## Interview points to explain

- Review and comment writes go through the named PostgreSQL functions. The API derives the member ID from the verified token and passes it to the functions.
- The database checks rating and nonblank text, and allows review creation only after that member has a completed order for the product. Review and comment mutations are owner-scoped in the database functions.
- The database rejects top-level comments by the review author and requires the author to reply to another member's comment. The application hides actions that would violate those rules, while the database remains the enforcement point.
- A comment's `parent_comment_id` points to another comment in the same review. Deleting a parent comment makes its replies top-level; deleting the review cascades to all its comments.
- Comment replies are grouped by parent in one pass before rendering. The database indexes review comments by review and creation order, indexes parent IDs for the self-reference, and indexes a member's reviews in their display order.
- The summary function joins `member`, `sale_order`, `sale_order_item`, and `product`. It performs filtering, grouping, aggregation, and sorting in SQL; the dashboard displays those returned results.

## Evidence captured for the report

The `evidence` folder contains screenshots from the isolated clean sample database:

- `01_member_product_grid.png` — signed-in member product list.
- `03_member_reviews.png` — member review list after an update.
- `04_admin_sales_summary.png` — combined filters, grouped results, and summary cards.
- `05_review_edit_form.png` and `06_review_create_form.png` — review edit/create forms.
- `07_member_reviews_after_create.png` — review list after a successful create.
- `08_comment_owner_controls.png` and `09_comment_deleted_by_owner.png` — owner comment control and result after deletion.
- `10_review_delete_confirmation.png` and `11_review_deleted_cascade.png` — review deletion confirmation and product page after its comments were cascaded.
- `12_comment_create_result.png` and `13_nested_reply_result.png` — successful comment creation and nested reply.
- `authorization_results.txt` — non-owner comment deletion returned HTTP 404; deleting review 1 left zero related comments.
- `database_function_results.txt` — the eight function names and output from a combined-filter summary query.
- `sales-order-summary.csv` — the CSV produced by the dashboard's export function.

Still capture from the student's own tools: the Lucidchart ERD screenshot and a pgAdmin Query Tool screenshot showing the required routines and combined summary query.
