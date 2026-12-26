# DBS CA1 Ecommerce Application

This project implements the ST0525 Database Systems CA1 review, comment, and administrator sales summary features.

## Requirements

- Node.js and npm
- PostgreSQL, with the PostgreSQL command line tools (`createdb`, `psql`, and `pg_restore`) available in the terminal

## Configure the application

From PowerShell, open this folder and create a local environment file:

```powershell
Copy-Item .env.example .env
```

Edit `.env` with the credentials for your local PostgreSQL server. Keep `.env` private; it is ignored by Git. Install the packages and start the app:

```powershell
npm install
npm start
```

The app uses `http://localhost:3000` by default. It reads the database connection settings from `.env`.

## Prepare the database

Choose one setup method. Each method expects an empty database named `ecommerce`.

### Restore the included database backup

Create the database, then restore the project-ready custom-format backup included in this folder. It contains the assignment restore data, CA1 functions, and demonstration reviews/comments:

```powershell
createdb -U postgres ecommerce
pg_restore -U postgres --no-owner --no-privileges -d ecommerce .\ecommerce_db_restore.backup
```

The plain SQL backup exported from the same final project database is [`ecommerce_db_backup.sql`](ecommerce_db_backup.sql). To restore that file instead, create an empty `ecommerce` database and run:

```powershell
createdb -U postgres ecommerce
psql -U postgres -d ecommerce -v ON_ERROR_STOP=1 -f .\ecommerce_db_backup.sql
```

### Apply CA1 features to the original assignment restore

The supplied `ecommerce_db_restore.sql` is a PostgreSQL custom-format archive despite its `.sql` extension. From this repository's `ecommerce` folder, restore it and install the CA1 functions and demonstration review/comment rows:

```powershell
createdb -U postgres ecommerce
pg_restore -U postgres --no-owner --no-privileges -d ecommerce ..\..\ecommerce_db_restore.sql
psql -U postgres -d ecommerce -v ON_ERROR_STOP=1 -f .\ReviewCommentMigration.sql
psql -U postgres -d ecommerce -v ON_ERROR_STOP=1 -f .\SalesSummaryFunction.sql
psql -U postgres -d ecommerce -v ON_ERROR_STOP=1 -f .\SeedReviewCommentData.sql
```

The review/comment seed script expects the original assignment member and product IDs. It should only be run once on a database that has not already been seeded with review/comment rows.

### Build a clean sample database

Create the database, then create the tables and functions before loading sample rows:

```powershell
createdb -U postgres ecommerce
psql -U postgres -d ecommerce -f .\CreateDbTable.sql
psql -U postgres -d ecommerce -f .\SeedData.sql
```

`CreateDbTable.sql` is intended for an empty project database; it drops and recreates the project tables. `SeedData.sql` adds sample members, products, orders, reviews, and comments. Do not run it again on an already seeded database because it inserts the same IDs.

## Local demonstration accounts

For the clean sample database created from `CreateDbTable.sql` and `SeedData.sql`, all seeded accounts use `Password1!`. With that setup, use `admin` to demonstrate the administrator dashboard, or `johnsmith` to demonstrate member review and comment features. These credentials are only for the local sample database.

## CA1 features

- Review database functions: `create_review`, `update_review`, `delete_review`, and `get_reviews`
- Comment database functions: `create_comment`, `get_comments`, and `delete_comment`
- Administrator summary function: `get_sale_order_summary`
- Review creation checks in the database that the member has a completed order for the product. The database also enforces review ownership, comment ownership, same-review replies, and the rule that a review author can reply only to another member's comment.
- Review and comment pages are under `/review`; the sales dashboard is at `/admin/dashboard/salesOrderSummary`
- The administrator sales summary API is protected by token and administrator-role checks

`ReviewCommentMigration.sql` adds the review/comment schema and functions to the original restored project database without rebuilding its existing tables. Its indexes support a member's ordered review list, ordered comments per review, and parent-comment lookups. `SalesSummaryFunction.sql` installs the administrator summary function on its own. `SeedReviewCommentData.sql` adds demonstration review/comment rows to the original assignment restore. `ecommerce_db_schema.sql` is the readable schema and function export; `database_erd.svg` is the database relationship diagram.

See [DEMONSTRATION.md](DEMONSTRATION.md) for a repeatable member, comment, and administrator walkthrough, including the pgAdmin function queries and suggested interview points.

See [CA1_EVIDENCE_CHECKLIST.md](CA1_EVIDENCE_CHECKLIST.md) for the rubric-to-evidence map and the remaining Lucidchart and pgAdmin screenshot steps for the individual report.

The final plain SQL schema export, including the database routines, is [`functions_&_stored_procedures.sql`](functions_&_stored_procedures.sql). Refresh it from the final database before the final commit.

After the report PDF and declaration form are ready, run `package_ca1_submission.ps1` from the repository root to create the source ZIP, database ZIP, and combined submission ZIP. The script requires a clean branch synchronized with its upstream, excludes `node_modules`, and refuses to overwrite existing output files. Supply the exact module class, student ID, student name, report PDF path, declaration form path, and an output directory:

```powershell
.\package_ca1_submission.ps1 `
  -ModuleClass 'DIT2B01' `
  -StudentId 'YOUR_STUDENT_ID' `
  -StudentName 'YourName' `
  -ReportPdf 'C:\path\to\YourName_CA1Report.pdf' `
  -DeclarationForm 'C:\path\to\Declaration.docx' `
  -OutputDirectory '.\submission'
```
