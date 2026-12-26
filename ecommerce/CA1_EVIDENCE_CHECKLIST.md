# CA1 Report Evidence Checklist

Use this checklist while completing the individual report. The report should describe the work actually present in this repository and link directly to the supporting files, commits, and screenshots.

## Rubric evidence map

| Rubric area | Current implementation evidence | Evidence still needed in the report |
| --- | --- | --- |
| Database design | [`CreateDbTable.sql`](CreateDbTable.sql), [`ReviewCommentMigration.sql`](ReviewCommentMigration.sql), [`ecommerce_db_schema.sql`](ecommerce_db_schema.sql), [`database_erd.svg`](database_erd.svg), and [`evidence/database_erd.png`](evidence/database_erd.png) cover the seven tables and their keys and relationships. | Create or import the ERD in Lucidchart, export it from Lucidchart, and use that clear image in the report. The repository SVG/PNG are readable references, but are not proof of a Lucidchart export. Explain the main relationships and normalization choices in your own words. |
| Review database functions | `ReviewCommentMigration.sql` defines `create_review`, `update_review`, `delete_review`, and `get_reviews`. Creation is restricted to a product with a completed order by that member; updates and deletes are owner-scoped. [`assignment_database_inventory.txt`](evidence/assignment_database_inventory.txt) confirms the installed signatures and cascade rule. | Add a pgAdmin Query Tool screenshot showing the review routines, and application evidence for create, update, retrieve, delete, and rejection when a member has no completed order for the product. Existing screenshots are in `evidence/05_*` through `evidence/07_*` and `evidence/10_*` through `evidence/11_*`. |
| Comment database functions | `ReviewCommentMigration.sql` defines `create_comment`, `get_comments`, and `delete_comment`; review deletion cascades to comments, replies must belong to the same review, and the review author can only reply to another member's comment. The UI displays nested replies. [`assignment_database_inventory.txt`](evidence/assignment_database_inventory.txt) confirms the installed functions, cascade rule, and indexes. | Add a pgAdmin Query Tool screenshot showing the comment routines and application evidence for create, retrieve, delete, nested replies, and rejection of a top-level comment by the review author. Existing screenshots are in `evidence/08_*`, `evidence/09_*`, and `evidence/11_*` through `evidence/13_*`. Include [`authorization_results.txt`](evidence/authorization_results.txt) for owner-only deletion and review-delete cascade. |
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
- Module tutor collaborator: completed, per the student's confirmation on 2026-12-26.
- Push the final commits to `origin` and confirm the submitted branch is up to date.

## Final submission package

The brief lists a 4 January 2027, 12:00 pm deadline. The student's target is to finish by 3 January.

- Commit the readable database schema and routines export as [`functions_&_stored_procedures.sql`](functions_&_stored_procedures.sql) in the final GitHub commit.
- Export the completed report as `YourName_CA1Report.pdf`.
- Create `YourName_Code.zip` from the application source and exclude every `node_modules` folder.
- Create `YourName_Db.zip` containing [`ecommerce_db_backup.sql`](ecommerce_db_backup.sql), the plain SQL backup of the final project database. The matching custom-format archive is also available as `ecommerce_db_restore.backup`.
- Include the completed academic integrity declaration form from BrightSpace.
- Put the report PDF, source ZIP, database ZIP, and declaration form into one ZIP named `ModuleClass-YourStudentID-YourName_CA1.zip`.
- Open the final ZIP and check that all four required deliverables are present and readable before uploading to BrightSpace.
- [`package_ca1_submission.ps1`](../package_ca1_submission.ps1) assembles these three ZIPs after the report PDF and declaration form are ready. It takes the source ZIP from committed Git files and checks that `node_modules` is absent.
