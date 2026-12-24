import { defineConfig, loadEnv } from 'vite';
import react from '@vitejs/plugin-react';

function findPrefixedEnv(allEnv, exactKeys, suffixes) {
  for (const key of exactKeys) {
    const val = String(allEnv[key] || '').trim();
    if (val) return val;
  }
  const blocked = /(SERVICE|SECRET|JWT|POSTGRES|DATABASE|PASSWORD|TOKEN)/i;
  for (const [key, raw] of Object.entries(allEnv)) {
    if (blocked.test(key)) continue;
    if (suffixes.some((suffix) => key.toUpperCase().endsWith(suffix))) {
      const val = String(raw || '').trim();
      if (val) return val;
    }
  }
  return '';
}

export default defineConfig(({ mode }) => {
  const fileEnv = loadEnv(mode, process.cwd(), '');
  const mergedEnv = { ...fileEnv, ...process.env };

  // Explicit allowlist of safe public Supabase variables so both local VITE_* and
  // Vercel Supabase Integration (standard or custom-prefixed) work without exposing secrets.
  const supabaseUrl = findPrefixedEnv(
    mergedEnv,
    ['VITE_SUPABASE_URL', 'NEXT_PUBLIC_SUPABASE_URL', 'SUPABASE_URL'],
    ['_SUPABASE_URL']
  );
  const supabaseAnonKey = findPrefixedEnv(
    mergedEnv,
    [
      'VITE_SUPABASE_ANON_KEY',
      'NEXT_PUBLIC_SUPABASE_ANON_KEY',
      'NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY',
      'NEXT_PUBLIC_SUPABASE_PUBLISHABLE_DEFAULT_KEY',
      'SUPABASE_ANON_KEY',
      'SUPABASE_PUBLISHABLE_KEY',
      'SUPABASE_PUBLISHABLE_DEFAULT_KEY',
    ],
    ['_SUPABASE_ANON_KEY', '_SUPABASE_PUBLISHABLE_KEY', '_SUPABASE_PUBLISHABLE_DEFAULT_KEY']
  );

  return {
    plugins: [react()],
    define: {
      'import.meta.env.VITE_SUPABASE_URL': JSON.stringify(supabaseUrl),
      'import.meta.env.VITE_SUPABASE_ANON_KEY': JSON.stringify(supabaseAnonKey),
    },
    server: {
      port: 5173,
      open: false,
    },
    build: {
      outDir: 'dist',
      sourcemap: false,
      modulePreload: {
        resolveDependencies: (_filename, deps) => deps.filter((dep) => !dep.includes('admin-')),
      },
      rollupOptions: {
        output: {
          manualChunks: {
            react: ['react', 'react-dom', 'react-router-dom'],
            supabase: ['@supabase/supabase-js'],
            icons: ['lucide-react'],
            data: ['./src/db/season1Data.js', './src/db/demoStore.js'],
            admin: ['./src/pages/admin/adminRoutes.jsx'],
          },
        },
      },
    },
  };
});
