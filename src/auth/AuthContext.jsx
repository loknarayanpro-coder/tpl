import React, { createContext, useContext, useEffect, useState, useCallback, useRef } from 'react';
import { supabase, isSupabaseConfigured } from '../db/supabaseClient';
import { isDemoModeActive } from '../db/demoStore';

const AuthContext = createContext(null);

export function AuthProvider({ children }) {
  const [user, setUser] = useState(null);
  const [profile, setProfile] = useState(null);
  const [roles, setRoles] = useState([]);
  const [loading, setLoading] = useState(true);
  const [passwordRecoveryPending, setPasswordRecoveryPending] = useState(() => {
    if (typeof window === 'undefined') return false;
    return window.location.hash.includes('type=recovery');
  });
  const loadedUserIdRef = useRef(null);
  const [demoRole, setDemoRole] = useState(() => {
    try {
      return localStorage.getItem('tpl_demo_role') || 'visitor';
    } catch {
      return 'visitor';
    }
  });

  const loadUserContext = useCallback(async (authUser, { force = false } = {}) => {
    if (!authUser || !supabase) {
      loadedUserIdRef.current = null;
      setProfile(null);
      setRoles([]);
      return;
    }
    if (!force && loadedUserIdRef.current === authUser.id) {
      return;
    }
    loadedUserIdRef.current = authUser.id;
    try {
      const [{ data: prof }, { data: roleRows }] = await Promise.all([
        supabase.from('profiles').select('*').eq('id', authUser.id).maybeSingle(),
        supabase.from('user_roles').select('role').eq('user_id', authUser.id),
      ]);
      setProfile(prof || { id: authUser.id, email: authUser.email, full_name: authUser.email });
      setRoles((roleRows || []).map((r) => r.role));
    } catch {
      loadedUserIdRef.current = null;
      setRoles([]);
    }
  }, []);

  useEffect(() => {
    if (!isSupabaseConfigured || !supabase) {
      setLoading(false);
      return;
    }

    let mounted = true;
    supabase.auth.getSession().then(async ({ data: { session } }) => {
      if (!mounted) return;
      const authUser = session?.user ?? null;
      setUser(authUser);
      await loadUserContext(authUser);
      if (mounted) setLoading(false);
    });

    const { data: subscription } = supabase.auth.onAuthStateChange(async (event, session) => {
      const authUser = session?.user ?? null;
      if (event === 'PASSWORD_RECOVERY') {
        setPasswordRecoveryPending(true);
      } else if (event === 'SIGNED_OUT') {
        setPasswordRecoveryPending(false);
      }
      setUser(authUser);
      await loadUserContext(authUser, { force: event === 'SIGNED_IN' || event === 'USER_UPDATED' });
      setLoading(false);
    });

    return () => {
      mounted = false;
      subscription?.subscription?.unsubscribe();
    };
  }, [loadUserContext]);

  const effectiveRoles = !isSupabaseConfigured && isDemoModeActive() && demoRole !== 'visitor'
    ? [demoRole]
    : roles;

  const isSuperAdmin = effectiveRoles.includes('super_admin');
  const isTournamentAdmin = effectiveRoles.includes('tournament_admin');
  const isAdmin = isSuperAdmin || isTournamentAdmin;
  const isScorer = effectiveRoles.includes('scorer');
  const isScorerOrAdmin = isAdmin || isScorer;
  const isPlayer = effectiveRoles.includes('player');

  const hasAnyRole = (allowed = []) => allowed.some((r) => effectiveRoles.includes(r));

  const switchDemoRole = (role) => {
    if (isSupabaseConfigured) return;
    setDemoRole(role);
    try {
      localStorage.setItem('tpl_demo_role', role);
    } catch {
      // ignore
    }
  };

  const signIn = async (email, password) => {
    if (!supabase) throw new Error('Supabase is not configured.');
    const { data, error } = await supabase.auth.signInWithPassword({ email, password });
    if (error) throw error;
    return data;
  };

  const signUp = async (email, password, fullName) => {
    if (!supabase) throw new Error('Supabase is not configured.');
    const { data, error } = await supabase.auth.signUp({
      email,
      password,
      options: { data: { full_name: fullName } },
    });
    if (error) throw error;
    return data;
  };

  const signOut = async () => {
    setPasswordRecoveryPending(false);
    if (!supabase) {
      switchDemoRole('visitor');
      return;
    }
    const { error } = await supabase.auth.signOut();
    if (error) throw error;
    loadedUserIdRef.current = null;
    setUser(null);
    setProfile(null);
    setRoles([]);
  };

  const sendPasswordReset = async (email) => {
    if (!supabase) throw new Error('Supabase is not configured.');
    const { error } = await supabase.auth.resetPasswordForEmail(email, {
      redirectTo: `${window.location.origin}/login`,
    });
    if (error) throw error;
  };

  const updatePassword = async (newPassword) => {
    if (!supabase) throw new Error('Supabase is not configured.');
    const { data, error } = await supabase.auth.updateUser({ password: newPassword });
    if (error) throw error;
    setPasswordRecoveryPending(false);
    return data;
  };

  return (
    <AuthContext.Provider
      value={{
        user: !isSupabaseConfigured && isDemoModeActive() && demoRole !== 'visitor'
          ? { id: 'demo-user', email: `${demoRole}@demo.tpl.local` }
          : user,
        profile,
        roles: effectiveRoles,
        loading,
        isSuperAdmin,
        isTournamentAdmin,
        isAdmin,
        isScorer,
        isScorerOrAdmin,
        isPlayer,
        hasAnyRole,
        signIn,
        signUp,
        signOut,
        sendPasswordReset,
        updatePassword,
        passwordRecoveryPending,
        clearPasswordRecovery: () => setPasswordRecoveryPending(false),
        demoRole,
        switchDemoRole,
      }}
    >
      {children}
    </AuthContext.Provider>
  );
}

export function useAuth() {
  const ctx = useContext(AuthContext);
  if (!ctx) throw new Error('useAuth must be used inside AuthProvider');
  return ctx;
}
