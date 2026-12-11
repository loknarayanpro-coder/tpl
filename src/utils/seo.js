import { useEffect } from 'react';

export function usePageMeta(title, description) {
  useEffect(() => {
    const base = 'Tirupati Premier League (TPL)';
    document.title = title ? `${title} | ${base}` : `${base} — The Battle Begins`;

    if (description) {
      let meta = document.querySelector('meta[name="description"]');
      if (!meta) {
        meta = document.createElement('meta');
        meta.name = 'description';
        document.head.appendChild(meta);
      }
      meta.content = description;
    }
  }, [title, description]);
}
