import React, { useState } from 'react';
import { useQuery, useQueryClient } from '@tanstack/react-query';
import { CalendarDays, Send, Mic, CheckCircle2, Trash2, ThumbsUp, Bell, TrendingUp, Users } from 'lucide-react';
import { Link } from 'react-router-dom';
import { api } from '../services/api';
import { useAuth } from '../contexts/AuthContext';
import { useLang } from '../contexts/LanguageContext';
import { PageHeader, EmptyState, StatusPill, VoiceButton } from '../components/common/UI';
import { startVoiceInput } from '../utils/speech';

export const CalendarPage: React.FC = () => {
  const { user } = useAuth();
  const { t } = useLang();
  const qc = useQueryClient();
  const [title, setTitle] = useState('');
  const [date, setDate] = useState('');
  const [type, setType] = useState('inspection');

  const actQuery = useQuery({
    queryKey: ['activities'],
    queryFn: async () => (await api.get('/api/activities')).data.activities,
    enabled: Boolean(user),
  });

  if (!user) {
    return (
      <div>
        <PageHeader title={t('nav_calendar')} />
        <EmptyState icon={CalendarDays} title="Sign in to plan farm activities" action={<Link to="/login" className="agro-btn-primary text-sm">{t('login')}</Link>} />
      </div>
    );
  }

  const addActivity = async (e: React.FormEvent) => {
    e.preventDefault();
    await api.post('/api/activities', { title, scheduled_date: date, activity_type: type });
    setTitle('');
    qc.invalidateQueries({ queryKey: ['activities'] });
    qc.invalidateQueries({ queryKey: ['dashboard-analytics'] });
  };

  return (
    <div className="space-y-6">
      <PageHeader title={t('nav_calendar')} subtitle="Schedule sowing, irrigation, scouting, and follow-up scan reminders." />
      <form onSubmit={addActivity} className="agro-card p-5 grid sm:grid-cols-4 gap-3">
        <input className="agro-input text-sm sm:col-span-2" value={title} onChange={(e) => setTitle(e.target.value)} placeholder="Activity title (e.g., Check Tomato leaves)" required />
        <input className="agro-input text-sm" type="date" value={date} onChange={(e) => setDate(e.target.value)} required />
        <div className="flex gap-2">
          <select className="agro-input text-sm" value={type} onChange={(e) => setType(e.target.value)}>
            <option value="inspection">Inspection</option>
            <option value="irrigation">Irrigation</option>
            <option value="sowing">Sowing</option>
            <option value="harvest">Harvest</option>
            <option value="followup">Follow-up Scan</option>
          </select>
          <button type="submit" className="agro-btn-primary text-sm shrink-0">Add</button>
        </div>
      </form>
      <div className="agro-card divide-y divide-[#EEF2EE]">
        {actQuery.data?.length ? actQuery.data.map((a: { id: number; title: string; activity_type: string; scheduled_date: string; status: string }) => (
          <div key={a.id} className="p-4 flex items-center justify-between gap-3">
            <div>
              <p className={`font-semibold text-sm ${a.status === 'completed' ? 'line-through text-muted' : 'text-ink'}`}>{a.title}</p>
              <p className="text-xs text-muted capitalize">{a.activity_type} • {a.scheduled_date}</p>
            </div>
            <div className="flex items-center gap-2">
              <button
                onClick={async () => {
                  await api.put(`/api/activities/${a.id}`, { status: a.status === 'completed' ? 'pending' : 'completed' });
                  qc.invalidateQueries({ queryKey: ['activities'] });
                }}
                className="agro-btn-secondary py-1 px-2.5 text-xs"
              >
                <CheckCircle2 className="w-3.5 h-3.5" /> {a.status === 'completed' ? 'Done' : 'Complete'}
              </button>
              <button
                onClick={async () => {
                  await api.delete(`/api/activities/${a.id}`);
                  qc.invalidateQueries({ queryKey: ['activities'] });
                }}
                className="text-red-600 p-1.5 hover:bg-red-50 rounded-lg"
              >
                <Trash2 className="w-4 h-4" />
              </button>
            </div>
          </div>
        )) : <p className="p-8 text-center text-sm text-muted">No activities scheduled yet.</p>}
      </div>
    </div>
  );
};

export const AssistantPage: React.FC = () => {
  const { lang, t } = useLang();
  const [input, setInput] = useState('');
  const [messages, setMessages] = useState<{ sender: 'user' | 'assistant'; text: string; provider?: string }[]>([]);
  const [loading, setLoading] = useState(false);

  const statusQuery = useQuery({
    queryKey: ['assistant-status'],
    queryFn: async () => (await api.get('/api/assistant/status')).data,
  });

  const sendMsg = async (textToSend?: string) => {
    const q = (textToSend ?? input).trim();
    if (!q) return;
    setMessages((m) => [...m, { sender: 'user', text: q }]);
    setInput('');
    setLoading(true);
    try {
      const res = await api.post('/api/assistant/chat', { message: q, language: lang });
      setMessages((m) => [...m, { sender: 'assistant', text: res.data.reply, provider: res.data.provider }]);
    } finally {
      setLoading(false);
    }
  };

  return (
    <div className="space-y-4">
      <PageHeader
        title={t('nav_assistant')}
        subtitle="Role-aware bilingual Q&A backed by Gemini Free Tier + verified 38-class advisory DB fallback."
        actions={
          <StatusPill tone={statusQuery.data?.gemini_configured ? 'green' : 'gray'}>
            {statusQuery.data?.gemini_configured ? 'Gemini AI Active' : 'Verified KB Mode'}
          </StatusPill>
        }
      />
      <div className="agro-card p-5 min-h-[380px] flex flex-col">
        <div className="flex-1 space-y-3 overflow-y-auto mb-4">
          {messages.length === 0 && (
            <div className="flex flex-wrap gap-2 py-8 justify-center">
              {(lang === 'kn'
                ? ['ಟೊಮ್ಯಾಟೊ ಎಲೆ ಚುಕ್ಕೆ ತಡೆಗಟ್ಟುವುದು ಹೇಗೆ?', 'ಆಲೂಗಡ್ಡೆ ಬ್ಲೈಟ್ ಲಕ್ಷಣಗಳು ಯಾವುವು?']
                : ['How to prevent Tomato Early Blight?', 'Symptoms of Potato Late Blight?', 'Grape Black Rot treatment']
              ).map((s) => (
                <button key={s} onClick={() => sendMsg(s)} className="agro-btn-secondary text-xs">{s}</button>
              ))}
            </div>
          )}
          {messages.map((m, idx) => (
            <div key={idx} className={`flex ${m.sender === 'user' ? 'justify-end' : 'justify-start'}`}>
              <div className={`max-w-xl rounded-2xl px-4 py-3 text-sm whitespace-pre-line ${m.sender === 'user' ? 'bg-forest text-white' : 'bg-agrobg text-ink border border-[#DCE5DD]'}`}>
                {m.text}
                {m.sender === 'assistant' && (
                  <div className="mt-2 flex items-center gap-2">
                    <VoiceButton text={m.text} lang={lang} />
                    <span className="text-[10px] text-muted uppercase">{m.provider}</span>
                  </div>
                )}
              </div>
            </div>
          ))}
        </div>
        <div className="flex gap-2">
          <button
            type="button"
            onClick={() => startVoiceInput(lang, (tr) => setInput(tr))}
            className="agro-btn-secondary px-3"
            title="Voice Input"
          >
            <Mic className="w-4 h-4" />
          </button>
          <input
            className="agro-input text-sm"
            value={input}
            onChange={(e) => setInput(e.target.value)}
            onKeyDown={(e) => e.key === 'Enter' && sendMsg()}
            placeholder={lang === 'kn' ? 'ನಿಮ್ಮ ಬೆಳೆ ಪ್ರಶ್ನೆ ಕೇಳಿ...' : 'Ask about crop symptoms, prevention, or care...'}
          />
          <button onClick={() => sendMsg()} disabled={loading} className="agro-btn-primary px-4">
            <Send className="w-4 h-4" />
          </button>
        </div>
      </div>
    </div>
  );
};

export const MarketPage: React.FC = () => {
  const { t } = useLang();
  const q = useQuery({
    queryKey: ['market-prices'],
    queryFn: async () => (await api.get('/api/market/prices')).data,
  });

  return (
    <div className="space-y-6">
      <PageHeader title={t('nav_market')} subtitle="Honest agricultural market price reporting — zero fabricated live data." />
      <div className="agro-card p-5 bg-amber-50/70 border-amber-200 text-sm text-amber-900">
        {q.data?.data_notice || 'Checking market data feed...'}
      </div>
      {q.data?.prices?.length ? (
        <div className="agro-card p-5 overflow-x-auto">
          <table className="w-full text-sm">
            <thead><tr className="text-left text-xs uppercase text-muted border-b"><th>Crop</th><th>Market</th><th>Min</th><th>Modal</th><th>Max</th></tr></thead>
            <tbody>{q.data.prices.map((p: { id: number; crop_name: string; market_name: string; min_price_inr: number; modal_price_inr: number; max_price_inr: number }) => (
              <tr key={p.id}><td className="py-2">{p.crop_name}</td><td>{p.market_name}</td><td>₹{p.min_price_inr}</td><td>₹{p.modal_price_inr}</td><td>₹{p.max_price_inr}</td></tr>
            ))}</tbody>
          </table>
        </div>
      ) : (
        <EmptyState icon={TrendingUp} title="No live mandi prices loaded" subtitle="Add AGMARKNET_API_KEY in .env to connect a verified live government market feed." />
      )}
    </div>
  );
};

export const CommunityPage: React.FC = () => {
  const { user } = useAuth();
  const { t } = useLang();
  const qc = useQueryClient();
  const [title, setTitle] = useState('');
  const [body, setBody] = useState('');
  const [cropTag, setCropTag] = useState('Tomato');
  const [aiHints, setAiHints] = useState<Record<number, { text: string; provider: string }>>({});
  const { lang } = useLang();

  const postsQuery = useQuery({
    queryKey: ['community-posts'],
    queryFn: async () => (await api.get('/api/community/posts')).data.posts,
  });

  const submitPost = async (e: React.FormEvent) => {
    e.preventDefault();
    await api.post('/api/community/posts', { title, body, crop_tag: cropTag });
    setTitle('');
    setBody('');
    qc.invalidateQueries({ queryKey: ['community-posts'] });
  };

  return (
    <div className="space-y-6">
      <PageHeader title={t('nav_community')} subtitle="Ask fellow farmers and clearly labeled verified agricultural experts." />
      {user && (
        <form onSubmit={submitPost} className="agro-card p-5 space-y-3">
          <div className="grid sm:grid-cols-3 gap-3">
            <input className="agro-input text-sm sm:col-span-2" value={title} onChange={(e) => setTitle(e.target.value)} placeholder="Question title" required />
            <input className="agro-input text-sm" value={cropTag} onChange={(e) => setCropTag(e.target.value)} placeholder="Crop tag" />
          </div>
          <textarea className="agro-input text-sm" rows={2} value={body} onChange={(e) => setBody(e.target.value)} placeholder="Describe symptoms, weather, or question..." required />
          <button type="submit" className="agro-btn-primary text-sm">Post Question</button>
        </form>
      )}
      {postsQuery.data?.length ? (
        <div className="space-y-4">
          {postsQuery.data.map((p: { id: number; title: string; body: string; author_name: string; crop_tag?: string; upvotes: number; is_expert_verified: number }) => (
            <div key={p.id} className="agro-card p-5">
              <div className="flex items-start justify-between gap-2">
                <div>
                  <h3 className="font-bold text-ink">{p.title}</h3>
                  <p className="text-xs text-muted">{p.author_name} {p.crop_tag ? `• ${p.crop_tag}` : ''}</p>
                </div>
                {p.is_expert_verified ? <StatusPill tone="green">Expert Replied</StatusPill> : <StatusPill tone="gray">Community</StatusPill>}
              </div>
              <p className="text-sm text-[#324339] mt-2">{p.body}</p>
              <div className="flex flex-wrap gap-2 mt-3">
                {user && (
                  <button
                    onClick={async () => {
                      await api.post(`/api/community/posts/${p.id}/vote`);
                      qc.invalidateQueries({ queryKey: ['community-posts'] });
                    }}
                    className="agro-btn-secondary py-1 px-2.5 text-xs"
                  >
                    <ThumbsUp className="w-3.5 h-3.5" /> Helpful ({p.upvotes})
                  </button>
                )}
                <button
                  onClick={async () => {
                    const r = await api.post(`/api/community/posts/${p.id}/ai-hint`, { language: lang });
                    setAiHints((prev) => ({ ...prev, [p.id]: { text: r.data.hint, provider: r.data.provider } }));
                  }}
                  className="agro-btn-secondary py-1 px-2.5 text-xs"
                >
                  AI Hint (Not Expert)
                </button>
              </div>
              {aiHints[p.id] && (
                <div className="mt-3 p-3 rounded-xl bg-agrobg border border-[#DCE5DD] text-xs whitespace-pre-line">
                  <div className="font-bold text-forest mb-1">AI Preliminary Suggestion (Not a verified human expert) • {aiHints[p.id].provider}</div>
                  {aiHints[p.id].text}
                </div>
              )}
            </div>
          ))}
        </div>
      ) : (
        <EmptyState icon={Users} title="No community posts yet" subtitle="Be the first to share a crop question or farming tip." />
      )}
    </div>
  );
};

export const NotificationsPage: React.FC = () => {
  const { user } = useAuth();
  const { t } = useLang();
  const qc = useQueryClient();
  const q = useQuery({
    queryKey: ['notifications'],
    queryFn: async () => (await api.get('/api/notifications')).data,
    enabled: Boolean(user),
  });
  if (!user) return <EmptyState icon={Bell} title="Sign in to view notifications" action={<Link to="/login" className="agro-btn-primary text-sm">{t('login')}</Link>} />;

  return (
    <div className="space-y-4">
      <PageHeader
        title={t('nav_notifications')}
        actions={
          <button
            onClick={async () => {
              await api.put('/api/notifications/read-all');
              qc.invalidateQueries({ queryKey: ['notifications'] });
              qc.invalidateQueries({ queryKey: ['dashboard-analytics'] });
            }}
            className="agro-btn-secondary text-xs"
          >
            Mark all read
          </button>
        }
      />
      <div className="agro-card divide-y divide-[#EEF2EE]">
        {q.data?.notifications?.length ? q.data.notifications.map((n: { id: number; title: string; message: string; is_read: number; created_at: string }) => (
          <div key={n.id} className={`p-4 ${n.is_read ? 'opacity-70' : 'bg-forest-50/40'}`}>
            <p className="font-semibold text-sm text-ink">{n.title}</p>
            <p className="text-xs text-muted mt-0.5">{n.message}</p>
          </div>
        )) : <p className="p-8 text-center text-sm text-muted">You are all caught up.</p>}
      </div>
    </div>
  );
};

export const SettingsPage: React.FC = () => {
  const { user, refreshUser } = useAuth();
  const { lang, setLang, t } = useLang();
  const [fullName, setFullName] = useState(user?.full_name || '');
  const [district, setDistrict] = useState(user?.district || 'bengaluru');
  const [savedMsg, setSavedMsg] = useState<string | null>(null);

  const saveProfile = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!user) return;
    await api.put('/api/auth/profile', { full_name: fullName, district });
    await api.put('/api/auth/preferences', { language: lang, default_district: district, tts_rate: 1.0 });
    await refreshUser();
    setSavedMsg('Profile & preferences saved.');
  };

  return (
    <div className="space-y-6 max-w-2xl">
      <PageHeader title={t('nav_settings')} subtitle="Manage language, district defaults, and profile settings." />
      <div className="agro-card p-6 space-y-4">
        <div className="flex items-center justify-between">
          <span className="text-sm font-semibold text-ink">Preferred Language</span>
          <div className="flex gap-2">
            <button onClick={() => setLang('en')} className={lang === 'en' ? 'agro-btn-primary py-1.5 text-xs' : 'agro-btn-secondary py-1.5 text-xs'}>English</button>
            <button onClick={() => setLang('kn')} className={lang === 'kn' ? 'agro-btn-primary py-1.5 text-xs' : 'agro-btn-secondary py-1.5 text-xs'}>ಕನ್ನಡ</button>
          </div>
        </div>
        {user ? (
          <form onSubmit={saveProfile} className="space-y-3 border-t pt-4">
            {savedMsg && <p className="text-xs text-emerald-700 font-semibold">{savedMsg}</p>}
            <div>
              <label className="block text-xs font-semibold text-muted mb-1">Full Name</label>
              <input className="agro-input text-sm" value={fullName} onChange={(e) => setFullName(e.target.value)} />
            </div>
            <div>
              <label className="block text-xs font-semibold text-muted mb-1">Default District</label>
              <input className="agro-input text-sm" value={district} onChange={(e) => setDistrict(e.target.value)} />
            </div>
            <button type="submit" className="agro-btn-primary text-sm">{t('save')}</button>
          </form>
        ) : (
          <p className="text-xs text-muted border-t pt-4">Sign in to edit profile settings. <Link to="/login" className="text-forest font-semibold underline">{t('login')}</Link></p>
        )}
      </div>
    </div>
  );
};
