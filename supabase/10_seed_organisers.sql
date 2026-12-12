-- ============================================================================
-- Amigos TPL Season 1: Seed Tournament Organisers in about_content.committee
-- Safe & idempotent: Run in Supabase SQL Editor.
-- Edit the 'name' / 'role' strings anytime via SQL or /admin/content -> Organisers.
-- ============================================================================

UPDATE public.tournament_settings
SET about_content = COALESCE(about_content, '{}'::jsonb) || jsonb_build_object(
  'committee',
  jsonb_build_array(
    jsonb_build_object(
      'name', 'Amigos TPL Organiser',
      'role', 'Founder & Tournament Organiser',
      'phone', '+91 9100198100',
      'bio', 'Amigos TPL Season 1 Organizing Committee — Operations, Franchises & Match Coordination.',
      'photo_url', '/images/organisers/organiser-1.jpg'
    ),
    jsonb_build_object(
      'name', 'Amigos TPL Co-Organiser',
      'role', 'Tournament Organiser & Operations',
      'phone', '+91 9100198100',
      'bio', 'Amigos TPL Season 1 Organizing Committee — Player Registrations, Auction & League Governance.',
      'photo_url', '/images/organisers/organiser-2.jpg'
    )
  )
)
WHERE id = 1;
