# GitHub Codespaces and Supabase

The app runtime uses Supabase PostgreSQL. The MariaDB service in `.devcontainer` is only a temporary source for the sample schema/data in `03_SourceCode/backend/src/core/database/ctdt.sql`; it is not the app's runtime database. The generated setup enables row-level security on imported tables and creates invoker-security views; the app's server connection uses the PostgreSQL connection URI and must remain server-side.

## Configure the Supabase secret

1. In Supabase, open **Connect** and copy the **Session pooler** PostgreSQL URI. Codespaces may be IPv4-only; Supabase documents the session pooler as its IPv4 connection option. Use the database password in this URI, not the Supabase `anon` or `service_role` API key.
2. In GitHub, open **Settings → Secrets and variables → Codespaces**, create a secret named `DATABASE_URL`, and paste the connection URI. Don't commit it or paste it into source files.
3. Create or restart the Codespace after adding secrets. On start, the development MariaDB source is initialized from the sample SQL, and `DATABASE_URL` plus the exact forwarded port **3000** origin are written to ignored backend/frontend `.env` files with owner-only permissions. The origin is derived from `CODESPACE_NAME`; the exact `http://localhost:3000` origin is also allowed for local previews. Set the optional `TRUSTED_ORIGINS` secret only to override the forwarded origin or add multiple exact origins, comma-separated without wildcards.

The app always uses TLS for PostgreSQL connections. To validate the server certificate as well as encrypt traffic, download the database CA certificate in Supabase **Database Settings → SSL Configuration** and add it as the optional Codespaces secret `DATABASE_SSL_CA` in PEM format. Without that CA secret, the app uses TLS encryption in `sslmode=require` compatibility mode.

If you add or change a secret after creating the Codespace, restart it so the lifecycle script can write the environment files. Restart the frontend development server after the environment files change so Next.js loads the updated values.

## Import the sample database to an empty Supabase project

The sample dump is a MariaDB/MySQL dump. The included importer uses `pgloader` to create PostgreSQL tables and copy sample rows. The generated SQL migration then installs primary/unique keys, indexes, foreign keys, check constraints, defaults, functions, views, and triggers. It maps the source schema to `public` and uses `include no drop`, so it won't drop target tables. Run the importer only against an empty Supabase project/database; don't point it at a project with data you need to keep.

```bash
sudo apt-get update && sudo apt-get install -y pgloader postgresql-client
cd 03_SourceCode/backend && npm run db:import:supabase-sample
```

The script stops before installing the generated migration if `pgloader` reports an error. The sample import is intentionally separate from app startup.

If pgloader has already copied sample rows but the generated migration did not finish, **do not rerun the importer**, because it can copy duplicate rows. After updating the repository, apply the generated migration to the existing imported tables instead:

```bash
cd 03_SourceCode/backend
psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f ../../supabase/migrations/20261202000000_mysql_objects.sql
```

## Run the app

After the sample import completes, start the backend and frontend in separate terminals:

```bash
cd 03_SourceCode/backend && npm run start:dev
```

```bash
cd 03_SourceCode/frontend && npm run dev -- --hostname 0.0.0.0
```

Open forwarded port **3000**. Port **3002** is the backend API. Use the Codespaces **Ports** tab to control who can access the demo.

## Keep using Git

Codespaces is attached to this GitHub repository. Continue working with branches, commits, and `git push` in the terminal. Invite the instructor under **Settings → Collaborators → Add people** after pushing, as planned.

## Database/API keys

This app connects to PostgreSQL with a server-side `DATABASE_URL`. It does not use a Supabase browser key to access tables. Never put the database password or `service_role` key in frontend code or commit them to Git. `JWT_SECRET` is a separate app signing secret and must be generated specifically for a real deployment.
