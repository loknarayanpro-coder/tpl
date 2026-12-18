-- ============================================================================
-- TIRUPATI PREMIER LEAGUE (TPL) - 04_storage.sql
-- Supabase Storage Buckets, Size/Mime Constraints & Access Policies
-- ============================================================================

-- Create buckets
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES
  ('player-photos', 'player-photos', TRUE, 5242880, ARRAY['image/jpeg', 'image/png', 'image/webp']),
  ('player-certificates', 'player-certificates', FALSE, 10485760, ARRAY['image/jpeg', 'image/png', 'application/pdf']),
  ('team-assets', 'team-assets', TRUE, 5242880, ARRAY['image/jpeg', 'image/png', 'image/webp']),
  ('news-media', 'news-media', TRUE, 5242880, ARRAY['image/jpeg', 'image/png', 'image/webp']),
  ('gallery-media', 'gallery-media', TRUE, 10485760, ARRAY['image/jpeg', 'image/png', 'image/webp']),
  ('sponsor-logos', 'sponsor-logos', TRUE, 5242880, ARRAY['image/jpeg', 'image/png', 'image/webp']),
  ('official-docs', 'official-docs', TRUE, 15728640, ARRAY['application/pdf'])
ON CONFLICT (id) DO UPDATE SET
  public = EXCLUDED.public,
  file_size_limit = EXCLUDED.file_size_limit,
  allowed_mime_types = EXCLUDED.allowed_mime_types;

-- Public read policies for public asset buckets
DROP POLICY IF EXISTS "public_assets_select" ON storage.objects;
CREATE POLICY "public_assets_select" ON storage.objects
  FOR SELECT USING (
    bucket_id IN ('team-assets', 'news-media', 'gallery-media', 'sponsor-logos', 'official-docs')
  );

-- Player photos: public can read ONLY if linked to an approved & published player, OR if admin
DROP POLICY IF EXISTS "player_photos_approved_or_admin_select" ON storage.objects;
CREATE POLICY "player_photos_approved_or_admin_select" ON storage.objects
  FOR SELECT USING (
    bucket_id = 'player-photos' AND (
      public.is_admin(auth.uid())
      OR EXISTS (
        SELECT 1 FROM public.players p
        WHERE p.photo_path = name
          AND p.application_status = 'approved'
          AND p.is_published = TRUE
      )
    )
  );

-- Player certificates: strictly private (Admin only via signed URL)
DROP POLICY IF EXISTS "player_certs_admin_select" ON storage.objects;
CREATE POLICY "player_certs_admin_select" ON storage.objects
  FOR SELECT USING (
    bucket_id = 'player-certificates' AND public.is_admin(auth.uid())
  );

-- Registration uploads: allow upload ONLY when registrations are open (or admin), into 'registrations/' prefix without path traversal
DROP POLICY IF EXISTS "registration_upload_photos" ON storage.objects;
CREATE POLICY "registration_upload_photos" ON storage.objects
  FOR INSERT WITH CHECK (
    bucket_id IN ('player-photos', 'player-certificates')
    AND (
      public.is_admin(auth.uid())
      OR (
        name LIKE 'registrations/%'
        AND name NOT LIKE '%..%'
        AND octet_length(name) < 256
        AND EXISTS (
          SELECT 1 FROM public.tournament_settings ts
          WHERE ts.id = 1 AND ts.registration_open = TRUE
        )
      )
    )
  );

-- Admin write/delete policies across all TPL buckets
DROP POLICY IF EXISTS "admin_manage_storage" ON storage.objects;
CREATE POLICY "admin_manage_storage" ON storage.objects
  FOR ALL USING (
    bucket_id IN ('player-photos', 'player-certificates', 'team-assets', 'news-media', 'gallery-media', 'sponsor-logos', 'official-docs')
    AND public.is_admin(auth.uid())
  )
  WITH CHECK (
    bucket_id IN ('player-photos', 'player-certificates', 'team-assets', 'news-media', 'gallery-media', 'sponsor-logos', 'official-docs')
    AND public.is_admin(auth.uid())
  );
