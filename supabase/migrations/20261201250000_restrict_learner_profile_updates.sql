-- Restrict browser updates on learners to the two approved profile fields.
-- PostgreSQL table-level UPDATE grants override attempts to revoke only one
-- column privilege, so revoke the table privilege before re-granting columns.

BEGIN;

REVOKE UPDATE ON TABLE public.learners FROM anon, authenticated;

GRANT UPDATE (display_name, grade)
  ON TABLE public.learners TO authenticated;

COMMIT;
