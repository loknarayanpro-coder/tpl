-- ============================================================================
-- Amigos TPL Season 1: Official Contact Details & Tournament Links
-- Safe & idempotent: Run in Supabase SQL Editor.
-- ============================================================================

UPDATE public.tournament_settings
SET contact_info = COALESCE(contact_info, '{}'::jsonb) || jsonb_build_object(
  'email', 'manatirupaticricketplayers@gmail.com',
  'phone', '+91 9100198100',
  'address', 'TPL Secretariat, Tirupati, Andhra Pradesh, India',
  'social', COALESCE(contact_info->'social', '{}'::jsonb) || jsonb_build_object(
    'cricheroes', 'https://chshare.link/tournament/fvRKvv',
    'ndsport', 'https://ndsport.in/auction/owner/amigos-tpl-season-1/'
  )
)
WHERE id = 1;
