# GitHub Codespaces and Supabase

The app runtime uses Supabase PostgreSQL. The MariaDB service in `.devcontainer` is only a temporary source for the sample schema/data in `03_SourceCode/backend/src/core/database/ctdt.sql`; it is not the app's runtime database. The generated setup enables row-level security on imported tables and creates invoker-security views; the app's server connection uses the PostgreSQL connection URI and must remain server-side.

## Configure the Supabase secret

1. In Supabase, open **Connect** and copy the **Session pooler** PostgreSQL URI. Codespaces may be IPv4-only; Supabase documents the session pooler as its IPv4 connection option. Use the database password in this URI, not the Supabase `anon` or `service_role` API key.
2. In GitHub, open **Settings → Secrets and variables → Codespaces**, create a secret named `DATABASE_URL`, and paste the connection URI. Don't commit it or paste it into source files.
3. Create a Codespace from this repository. On start, the development MariaDB source is initialized from the sample SQL and the secret is written to ignored backend/frontend `.env` files with owner-only permissions.

If you add the secret after creating the Codespace, restart it so the lifecycle script can write the environment files.

## Import the sample database to an empty Supabase project

The sample dump is a MariaDB/MySQL dump. The included importer uses `pgloader` to create PostgreSQL tables, indexes, constraints, sequences, and copy sample rows. It uses `include no drop` so it won't drop target tables. Run this only against an empty Supabase project/database; don't point it at a project with data you need to keep.

```bash
sudo apt-get update && sudo apt-get install -y pgloader postgresql-client
cd 03_SourceCode/backend && npm run db:import:supabase-sample
```

The script also applies the PostgreSQL functions, views, and triggers generated from the repository's dump. It uses `include no drop`, so table creation fails safely if the target database already has conflicting objects. The sample import is intentionally separate from app startup.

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
