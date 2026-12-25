# CA1 Demonstration Walkthrough

Use the clean sample database setup in [README.md](README.md) for a repeatable demonstration. It creates the sample users and gives them the documented `Password1!` password. Start the app from this folder with `npm start`.

## Member review flow

1. Sign in as `johnsmith` and open **Products**.
2. Open **My Reviews** at `/review/retrieve/all`. Review 1 is his seeded review for product 1. Edit it and save the change.
3. Open product 1's **Reviews & Comments** and show its seeded comment thread. Sign in as `janetaylor` and add a reply to demonstrate comment creation and nesting.
4. Sign in again as `johnsmith`, create a new review, then open **My Reviews** and show the new review.

## Comment ownership and review deletion

1. Delete the reply created by `janetaylor` through the UI and show that members can delete their own comments.
2. Sign in as `janetaylor` and send `DELETE /api/comment/delete/4` with her token. Seeded comment 4 belongs to `johnsmith`, so the API should return `404`.
3. Sign in as `johnsmith` and delete seeded review 1 for product 1. Reload product 1's reviews to show the cascade removed its related comments.

## Administrator sales summary

1. Sign in as `admin` and open `/admin/dashboard/salesOrderSummary`.
2. Set the date range to 1 January 2025 through 31 December 2025, set gender to `F`, group by `Age group`, sort by `Latest order date`, choose ascending order, then click **Search**.
3. Show the summary cards and grouped rows. Click **Export CSV** and open the downloaded file to show that the current result is exported.
4. Sign in as a regular member and request `/api/admin/sales-summary`. The API should return `403`.

## Database function evidence

In pgAdmin's Query Tool, list the required routines:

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

Show the summary function applying combined filters and sorting in SQL:

```sql
SELECT *
FROM public.get_sale_order_summary(
  DATE '2025-01-01', DATE '2025-12-31', NULL, 'F', NULL, NULL,
  'age_group', 'latest_order_date', 'ASC'
);
```

## Interview points to explain

- Review and comment writes go through the named PostgreSQL functions. The API derives the member ID from the verified token and passes it to the functions.
- The database checks rating and nonblank text. Review and comment mutations are restricted to their owner in the API and in the review/comment delete or update functions.
- A comment's `parent_comment_id` points to another comment in the same review. Deleting a parent comment makes its replies top-level; deleting the review cascades to all its comments.
- The summary function joins `member`, `sale_order`, `sale_order_item`, and `product`. It performs filtering, grouping, aggregation, and sorting in SQL; the dashboard displays those returned results.

## Capture for the report later

- ERD with readable table and relationship labels.
- Review create, edit, and delete screens, plus a member’s review list.
- A nested comment tree, owner comment deletion, and the result after deleting a review with comments.
- The routine list and one combined summary function query.
- Admin dashboard with its selected filters, the resulting rows, and the exported CSV.
- The denied non-admin summary response and denied non-owner comment deletion response.
