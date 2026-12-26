# CA1 Report Evidence Checklist

Use this checklist while completing the individual report. The report should describe the work actually present in this repository and link directly to the supporting files, commits, and screenshots.

## Rubric evidence map

| Rubric area | Current implementation evidence | Evidence still needed in the report |
| --- | --- | --- |
| Database design | [`CreateDbTable.sql`](CreateDbTable.sql), [`ReviewCommentMigration.sql`](ReviewCommentMigration.sql), [`ecommerce_db_schema.sql`](ecommerce_db_schema.sql), and [`database_erd.svg`](database_erd.svg) cover the seven tables and their keys and relationships. | Create the ERD in Lucidchart, export it as an image, and insert the clear, readable image in the report. The repository SVG is useful as a reference, but it is not proof that the diagram was created in Lucidchart. Explain the main relationships and normalization choices in your own words. |
| Review database functions | `ReviewCommentMigration.sql` defines `create_review`, `update_review`, `delete_review`, and `get_reviews`. [`assignment_database_inventory.txt`](evidence/assignment_database_inventory.txt) confirms their signatures in the local assignment database. | Add a pgAdmin Query Tool screenshot showing the review routines in your assignment database, plus the application evidence for creating, updating, retrieving, and deleting a member's review. Existing screenshots are in `evidence/05_*` through `evidence/07_*` and `evidence/10_*` through `evidence/11_*`. |
| Comment database functions | `ReviewCommentMigration.sql` defines `create_comment`, `get_comments`, and `delete_comment`; review deletion cascades to related comments, and the UI groups replies into nested branches. [`assignment_database_inventory.txt`](evidence/assignment_database_inventory.txt) confirms the installed functions, cascade rule, and hierarchy-supporting indexes in the local assignment database. | Add a pgAdmin Query Tool screenshot showing the comment routines and the application evidence for creating, retrieving, and deleting a comment. Existing screenshots are in `evidence/08_*`, `evidence/09_*`, `evidence/11_*`, `evidence/12_*`, and `evidence/13_*`. Include [`authorization_results.txt`](evidence/authorization_results.txt) for owner-only deletion and the review-delete cascade. |
| Summarized data function | [`SalesSummaryFunction.sql`](SalesSummaryFunction.sql) defines `get_sale_order_summary`; [`assignment_database_inventory.txt`](evidence/assignment_database_inventory.txt) records a combined-filter query against the local assignment database; [`04_admin_sales_summary.png`](evidence/04_admin_sales_summary.png) and [`sales-order-summary.csv`](evidence/sales-order-summary.csv) show the dashboard and export. | Include the pgAdmin screenshot of the combined-filter query and result. Explain the joins across `member`, `sale_order`, `sale_order_item`, and `product`; the date, gender, category, age-group, and status filters; grouping and aggregation; sorting; and how the example combines these operations inside the database function. |
| Application development and integration | Controllers, models, routes, middleware, and browser pages are under `controllers/`, `models/`, `routes/`, `middleware/`, and `public/`. [`DEMONSTRATION.md`](DEMONSTRATION.md) describes the end-to-end flows. | Link the relevant files and commits in the report. Use the existing screenshots to show the integrated review, comment, and administrator summary flows. |
| Report quality | The repository contains implementation notes and evidence, but those do not replace the individual report. | Fill the supplied report template, add your own explanation for each criterion, working GitHub/repository links, and readable screenshots. Check the document after saving or exporting it. |
| Demonstration and interview | [`DEMONSTRATION.md`](DEMONSTRATION.md) includes a repeatable walkthrough and points to explain. | Rehearse the flows and be ready to explain why ownership is enforced, how deleting a review removes comments, and where filtering/grouping/aggregation/sorting happen. |

## Prepare the remaining report evidence

### Lucidchart ERD export

1. In Lucidchart, create an Entity Relationship diagram and choose **Import from SQL database**.
2. Select PostgreSQL, copy the query Lucidchart provides, and run it against the assignment database in pgAdmin's Query Tool.
3. Paste or upload the query output in Lucidchart and import it. Arrange the entities so every table and relationship is readable.
4. Export and download the full diagram as `lucidchart_erd.png`, insert it in the report, and keep the editable Lucidchart document available for demonstration.

Lucid's import instructions: [Create an Entity Relationship Diagram in Lucidchart](https://help.lucid.co/hc/en-us/articles/16471565238292-Create-an-Entity-Relationship-Diagram-in-Lucidchart).

### pgAdmin routine and summary output screenshots

1. Connect pgAdmin to the same database used by the application.
2. Open and run [`evidence/pgadmin_routines.sql`](evidence/pgadmin_routines.sql), then save the Query Tool screenshot as `pgadmin_routines.png` with its function signatures and returned rows visible.
3. Open and run [`evidence/pgadmin_sales_summary.sql`](evidence/pgadmin_sales_summary.sql), then save the Query Tool screenshot as `pgadmin_sales_summary.png` with the combined-filter SQL and result visible.
4. Make the database name identifiable and the text legible in both screenshots. Place both in the report. Do not use the text inventory as a substitute for these screenshots.

## Final report check

- Replace the self-rating placeholders with ratings that match the evidence.
- For every criterion, include a short explanation, relevant repository/commit links, and screenshots where required.
- Keep screenshots readable and label what each one demonstrates.
- Verify all links from the saved report and confirm that the report and required screenshots are included in the submission location.

## GitHub submission setup

- Confirm `origin` points to your personal fork and `upstream` points to the course repository. This checkout currently has those two remotes configured.
- Add your module tutor as a collaborator to the personal GitHub repository, as required by the assignment appendix: open the repository **Settings → Collaborators → Add people**, search for the tutor's GitHub username, and send the invitation. Follow [GitHub's collaborator instructions](https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/repository-access-and-collaboration/inviting-collaborators-to-a-personal-repository).
- Push the final commits to `origin` and confirm the submitted branch is up to date.
