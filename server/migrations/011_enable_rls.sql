-- Up Migration
-- Row level security on every table in public (Supabase security advisor: "RLS Disabled in Public").
-- On Supabase, PostgREST exposes the public schema to the anon and authenticated roles through the project URL and its
-- public anon key, so without RLS anyone holding that key could read or change accounts, api_keys, sessions, payments...
-- The app never uses that API: it connects as the role that owns these tables (DATABASE_URL), and a table's owner is not
-- subject to RLS unless it is FORCEd. So RLS with no policies denies the API every row and changes nothing for the app.
-- A table added by a later migration needs its own ALTER TABLE ... ENABLE ROW LEVEL SECURITY.
DO $$
DECLARE t record;
BEGIN
  FOR t IN SELECT tablename FROM pg_tables WHERE schemaname = 'public' LOOP
    EXECUTE format('ALTER TABLE public.%I ENABLE ROW LEVEL SECURITY', t.tablename);
  END LOOP;
  -- Belt and braces on Supabase: take back the default grants to its API roles. These roles do not exist elsewhere.
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'anon') AND EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'authenticated') THEN
    REVOKE ALL ON ALL TABLES IN SCHEMA public FROM anon, authenticated;
    REVOKE ALL ON ALL SEQUENCES IN SCHEMA public FROM anon, authenticated;
  END IF;
END $$;

-- Down Migration
DO $$
DECLARE t record;
BEGIN
  FOR t IN SELECT tablename FROM pg_tables WHERE schemaname = 'public' LOOP
    EXECUTE format('ALTER TABLE public.%I DISABLE ROW LEVEL SECURITY', t.tablename);
  END LOOP;
END $$;
