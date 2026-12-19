import React from 'react';
import { useQuery } from '@tanstack/react-query';
import { Activity } from 'lucide-react';
import { ResponsiveContainer, LineChart, Line, XAxis, YAxis, Tooltip, CartesianGrid } from 'recharts';
import { Link } from 'react-router-dom';
import { api } from '../services/api';
import { useAuth } from '../contexts/AuthContext';
import { useLang } from '../contexts/LanguageContext';
import { PageHeader, EmptyState, StatusPill } from '../components/common/UI';

export const HealthRecoveryPage: React.FC = () => {
  const { user } = useAuth();
  const { t } = useLang();

  const recQuery = useQuery({
    queryKey: ['recovery-timelines'],
    queryFn: async () => (await api.get('/api/recovery')).data,
    enabled: Boolean(user),
  });

  if (!user) {
    return (
      <div>
        <PageHeader title={t('nav_health')} />
        <EmptyState
          icon={Activity}
          title="Sign in to track crop recovery"
          subtitle="Compatible scans grouped by plot and crop reveal severity progression over time."
          action={<Link to="/login" className="agro-btn-primary text-sm">{t('login')}</Link>}
        />
      </div>
    );
  }

  const timelines = recQuery.data?.timelines || [];

  return (
    <div className="space-y-6">
      <PageHeader title={t('nav_health')} subtitle="Plot-wise severity progression comparing compatible scans over time." />

      {timelines.length === 0 ? (
        <EmptyState icon={Activity} title="No recovery timelines yet" subtitle="Scan the same plot/crop multiple times to monitor recovery trends." />
      ) : (
        <div className="grid lg:grid-cols-2 gap-6">
          {timelines.map((tl: { plot_name: string; crop_name: string; scans_count: number; baseline_severity: number; latest_severity: number; severity_delta: number; trend: string; points: { created_at: string; severity_pct: number }[] }) => (
            <div key={`${tl.plot_name}-${tl.crop_name}`} className="agro-card p-5">
              <div className="flex items-start justify-between gap-2 mb-4">
                <div>
                  <h3 className="font-bold text-ink">{tl.crop_name}</h3>
                  <p className="text-xs text-muted">{tl.plot_name} • {tl.scans_count} scan(s)</p>
                </div>
                <StatusPill tone={tl.trend === 'improving' ? 'green' : tl.trend === 'worsening' ? 'red' : 'amber'}>
                  {tl.trend.toUpperCase()} ({tl.severity_delta > 0 ? '+' : ''}{tl.severity_delta}%)
                </StatusPill>
              </div>
              <div className="h-52">
                <ResponsiveContainer width="100%" height="100%">
                  <LineChart data={tl.points.map((p) => ({ date: new Date(p.created_at).toLocaleDateString(), severity: p.severity_pct }))}>
                    <CartesianGrid strokeDasharray="3 3" stroke="#EBF0EC" />
                    <XAxis dataKey="date" tick={{ fontSize: 11 }} />
                    <YAxis domain={[0, 100]} tick={{ fontSize: 11 }} />
                    <Tooltip />
                    <Line type="monotone" dataKey="severity" stroke="#287A4B" strokeWidth={2.5} dot={{ r: 4 }} />
                  </LineChart>
                </ResponsiveContainer>
              </div>
            </div>
          ))}
        </div>
      )}
    </div>
  );
};
