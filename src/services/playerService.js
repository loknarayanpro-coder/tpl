import { supabase, isSupabaseConfigured } from '../db/supabaseClient';
import { getDemoDb, saveDemoDb, isDemoModeActive } from '../db/demoStore';
import { uploadFileToBucket, getSignedStorageUrl } from './storageService';
import { cachedFetch, invalidateCache } from '../utils/fastCache';

const REG_COOLDOWN_KEY = 'tpl_last_reg_submit';

export async function getPublicPlayers({ search = '', role = '', teamId = '', district = '', sortBy = 'name' } = {}) {
  return cachedFetch(`players:public:${search}:${role}:${teamId}:${district}:${sortBy}`, async () => {
    if (!isSupabaseConfigured || !supabase) {
      if (!isDemoModeActive()) return [];
      const db = getDemoDb();
      const teamMap = Object.fromEntries(db.teams.map((t) => [t.id, t]));
      let list = db.players
        .filter((p) => p.application_status === 'approved' && p.is_published)
        .map((p) => {
          const t = teamMap[p.current_team_id];
          return {
            ...p,
            team_name: t?.name || null,
            team_short_code: t?.short_code || null,
            team_slug: t?.slug || null,
            team_primary_color: t?.primary_color || null,
          };
        });

      if (search) {
        const q = search.toLowerCase();
        list = list.filter((p) => p.full_name.toLowerCase().includes(q) || (p.player_code || '').toLowerCase().includes(q));
      }
      if (role) list = list.filter((p) => p.playing_role === role);
      if (teamId) list = list.filter((p) => p.current_team_id === teamId);
      if (district) list = list.filter((p) => p.district?.toLowerCase() === district.toLowerCase());
      list.sort((a, b) => sortBy === 'name' ? a.full_name.localeCompare(b.full_name) : new Date(b.created_at) - new Date(a.created_at));
      return list;
    }

    let query = supabase.from('v_public_players').select('*');
    if (role) query = query.eq('playing_role', role);
    if (teamId) query = query.eq('current_team_id', teamId);
    if (district) query = query.ilike('district', district);
    if (search) {
      const safeSearch = search.replace(/[,()*%]/g, '').trim();
      if (safeSearch) {
        query = query.or(`full_name.ilike.%${safeSearch}%,player_code.ilike.%${safeSearch}%`);
      }
    }
    query = query.order(sortBy === 'name' ? 'full_name' : 'created_at', { ascending: sortBy === 'name' });

    const { data, error } = await query;
    if (error) throw error;
    return data || [];
  });
}

export async function getPublicPlayerById(id) {
  if (!isSupabaseConfigured || !supabase) {
    if (!isDemoModeActive()) return null;
    const db = getDemoDb();
    const p = db.players.find((x) => x.id === id && x.application_status === 'approved' && x.is_published);
    if (!p) return null;
    const t = db.teams.find((tm) => tm.id === p.current_team_id);
    return { ...p, team_name: t?.name || null, team_short_code: t?.short_code || null, team_slug: t?.slug || null, team_primary_color: t?.primary_color || null };
  }

  const { data, error } = await supabase
    .from('v_public_players')
    .select('*')
    .eq('id', id)
    .maybeSingle();
  if (error) throw error;
  return data;
}

export async function submitPlayerRegistration(formData, files = {}) {
  // Client-side rate-limit guard (30 seconds between submissions)
  try {
    const last = Number(localStorage.getItem(REG_COOLDOWN_KEY) || 0);
    if (Date.now() - last < 30000) {
      throw new Error('Please wait 30 seconds before submitting another registration.');
    }
  } catch (err) {
    if (err.message.includes('Please wait')) throw err;
  }

  if (isSupabaseConfigured && supabase) {
    const { data: ts } = await supabase
      .from('tournament_settings')
      .select('registration_open, about_content')
      .eq('id', 1)
      .maybeSingle();
    const isRegOpen = Boolean(ts?.about_content?.registration_configured) && Boolean(ts?.registration_open);
    if (!isRegOpen) {
      throw new Error('Player registration is currently closed.');
    }
  }

  let photoPath = null;
  if (files.profilePhoto) {
    const uploaded = await uploadFileToBucket('player-photos', files.profilePhoto, 'registrations', { allowPdf: false });
    photoPath = uploaded.previewUrl && !isSupabaseConfigured ? uploaded.previewUrl : uploaded.path;
  }

  if (!isSupabaseConfigured || !supabase) {
    if (!isDemoModeActive()) {
      throw new Error('Supabase is not configured. Configure .env or enable Demo Preview Mode to test.');
    }
    const db = getDemoDb();
    const dup = db.players.find(
      (p) =>
        p.application_status !== 'rejected' &&
        (p.email?.toLowerCase() === formData.email.trim().toLowerCase() ||
          String(p.mobile || '').replace(/\D/g, '') === String(formData.mobile || '').replace(/\D/g, ''))
    );
    if (dup) {
      throw new Error('An active registration already exists for this email or mobile number.');
    }
    const id = `p-${Date.now()}`;
    const regCode = `TPL-2026-${String(db.players.length + 101).padStart(4, '0')}`;
    const pin = Math.random().toString(36).slice(2, 10).toUpperCase();
    const newPlayer = {
      id,
      registration_code: regCode,
      tracking_pin: pin,
      ...formData,
      photo_path: photoPath,
      application_status: 'pending',
      admin_remarks: '',
      is_published: false,
      is_featured: false,
      created_at: new Date().toISOString(),
    };
    db.players.unshift(newPlayer);
    saveDemoDb(db);
    try { localStorage.setItem(REG_COOLDOWN_KEY, String(Date.now())); } catch { /* ignore */ }
    return {
      player_id: id,
      registration_code: regCode,
      verification_code: pin,
      application_status: 'pending',
    };
  }

  const { data: result, error } = await supabase.rpc('submit_player_registration', {
    p_full_name: formData.full_name,
    p_dob: formData.dob,
    p_gender: formData.gender,
    p_mobile: formData.mobile,
    p_email: formData.email,
    p_city: formData.city,
    p_district: formData.district,
    p_state: formData.state,
    p_playing_role: formData.playing_role,
    p_batting_style: formData.batting_style,
    p_bowling_style: formData.bowling_style,
    p_years_experience: Number(formData.years_experience || 0),
    p_previous_club: formData.previous_club || null,
    p_preferred_position: formData.preferred_position || null,
    p_district_level: Boolean(formData.district_level),
    p_state_level: Boolean(formData.state_level),
    p_other_tournament: Boolean(formData.other_tournament),
    p_tournament_history: formData.tournament_history || [],
    p_photo_path: photoPath,
    p_declaration_accepted: Boolean(formData.declaration_accepted),
    p_guardian_consent: Boolean(formData.guardian_consent),
  });

  if (error) throw error;

  // Upload and attach private documents securely using returned verification_code
  const docEntries = [
    { file: files.profilePhoto, type: 'profile_photo', bucket: 'player-photos', allowPdf: false, existingPath: photoPath },
    { file: files.certificate, type: 'certificate', bucket: 'player-certificates', allowPdf: true },
    { file: files.tournamentPhoto, type: 'tournament_photo', bucket: 'player-certificates', allowPdf: true },
    { file: files.supportingDoc, type: 'supporting_doc', bucket: 'player-certificates', allowPdf: true },
  ];

  const docWarnings = [];
  for (const item of docEntries) {
    if (!item.file) continue;
    try {
      let filePath = item.existingPath;
      if (!filePath) {
        const uploaded = await uploadFileToBucket(item.bucket, item.file, 'registrations', { allowPdf: item.allowPdf });
        filePath = uploaded.path;
      }
      const { error: docError } = await supabase.rpc('attach_player_document', {
        p_player_id: result.player_id,
        p_verification_code: result.verification_code,
        p_doc_type: item.type,
        p_bucket_name: item.bucket,
        p_file_path: filePath,
        p_file_name: item.file.name,
        p_mime_type: item.file.type,
        p_file_size: item.file.size,
      });
      if (docError) throw docError;
    } catch (docErr) {
      docWarnings.push(`${item.file.name}: ${docErr.message || 'upload failed'}`);
    }
  }

  invalidateCache('players:', 'admin:');
  try { localStorage.setItem(REG_COOLDOWN_KEY, String(Date.now())); } catch { /* ignore */ }
  return { ...result, docWarnings };
}

export async function trackApplication({ registrationCode, verificationCode, dob }) {
  if (!isSupabaseConfigured || !supabase) {
    if (!isDemoModeActive()) return { found: false };
    const db = getDemoDb();
    const match = db.players.find(
      (p) =>
        p.registration_code?.toUpperCase() === registrationCode.trim().toUpperCase() &&
        p.tracking_pin?.toUpperCase() === verificationCode.trim().toUpperCase() &&
        p.dob === dob
    );
    if (!match) return { found: false };
    return {
      found: true,
      registration_code: match.registration_code,
      full_name: match.full_name,
      playing_role: match.playing_role,
      district: match.district,
      application_status: match.application_status,
      admin_remarks: match.admin_remarks,
      player_code: match.player_code,
      submitted_at: match.created_at,
      reviewed_at: match.reviewed_at || null,
    };
  }

  const { data, error } = await supabase.rpc('track_player_application', {
    p_registration_code: registrationCode,
    p_verification_code: verificationCode,
    p_dob: dob,
  });
  if (error) throw error;
  return data;
}

// Admin Operations
export async function adminGetAllPlayers({ status = '', search = '' } = {}) {
  return cachedFetch(`players:admin:${status}:${search}`, async () => {
    if (!isSupabaseConfigured || !supabase) {
      if (!isDemoModeActive()) return [];
      let list = [...getDemoDb().players];
      if (status) list = list.filter((p) => p.application_status === status);
      if (search) {
        const q = search.toLowerCase();
        list = list.filter(
          (p) =>
            p.full_name.toLowerCase().includes(q) ||
            (p.registration_code || '').toLowerCase().includes(q) ||
            (p.email || '').toLowerCase().includes(q)
        );
      }
      return list;
    }

    let query = supabase.from('players').select('*, player_documents(*)').order('created_at', { ascending: false });
    if (status) query = query.eq('application_status', status);
    if (search) {
      const safeSearch = search.replace(/[,()*%]/g, '').trim();
      if (safeSearch) {
        query = query.or(`full_name.ilike.%${safeSearch}%,registration_code.ilike.%${safeSearch}%,email.ilike.%${safeSearch}%`);
      }
    }
    const { data, error } = await query;
    if (error) throw error;
    return data || [];
  }, 60000);
}

export async function adminUpdatePlayer(playerId, updates) {
  if (!isSupabaseConfigured || !supabase) {
    const db = getDemoDb();
    db.players = db.players.map((p) => (p.id === playerId ? { ...p, ...updates, updated_at: new Date().toISOString() } : p));
    saveDemoDb(db);
    invalidateCache('players:', 'teams:', 'auction:', 'admin:');
    return db.players.find((p) => p.id === playerId);
  }

  const { data, error } = await supabase
    .from('players')
    .update(updates)
    .eq('id', playerId)
    .select()
    .single();
  if (error) throw error;

  await supabase.rpc('log_audit_event', {
    p_action: 'UPDATE_PLAYER',
    p_entity_table: 'players',
    p_entity_id: playerId,
    p_details: { status: updates.application_status, is_published: updates.is_published },
  });
  invalidateCache('players:', 'teams:', 'auction:', 'admin:');
  return data;
}

export async function adminCreatePlayer(playerPayload) {
  if (!isSupabaseConfigured || !supabase) {
    const db = getDemoDb();
    const id = `p-${Date.now()}`;
    const regCode = `TPL-ADM-${String(db.players.length + 101)}`;
    const record = {
      id,
      registration_code: regCode,
      tracking_pin: 'ADMINADD',
      player_code: `TPL-${String(db.players.length + 101)}`,
      ...playerPayload,
      application_status: playerPayload.application_status || 'approved',
      is_published: playerPayload.is_published ?? true,
      created_at: new Date().toISOString(),
    };
    db.players.unshift(record);
    saveDemoDb(db);
    invalidateCache('players:', 'teams:', 'auction:', 'admin:');
    return record;
  }

  const regCode = `TPL-ADM-${Date.now().toString(36).toUpperCase()}`;
  const cleanPayload = { ...playerPayload };
  if (!cleanPayload.player_code) delete cleanPayload.player_code;
  const { data, error } = await supabase
    .from('players')
    .insert({
      ...cleanPayload,
      registration_code: regCode,
      tracking_token_hash: 'admin_created',
      declaration_accepted: true,
      guardian_consent: true,
    })
    .select()
    .single();
  if (error) throw error;
  invalidateCache('players:', 'teams:', 'auction:', 'admin:');
  return data;
}

export async function getPlayerDocumentSignedUrl(doc) {
  if (!doc) return '';
  if (!isSupabaseConfigured || !supabase) return doc.file_path || '';
  return getSignedStorageUrl(doc.bucket_name, doc.file_path, 300);
}
