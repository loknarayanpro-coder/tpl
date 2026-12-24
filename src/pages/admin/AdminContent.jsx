import React, { useEffect, useRef, useState } from 'react';
import { Plus, Trash2, Save, ArrowUp, ArrowDown, Edit3, Eye, X, Image as ImageIcon, Loader2 } from 'lucide-react';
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
import { sanitizeMediaUrl } from '../../utils/validators';

export function AdminContent({ settings, onSettingsUpdated }) {
  usePageMeta('Content & About TPL Management', 'Manage News, Announcements, Gallery, Sponsors, Organisers, and About TPL information.');
  const toast = useToast();
  const [tab, setTab] = useState('news');
  const [news, setNews] = useState([]);
  const [announcements, setAnnouncements] = useState([]);
  const [gallery, setGallery] = useState([]);
  const [sponsors, setSponsors] = useState([]);

  const [aboutForm, setAboutForm] = useState(settings?.about_content || {});
  const [newOrganiser, setNewOrganiser] = useState({ name: '', role: 'Tournament Organiser & Coordinator', phone: '', email: '', bio: '', photo_url: '' });
  const [editingOrgIdx, setEditingOrgIdx] = useState(null);
  const [newArticle, setNewArticle] = useState({ title: '', category: 'Tournament', excerpt: '', content: '', author_name: 'TPL Media Desk', image_url: '', is_published: true });
  const [newsImagePreview, setNewsImagePreview] = useState('');
  const [newsImageUploading, setNewsImageUploading] = useState(false);
  const [lightboxImage, setLightboxImage] = useState(null);
  const newsFileInputRef = useRef(null);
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
  useEffect(() => () => {
    if (newsImagePreview.startsWith('blob:')) {
      URL.revokeObjectURL(newsImagePreview);
    }
  }, [newsImagePreview]);

  useEffect(() => {
    if (!lightboxImage) return undefined;
    const onKeyDown = (e) => {
      if (e.key === 'Escape') setLightboxImage(null);
    };
    window.addEventListener('keydown', onKeyDown);
    return () => window.removeEventListener('keydown', onKeyDown);
  }, [lightboxImage]);

  const clearNewsImage = () => {
    if (newsImagePreview.startsWith('blob:')) {
      URL.revokeObjectURL(newsImagePreview);
    }
    setNewsImagePreview('');
    setNewArticle((prev) => ({ ...prev, image_url: '' }));
    if (newsFileInputRef.current) {
      newsFileInputRef.current.value = '';
    }
  };

  const handleNewsImageSelect = async (file) => {
    if (!file) return;
    const localUrl = URL.createObjectURL(file);
    setNewsImagePreview((prev) => {
      if (prev.startsWith('blob:')) URL.revokeObjectURL(prev);
      return localUrl;
    });
    setNewArticle((prev) => ({ ...prev, image_url: '' }));
    setNewsImageUploading(true);
    try {
      const res = await uploadFileToBucket('news-media', file, 'media');
      const finalUrl = res.previewUrl || res.path;
      setNewArticle((prev) => ({ ...prev, image_url: finalUrl }));
      toast.success('News image loaded and ready.');
    } catch (err) {
      URL.revokeObjectURL(localUrl);
      setNewsImagePreview('');
      if (newsFileInputRef.current) {
        newsFileInputRef.current.value = '';
      }
      toast.error(err.message || 'Could not upload news image.');
    } finally {
      setNewsImageUploading(false);
    }
  };

  const activeNewsPreviewSrc = newArticle.image_url || newsImagePreview;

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

  const committeeList = Array.isArray(aboutForm?.committee) ? aboutForm.committee : [];

  const saveCommittee = async (nextCommittee, successMsg = 'Organisers updated.') => {
    try {
      const nextAbout = { ...(aboutForm || {}), committee: nextCommittee };
      const updated = await updateTournamentSettings({ about_content: nextAbout });
      setAboutForm(nextAbout);
      onSettingsUpdated?.(updated);
      toast.success(successMsg);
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
        <button type="button" className={`tab-btn ${tab === 'organisers' ? 'active' : ''}`} onClick={() => setTab('organisers')}>Organisers ({committeeList.length})</button>
        <button type="button" className={`tab-btn ${tab === 'about' ? 'active' : ''}`} onClick={() => setTab('about')}>About TPL</button>
      </div>

      {tab === 'news' && (
        <div style={{ display: 'flex', flexDirection: 'column', gap: '1.5rem' }}>
          <form
            className="tpl-card"
            onSubmit={async (e) => {
              e.preventDefault();
              if (newsImageUploading) {
                toast.error('Please wait for the image upload to finish.');
                return;
              }
              try {
                await saveNews(newArticle);
                toast.success('News article published.');
                setNewArticle({ title: '', category: 'Tournament', excerpt: '', content: '', author_name: 'TPL Media Desk', image_url: '', is_published: true });
                clearNewsImage();
                loadAll();
              } catch (err) {
                toast.error(err.message || 'Could not publish news article.');
              }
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
                <input
                  ref={newsFileInputRef}
                  type="file"
                  accept="image/jpeg,image/png,image/webp"
                  className="form-control"
                  disabled={newsImageUploading}
                  onChange={(e) => handleNewsImageSelect(e.target.files?.[0])}
                />
              </div>
              {activeNewsPreviewSrc && (
                <div className="form-group full">
                  <div
                    style={{
                      border: '1px solid var(--border-subtle)',
                      borderRadius: 'var(--radius-md)',
                      padding: '0.75rem',
                      background: '#f8fbff',
                      display: 'flex',
                      flexDirection: 'column',
                      gap: '0.65rem',
                    }}
                  >
                    <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', flexWrap: 'wrap', gap: '0.5rem' }}>
                      <div style={{ display: 'flex', alignItems: 'center', gap: '0.45rem', fontSize: '0.82rem', fontWeight: 700, color: '#0b2463' }}>
                        {newsImageUploading ? <Loader2 size={15} /> : <ImageIcon size={15} color="#2563eb" />}
                        <span>{newsImageUploading ? 'Uploading image...' : 'Image Preview (Loaded & Ready)'}</span>
                      </div>
                      <div style={{ display: 'flex', gap: '0.45rem' }}>
                        <button
                          type="button"
                          className="btn btn-outline btn-sm"
                          onClick={() => setLightboxImage({ url: activeNewsPreviewSrc, title: newArticle.title || 'News Article Image Preview' })}
                        >
                          <Eye size={14} /> View Full
                        </button>
                        <button
                          type="button"
                          className="btn btn-danger btn-sm"
                          disabled={newsImageUploading}
                          onClick={clearNewsImage}
                        >
                          <X size={14} /> Remove
                        </button>
                      </div>
                    </div>
                    <img
                      src={activeNewsPreviewSrc}
                      alt={newArticle.title || 'News article preview'}
                      onClick={() => setLightboxImage({ url: activeNewsPreviewSrc, title: newArticle.title || 'News Article Image Preview' })}
                      onError={() => {
                        if (newArticle.image_url && newsImagePreview && activeNewsPreviewSrc !== newsImagePreview) {
                          setNewArticle((prev) => ({ ...prev, image_url: '' }));
                          toast.error('Uploaded image URL could not be loaded. Showing local preview.');
                        }
                      }}
                      style={{
                        width: '100%',
                        maxHeight: 260,
                        objectFit: 'contain',
                        borderRadius: 'var(--radius-sm)',
                        background: '#ffffff',
                        border: '1px solid rgba(15, 23, 42, 0.08)',
                        cursor: 'zoom-in',
                      }}
                    />
                  </div>
                </div>
              )}
              <div className="form-group full">
                <label className="form-label">Short Excerpt</label>
                <input className="form-control" value={newArticle.excerpt} onChange={(e) => setNewArticle({ ...newArticle, excerpt: e.target.value })} />
              </div>
              <div className="form-group full">
                <label className="form-label">Article Content</label>
                <textarea required rows={4} className="form-control" value={newArticle.content} onChange={(e) => setNewArticle({ ...newArticle, content: e.target.value })} />
              </div>
            </div>
            <button type="submit" className="btn btn-gold btn-sm" disabled={newsImageUploading} style={{ marginTop: '0.85rem' }}>
              {newsImageUploading ? <Loader2 size={14} /> : <Plus size={14} />}
              {newsImageUploading ? ' Uploading Image...' : ' Publish Article'}
            </button>
          </form>

          <div className="grid grid-2">
            {news.map((n) => {
              const safeNewsImg = sanitizeMediaUrl(n.image_url);
              return (
              <div key={n.id} className="tpl-card" style={{ display: 'flex', flexDirection: 'column', gap: '0.75rem' }}>
                {safeNewsImg && (
                  <div style={{ position: 'relative' }}>
                    <img
                      src={safeNewsImg}
                      alt={n.title}
                      onClick={() => setLightboxImage({ url: safeNewsImg, title: n.title })}
                      style={{
                        width: '100%',
                        height: 170,
                        objectFit: 'cover',
                        borderRadius: 'var(--radius-sm)',
                        border: '1px solid var(--border-subtle)',
                        cursor: 'zoom-in',
                        display: 'block',
                      }}
                      loading="lazy"
                    />
                    <button
                      type="button"
                      className="btn btn-outline btn-sm"
                      onClick={() => setLightboxImage({ url: safeNewsImg, title: n.title })}
                      style={{
                        position: 'absolute',
                        right: '0.5rem',
                        bottom: '0.5rem',
                        background: 'rgba(11, 36, 99, 0.85)',
                        color: '#ffffff',
                        borderColor: 'rgba(255, 255, 255, 0.3)',
                      }}
                    >
                      <Eye size={13} /> View
                    </button>
                  </div>
                )}
                <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'flex-start', gap: '1rem' }}>
                  <div>
                    <span className="badge badge-blue">{n.category}</span>
                    <h4 style={{ margin: '0.3rem 0' }}>{n.title}</h4>
                    <div style={{ fontSize: '0.78rem', color: 'var(--slate-400)' }}>{formatDate(n.published_at)}</div>
                  </div>
                  <button
                    type="button"
                    className="btn btn-danger btn-sm"
                    onClick={async () => {
                      try {
                        await deleteNews(n.id);
                        toast.success('News article deleted.');
                        loadAll();
                      } catch (err) {
                        toast.error(err.message || 'Delete failed.');
                      }
                    }}
                  >
                    <Trash2 size={14} />
                  </button>
                </div>
              </div>
              );
            })}
          </div>
        </div>
      )}

      {tab === 'announcements' && (
        <div style={{ display: 'flex', flexDirection: 'column', gap: '1.5rem' }}>
          <form
            className="tpl-card"
            onSubmit={async (e) => {
              e.preventDefault();
              try {
                await saveAnnouncement(newAnn);
                toast.success('Announcement saved.');
                setNewAnn({ title: '', category: 'Tournament', body: '', is_pinned: false, is_published: true });
                loadAll();
              } catch (err) {
                toast.error(err.message || 'Could not save announcement.');
              }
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
                <button
                  type="button"
                  className="btn btn-danger btn-sm"
                  onClick={async () => {
                    try {
                      await deleteAnnouncement(a.id);
                      toast.success('Announcement deleted.');
                      loadAll();
                    } catch (err) {
                      toast.error(err.message || 'Delete failed.');
                    }
                  }}
                >
                  <Trash2 size={14} />
                </button>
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
              try {
                await saveGalleryItem(newGallery);
                toast.success('Gallery item added.');
                setNewGallery({ title: '', category: 'Tournament', media_type: 'image', media_url: '', caption: '', is_published: true });
                loadAll();
              } catch (err) {
                toast.error(err.message || 'Could not save gallery item.');
              }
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
                <button
                  type="button"
                  className="btn btn-danger btn-sm"
                  onClick={async () => {
                    try {
                      await deleteGalleryItem(g.id);
                      toast.success('Gallery item deleted.');
                      loadAll();
                    } catch (err) {
                      toast.error(err.message || 'Delete failed.');
                    }
                  }}
                >
                  <Trash2 size={14} />
                </button>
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
              try {
                await saveSponsor(newSponsor);
                toast.success('Sponsor saved.');
                setNewSponsor({ name: '', tier: 'associate', description: '', website_url: '', logo_url: '', is_active: true });
                loadAll();
              } catch (err) {
                toast.error(err.message || 'Could not save sponsor.');
              }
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
                <button
                  type="button"
                  className="btn btn-danger btn-sm"
                  onClick={async () => {
                    try {
                      await deleteSponsor(sp.id);
                      toast.success('Sponsor removed.');
                      loadAll();
                    } catch (err) {
                      toast.error(err.message || 'Delete failed.');
                    }
                  }}
                >
                  <Trash2 size={14} />
                </button>
              </div>
            ))}
          </div>
        </div>
      )}

      {tab === 'organisers' && (
        <div style={{ display: 'flex', flexDirection: 'column', gap: '1.5rem' }}>
          <form
            className="tpl-card tpl-card-gold"
            onSubmit={async (e) => {
              e.preventDefault();
              if (!newOrganiser.name.trim() || !newOrganiser.role.trim()) {
                toast.error('Please enter both name and role.');
                return;
              }
              const entry = {
                name: newOrganiser.name.trim(),
                role: newOrganiser.role.trim(),
                phone: newOrganiser.phone.trim(),
                email: newOrganiser.email.trim(),
                bio: newOrganiser.bio.trim(),
                photo_url: newOrganiser.photo_url.trim(),
              };
              const next =
                editingOrgIdx !== null
                  ? committeeList.map((item, idx) => (idx === editingOrgIdx ? entry : item))
                  : [...committeeList, entry];
              await saveCommittee(next, editingOrgIdx !== null ? 'Organiser updated.' : 'Organiser added.');
              setNewOrganiser({ name: '', role: 'Tournament Organiser & Coordinator', phone: '', email: '', bio: '', photo_url: '' });
              setEditingOrgIdx(null);
            }}
          >
            <h3>{editingOrgIdx !== null ? 'Edit Organiser' : 'Add Organiser / Committee Member'}</h3>
            <div className="form-grid">
              <div className="form-group">
                <label className="form-label">Full Name <span className="req">*</span></label>
                <input
                  required
                  className="form-control"
                  placeholder="e.g., Loknarayan Reddy"
                  value={newOrganiser.name}
                  onChange={(e) => setNewOrganiser({ ...newOrganiser, name: e.target.value })}
                />
              </div>
              <div className="form-group">
                <label className="form-label">Role / Designation <span className="req">*</span></label>
                <input
                  required
                  list="tpl-organiser-roles"
                  className="form-control"
                  placeholder="e.g., Chief Organiser"
                  value={newOrganiser.role}
                  onChange={(e) => setNewOrganiser({ ...newOrganiser, role: e.target.value })}
                />
                <datalist id="tpl-organiser-roles">
                  <option value="Founder & Chief Organiser" />
                  <option value="Tournament President" />
                  <option value="League Commissioner" />
                  <option value="Vice President" />
                  <option value="General Secretary" />
                  <option value="Treasurer" />
                  <option value="Technical & Match Director" />
                  <option value="Media & Auction Coordinator" />
                </datalist>
              </div>
              <div className="form-group">
                <label className="form-label">Phone Number (optional)</label>
                <input
                  type="tel"
                  className="form-control"
                  placeholder="+91 9XXXXXXXXX"
                  value={newOrganiser.phone}
                  onChange={(e) => setNewOrganiser({ ...newOrganiser, phone: e.target.value })}
                />
              </div>
              <div className="form-group">
                <label className="form-label">Email Address (optional)</label>
                <input
                  type="email"
                  className="form-control"
                  placeholder="coordinator@example.com"
                  value={newOrganiser.email}
                  onChange={(e) => setNewOrganiser({ ...newOrganiser, email: e.target.value })}
                />
              </div>
              <div className="form-group">
                <label className="form-label">Upload Photo (optional)</label>
                <input
                  type="file"
                  accept="image/*"
                  className="form-control"
                  onChange={(e) => uploadMedia('gallery-media', e.target.files?.[0], (url) => setNewOrganiser((p) => ({ ...p, photo_url: url })))}
                />
              </div>
              <div className="form-group full">
                <label className="form-label">Short Bio / Responsibility (optional)</label>
                <input
                  className="form-control"
                  placeholder="e.g., Leads league operations, ground coordination, and player registrations."
                  value={newOrganiser.bio}
                  onChange={(e) => setNewOrganiser({ ...newOrganiser, bio: e.target.value })}
                />
              </div>
            </div>
            <div style={{ display: 'flex', gap: '0.6rem', marginTop: '0.85rem', flexWrap: 'wrap' }}>
              <button type="submit" className="btn btn-gold btn-sm">
                <Plus size={14} /> {editingOrgIdx !== null ? 'Save Changes' : 'Add Organiser'}
              </button>
              {editingOrgIdx !== null && (
                <button
                  type="button"
                  className="btn btn-outline btn-sm"
                  onClick={() => {
                    setEditingOrgIdx(null);
                    setNewOrganiser({ name: '', role: 'Tournament Organiser & Coordinator', phone: '', email: '', bio: '', photo_url: '' });
                  }}
                >
                  Cancel Edit
                </button>
              )}
            </div>
          </form>

          {committeeList.length > 0 ? (
            <div className="grid grid-3">
              {committeeList.map((member, idx) => {
                const safeOrgPhoto = sanitizeMediaUrl(member.photo_url);
                return (
                <div key={`${member.name}-${idx}`} className="tpl-card" style={{ display: 'flex', flexDirection: 'column', gap: '0.6rem' }}>
                  <div style={{ display: 'flex', alignItems: 'center', gap: '0.75rem' }}>
                    {safeOrgPhoto && (
                      <img src={safeOrgPhoto} alt={member.name} style={{ width: 48, height: 48, borderRadius: '50%', objectFit: 'cover', border: '2px solid #93c5fd' }} />
                    )}
                    <div>
                      <span className="badge badge-gold">{member.role}</span>
                      <div style={{ fontWeight: 700, marginTop: '0.2rem' }}>{member.name}</div>
                      {member.phone && <div style={{ fontSize: '0.78rem', color: 'var(--slate-400)' }}>{member.phone}</div>}
                      {member.email && <div style={{ fontSize: '0.75rem', color: 'var(--slate-400)' }}>{member.email}</div>}
                    </div>
                  </div>
                  {member.bio && <p style={{ margin: 0, fontSize: '0.82rem', color: 'var(--slate-300)' }}>{member.bio}</p>}
                  <div style={{ display: 'flex', gap: '0.4rem', marginTop: 'auto', flexWrap: 'wrap' }}>
                    <button
                      type="button"
                      className="btn btn-outline btn-sm"
                      disabled={idx === 0}
                      onClick={() => {
                        const copy = [...committeeList];
                        [copy[idx - 1], copy[idx]] = [copy[idx], copy[idx - 1]];
                        saveCommittee(copy, 'Order updated.');
                      }}
                    >
                      <ArrowUp size={13} />
                    </button>
                    <button
                      type="button"
                      className="btn btn-outline btn-sm"
                      disabled={idx === committeeList.length - 1}
                      onClick={() => {
                        const copy = [...committeeList];
                        [copy[idx], copy[idx + 1]] = [copy[idx + 1], copy[idx]];
                        saveCommittee(copy, 'Order updated.');
                      }}
                    >
                      <ArrowDown size={13} />
                    </button>
                    <button
                      type="button"
                      className="btn btn-outline btn-sm"
                      onClick={() => {
                        setEditingOrgIdx(idx);
                        setNewOrganiser({
                          name: member.name || '',
                          role: member.role || 'Organiser',
                          phone: member.phone || '',
                          email: member.email || '',
                          bio: member.bio || '',
                          photo_url: member.photo_url || '',
                        });
                      }}
                    >
                      <Edit3 size={13} /> Edit
                    </button>
                    <button
                      type="button"
                      className="btn btn-danger btn-sm"
                      onClick={() => {
                        const next = committeeList.filter((_, i) => i !== idx);
                        saveCommittee(next, 'Organiser removed.');
                      }}
                    >
                      <Trash2 size={13} />
                    </button>
                  </div>
                </div>
                );
              })}
            </div>
          ) : (
            <div className="tpl-card" style={{ color: 'var(--slate-400)', textAlign: 'center' }}>
              No organisers added yet. Use the form above to add committee members.
            </div>
          )}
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

      {lightboxImage && (
        <div className="modal-backdrop" role="dialog" aria-modal="true" aria-label={lightboxImage.title} onClick={() => setLightboxImage(null)}>
          <div className="modal-panel" style={{ maxWidth: 820, width: '94vw' }} onClick={(e) => e.stopPropagation()}>
            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', gap: '0.75rem', marginBottom: '0.75rem' }}>
              <h3 style={{ margin: 0, fontSize: '1.05rem' }}>{lightboxImage.title}</h3>
              <button type="button" className="btn btn-outline btn-sm" onClick={() => setLightboxImage(null)}>
                <X size={15} /> Close
              </button>
            </div>
            <img
              src={lightboxImage.url}
              alt={lightboxImage.title}
              style={{
                width: '100%',
                maxHeight: '75vh',
                objectFit: 'contain',
                borderRadius: 'var(--radius-sm)',
                background: '#f8fbff',
              }}
            />
          </div>
        </div>
      )}
    </div>
  );
}
