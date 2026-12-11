import React, { useEffect, useState } from 'react';
import { Plus, Trash2, Save } from 'lucide-react';
import { usePageMeta } from '../../utils/seo';
import { useToast } from '../../components/common/ToastContext';
import {
  getNews, saveNews, deleteNews,
  getAnnouncements, saveAnnouncement, deleteAnnouncement,
  getGallery, saveGalleryItem, deleteGalleryItem,
  getSponsors, saveSponsor, deleteSponsor,
} from '../../services/contentService';
import { updateTournamentSettings } from '../../services/settingsService';
import { uploadFileToBucket } from '../../services/storageService';
import { formatDate } from '../../utils/formatters';

export function AdminContent({ settings, onSettingsUpdated }) {
  usePageMeta('Content & About TPL Management', 'Manage News, Announcements, Gallery, Sponsors, and About TPL information.');
  const toast = useToast();
  const [tab, setTab] = useState('news');
  const [news, setNews] = useState([]);
  const [announcements, setAnnouncements] = useState([]);
  const [gallery, setGallery] = useState([]);
  const [sponsors, setSponsors] = useState([]);

  const [aboutForm, setAboutForm] = useState(settings?.about_content || {});
  const [newArticle, setNewArticle] = useState({ title: '', category: 'Tournament', excerpt: '', content: '', author_name: 'TPL Media Desk', image_url: '', is_published: true });
  const [newAnn, setNewAnn] = useState({ title: '', category: 'Tournament', body: '', is_pinned: false, is_published: true });
  const [newGallery, setNewGallery] = useState({ title: '', category: 'Tournament', media_type: 'image', media_url: '', caption: '', is_published: true });
  const [newSponsor, setNewSponsor] = useState({ name: '', tier: 'associate', description: '', website_url: '', logo_url: '', is_active: true });

  const loadAll = () => {
    getNews({ includeUnpublished: true }).then(setNews).catch(() => {});
    getAnnouncements({ includeUnpublished: true }).then(setAnnouncements).catch(() => {});
    getGallery({ includeUnpublished: true }).then(setGallery).catch(() => {});
    getSponsors({ includeInactive: true }).then(setSponsors).catch(() => {});
  };

  useEffect(() => { loadAll(); }, []);
  useEffect(() => { setAboutForm(settings?.about_content || {}); }, [settings]);

  const uploadMedia = async (bucket, file, setter) => {
    if (!file) return;
    try {
      const res = await uploadFileToBucket(bucket, file, 'media');
      setter(res.previewUrl || res.path);
      toast.success('Media uploaded.');
    } catch (err) {
      toast.error(err.message);
    }
  };

  const handleSaveAbout = async (e) => {
    e.preventDefault();
    try {
      const updated = await updateTournamentSettings({ about_content: aboutForm });
      onSettingsUpdated?.(updated);
      toast.success('About TPL content saved.');
    } catch (err) {
      toast.error(err.message);
    }
  };

  return (
    <div>
      <div className="section-header">
        <div>
          <div className="section-eyebrow">CMS & Editorial</div>
          <h1 className="section-title">Content Management</h1>
        </div>
      </div>

      <div className="tabs-row">
        <button type="button" className={`tab-btn ${tab === 'news' ? 'active' : ''}`} onClick={() => setTab('news')}>News ({news.length})</button>
        <button type="button" className={`tab-btn ${tab === 'announcements' ? 'active' : ''}`} onClick={() => setTab('announcements')}>Announcements ({announcements.length})</button>
        <button type="button" className={`tab-btn ${tab === 'gallery' ? 'active' : ''}`} onClick={() => setTab('gallery')}>Gallery ({gallery.length})</button>
        <button type="button" className={`tab-btn ${tab === 'sponsors' ? 'active' : ''}`} onClick={() => setTab('sponsors')}>Sponsors ({sponsors.length})</button>
        <button type="button" className={`tab-btn ${tab === 'about' ? 'active' : ''}`} onClick={() => setTab('about')}>About TPL</button>
      </div>

      {tab === 'news' && (
        <div style={{ display: 'flex', flexDirection: 'column', gap: '1.5rem' }}>
          <form
            className="tpl-card"
            onSubmit={async (e) => {
              e.preventDefault();
              await saveNews(newArticle);
              toast.success('News article published.');
              setNewArticle({ title: '', category: 'Tournament', excerpt: '', content: '', author_name: 'TPL Media Desk', image_url: '', is_published: true });
              loadAll();
            }}
          >
            <h3>Publish News Article</h3>
            <div className="form-grid">
              <div className="form-group">
                <label className="form-label">Headline</label>
                <input required className="form-control" value={newArticle.title} onChange={(e) => setNewArticle({ ...newArticle, title: e.target.value })} />
              </div>
              <div className="form-group">
                <label className="form-label">Category</label>
                <select className="form-control" value={newArticle.category} onChange={(e) => setNewArticle({ ...newArticle, category: e.target.value })}>
                  <option value="Tournament">Tournament</option>
                  <option value="Registration">Registration</option>
                  <option value="Auction">Auction</option>
                  <option value="Team">Team</option>
                  <option value="Match Report">Match Report</option>
                  <option value="Player Achievement">Player Achievement</option>
                </select>
              </div>
              <div className="form-group">
                <label className="form-label">Author</label>
                <input className="form-control" value={newArticle.author_name} onChange={(e) => setNewArticle({ ...newArticle, author_name: e.target.value })} />
              </div>
              <div className="form-group">
                <label className="form-label">Upload Image</label>
                <input type="file" accept="image/*" className="form-control" onChange={(e) => uploadMedia('news-media', e.target.files?.[0], (url) => setNewArticle((p) => ({ ...p, image_url: url })))} />
              </div>
              <div className="form-group full">
                <label className="form-label">Short Excerpt</label>
                <input className="form-control" value={newArticle.excerpt} onChange={(e) => setNewArticle({ ...newArticle, excerpt: e.target.value })} />
              </div>
              <div className="form-group full">
                <label className="form-label">Article Content</label>
                <textarea required rows={4} className="form-control" value={newArticle.content} onChange={(e) => setNewArticle({ ...newArticle, content: e.target.value })} />
              </div>
            </div>
            <button type="submit" className="btn btn-gold btn-sm" style={{ marginTop: '0.85rem' }}><Plus size={14} /> Publish Article</button>
          </form>

          <div className="grid grid-2">
            {news.map((n) => (
              <div key={n.id} className="tpl-card" style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'flex-start', gap: '1rem' }}>
                <div>
                  <span className="badge badge-blue">{n.category}</span>
                  <h4 style={{ margin: '0.3rem 0' }}>{n.title}</h4>
                  <div style={{ fontSize: '0.78rem', color: 'var(--slate-400)' }}>{formatDate(n.published_at)}</div>
                </div>
                <button type="button" className="btn btn-danger btn-sm" onClick={async () => { await deleteNews(n.id); loadAll(); }}><Trash2 size={14} /></button>
              </div>
            ))}
          </div>
        </div>
      )}

      {tab === 'announcements' && (
        <div style={{ display: 'flex', flexDirection: 'column', gap: '1.5rem' }}>
          <form
            className="tpl-card"
            onSubmit={async (e) => {
              e.preventDefault();
              await saveAnnouncement(newAnn);
              toast.success('Announcement saved.');
              setNewAnn({ title: '', category: 'Tournament', body: '', is_pinned: false, is_published: true });
              loadAll();
            }}
          >
            <h3>New Announcement</h3>
            <div className="form-grid">
              <div className="form-group">
                <label className="form-label">Title</label>
                <input required className="form-control" value={newAnn.title} onChange={(e) => setNewAnn({ ...newAnn, title: e.target.value })} />
              </div>
              <div className="form-group">
                <label className="form-label">Category</label>
                <select className="form-control" value={newAnn.category} onChange={(e) => setNewAnn({ ...newAnn, category: e.target.value })}>
                  <option value="Tournament">Tournament</option>
                  <option value="Registration">Registration</option>
                  <option value="Auction">Auction</option>
                  <option value="Match">Match</option>
                  <option value="General">General</option>
                </select>
              </div>
              <div className="form-group full">
                <label className="form-label">Message</label>
                <textarea required rows={3} className="form-control" value={newAnn.body} onChange={(e) => setNewAnn({ ...newAnn, body: e.target.value })} />
              </div>
            </div>
            <button type="submit" className="btn btn-gold btn-sm" style={{ marginTop: '0.85rem' }}><Plus size={14} /> Post Announcement</button>
          </form>

          <div className="grid grid-2">
            {announcements.map((a) => (
              <div key={a.id} className="tpl-card" style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'flex-start', gap: '1rem' }}>
                <div>
                  <span className="badge badge-gold">{a.category}</span>
                  <h4 style={{ margin: '0.3rem 0' }}>{a.title}</h4>
                  <p style={{ margin: 0, fontSize: '0.84rem', color: 'var(--slate-300)' }}>{a.body}</p>
                </div>
                <button type="button" className="btn btn-danger btn-sm" onClick={async () => { await deleteAnnouncement(a.id); loadAll(); }}><Trash2 size={14} /></button>
              </div>
            ))}
          </div>
        </div>
      )}

      {tab === 'gallery' && (
        <div style={{ display: 'flex', flexDirection: 'column', gap: '1.5rem' }}>
          <form
            className="tpl-card"
            onSubmit={async (e) => {
              e.preventDefault();
              await saveGalleryItem(newGallery);
              toast.success('Gallery item added.');
              setNewGallery({ title: '', category: 'Tournament', media_type: 'image', media_url: '', caption: '', is_published: true });
              loadAll();
            }}
          >
            <h3>Add Gallery Photo or Video</h3>
            <div className="form-grid">
              <div className="form-group">
                <label className="form-label">Title</label>
                <input required className="form-control" value={newGallery.title} onChange={(e) => setNewGallery({ ...newGallery, title: e.target.value })} />
              </div>
              <div className="form-group">
                <label className="form-label">Category</label>
                <select className="form-control" value={newGallery.category} onChange={(e) => setNewGallery({ ...newGallery, category: e.target.value })}>
                  <option value="Tournament">Tournament</option>
                  <option value="Teams">Teams</option>
                  <option value="Players">Players</option>
                  <option value="Auction">Auction</option>
                  <option value="Matches">Matches</option>
                  <option value="Awards">Awards</option>
                </select>
              </div>
              <div className="form-group">
                <label className="form-label">Media Type</label>
                <select className="form-control" value={newGallery.media_type} onChange={(e) => setNewGallery({ ...newGallery, media_type: e.target.value })}>
                  <option value="image">Image</option>
                  <option value="video">Authorized Video (YouTube/Vimeo)</option>
                </select>
              </div>
              <div className="form-group">
                <label className="form-label">{newGallery.media_type === 'image' ? 'Upload Photo' : 'YouTube / Vimeo URL'}</label>
                {newGallery.media_type === 'image' ? (
                  <input type="file" accept="image/*" className="form-control" onChange={(e) => uploadMedia('gallery-media', e.target.files?.[0], (url) => setNewGallery((p) => ({ ...p, media_url: url })))} />
                ) : (
                  <input className="form-control" value={newGallery.media_url} onChange={(e) => setNewGallery({ ...newGallery, media_url: e.target.value })} placeholder="https://youtube.com/watch?v=..." />
                )}
              </div>
              <div className="form-group full">
                <label className="form-label">Caption</label>
                <input className="form-control" value={newGallery.caption} onChange={(e) => setNewGallery({ ...newGallery, caption: e.target.value })} />
              </div>
            </div>
            <button type="submit" className="btn btn-gold btn-sm" style={{ marginTop: '0.85rem' }}><Plus size={14} /> Add to Gallery</button>
          </form>

          <div className="grid grid-3">
            {gallery.map((g) => (
              <div key={g.id} className="tpl-card" style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', gap: '0.75rem' }}>
                <div>
                  <span className="badge badge-gold">{g.category}</span>
                  <div style={{ fontWeight: 700, marginTop: '0.3rem' }}>{g.title}</div>
                </div>
                <button type="button" className="btn btn-danger btn-sm" onClick={async () => { await deleteGalleryItem(g.id); loadAll(); }}><Trash2 size={14} /></button>
              </div>
            ))}
          </div>
        </div>
      )}

      {tab === 'sponsors' && (
        <div style={{ display: 'flex', flexDirection: 'column', gap: '1.5rem' }}>
          <form
            className="tpl-card"
            onSubmit={async (e) => {
              e.preventDefault();
              await saveSponsor(newSponsor);
              toast.success('Sponsor saved.');
              setNewSponsor({ name: '', tier: 'associate', description: '', website_url: '', logo_url: '', is_active: true });
              loadAll();
            }}
          >
            <h3>Add Sponsor / Partner</h3>
            <div className="form-grid">
              <div className="form-group">
                <label className="form-label">Sponsor Name</label>
                <input required className="form-control" value={newSponsor.name} onChange={(e) => setNewSponsor({ ...newSponsor, name: e.target.value })} />
              </div>
              <div className="form-group">
                <label className="form-label">Tier</label>
                <select className="form-control" value={newSponsor.tier} onChange={(e) => setNewSponsor({ ...newSponsor, tier: e.target.value })}>
                  <option value="title">Title Sponsor</option>
                  <option value="associate">Associate Sponsor</option>
                  <option value="team">Team Sponsor</option>
                  <option value="official_partner">Official Partner</option>
                </select>
              </div>
              <div className="form-group">
                <label className="form-label">Website URL</label>
                <input type="url" className="form-control" value={newSponsor.website_url} onChange={(e) => setNewSponsor({ ...newSponsor, website_url: e.target.value })} />
              </div>
              <div className="form-group">
                <label className="form-label">Upload Logo</label>
                <input type="file" accept="image/*" className="form-control" onChange={(e) => uploadMedia('sponsor-logos', e.target.files?.[0], (url) => setNewSponsor((p) => ({ ...p, logo_url: url })))} />
              </div>
              <div className="form-group full">
                <label className="form-label">Description</label>
                <input className="form-control" value={newSponsor.description} onChange={(e) => setNewSponsor({ ...newSponsor, description: e.target.value })} />
              </div>
            </div>
            <button type="submit" className="btn btn-gold btn-sm" style={{ marginTop: '0.85rem' }}><Plus size={14} /> Add Sponsor</button>
          </form>

          <div className="grid grid-3">
            {sponsors.map((sp) => (
              <div key={sp.id} className="tpl-card" style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                <div>
                  <span className="badge badge-gold">{sp.tier}</span>
                  <div style={{ fontWeight: 700, marginTop: '0.25rem' }}>{sp.name}</div>
                </div>
                <button type="button" className="btn btn-danger btn-sm" onClick={async () => { await deleteSponsor(sp.id); loadAll(); }}><Trash2 size={14} /></button>
              </div>
            ))}
          </div>
        </div>
      )}

      {tab === 'about' && (
        <form className="tpl-card" onSubmit={handleSaveAbout}>
          <h3>Edit Official About TPL Content</h3>
          <div className="form-grid">
            {['introduction', 'vision', 'mission', 'history', 'format', 'playing_conditions', 'rules', 'eligibility', 'ground_info'].map((field) => (
              <div key={field} className="form-group full">
                <label className="form-label" style={{ textTransform: 'capitalize' }}>{field.replace('_', ' ')}</label>
                <textarea rows={2} className="form-control" value={aboutForm[field] || ''} onChange={(e) => setAboutForm({ ...aboutForm, [field]: e.target.value })} />
              </div>
            ))}
          </div>
          <button type="submit" className="btn btn-gold btn-sm" style={{ marginTop: '1rem' }}><Save size={14} /> Save About TPL</button>
        </form>
      )}
    </div>
  );
}
