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

Choose one setup method. Both expect an empty database named `ecommerce`.

### Restore the included database backup

Create the database, then restore the custom-format backup included in this folder:

```powershell
createdb -U postgres ecommerce
pg_restore -U postgres --no-owner --no-privileges -d ecommerce .\ecommerce_db_restore.backup
```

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
- Review and comment pages are under `/review`; the sales dashboard is at `/admin/dashboard/salesOrderSummary`
- The administrator sales summary API is protected by token and administrator-role checks

`ReviewCommentMigration.sql` adds the review/comment schema and functions to the original restored project database without rebuilding its existing tables. `SalesSummaryFunction.sql` installs the administrator summary function on its own. `ecommerce_db_schema.sql` is the readable schema and function export; `database_erd.svg` is the database relationship diagram.

See [DEMONSTRATION.md](DEMONSTRATION.md) for a repeatable member, comment, and administrator walkthrough, including the pgAdmin function queries and suggested interview points.
