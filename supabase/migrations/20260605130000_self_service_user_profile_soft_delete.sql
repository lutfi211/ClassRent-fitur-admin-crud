-- Self-service user profile fields.
-- Idempotent guard for environments that do not yet have these columns.
-- This migration does not change RLS policies.

alter table public.users
  add column if not exists phone text,
  add column if not exists avatar_url text,
  add column if not exists deleted_at timestamptz,
  add column if not exists deletion_reason text;

create index if not exists idx_users_active
  on public.users(id)
  where deleted_at is null;
