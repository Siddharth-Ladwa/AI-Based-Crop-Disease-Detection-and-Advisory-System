import React from 'react';
import { Link } from 'react-router-dom';
import { useQuery } from '@tanstack/react-query';
import {
  Tractor,
  ScanLine,
  ShieldCheck,
  Bell,
  CloudSun,
  ArrowRight,
  CalendarDays,
  Sparkles,
} from 'lucide-react';
import {
  ResponsiveContainer,
  BarChart,
  Bar,
  XAxis,
  YAxis,
  Tooltip,
  PieChart,
  Pie,
  Cell,
  CartesianGrid,
} from 'recharts';
import { api } from '../services/api';
import { useAuth } from '../contexts/AuthContext';
import { useLang } from '../contexts/LanguageContext';
import { PageHeader, StatCard, StatusPill, EmptyState } from '../components/common/UI';
import { WeatherRisk } from '../types';

export const DashboardPage: React.FC = () => {
  const { user } = useAuth();
  const { lang, t } = useLang();

  const dashQuery = useQuery({
    queryKey: ['dashboard-analytics', user?.id],
    queryFn: async () => (await api.get('/api/analytics/dashboard')).data,
    enabled: Boolean(user),
  });

  const weatherQuery = useQuery<WeatherRisk>({
    queryKey: ['dashboard-weather', user?.district || 'bengaluru', lang],
    queryFn: async () =>
      (await api.get(`/weather-risk?district=${user?.district || 'bengaluru'}&lang=${lang}`)).data,
  });

  const m = dashQuery.data?.metrics || {
    total_farms: 0,
    total_plots: 0,
    total_scans: 0,
    healthy_scans: 0,
    diseased_scans: 0,
    healthy_percentage: 0,
    unread_notifications: 0,
  };

  const pieData = [
    { name: lang === 'kn' ? 'ಆರೋಗ್ಯಕರ' : 'Healthy', value: m.healthy_scans },
    { name: lang === 'kn' ? 'ರೋಗग्रस्त' : 'Diseased', value: m.diseased_scans },
  ].filter((d) => d.value > 0);

  const weather = weatherQuery.data;

  return (
    <div>
      <PageHeader
        title={`${t('welcome_back')}${user ? `, ${user.full_name.split(' ')[0]}` : ''}`}
        subtitle={t('tagline')}
        actions={
          <>
            <Link to="/farms" className="agro-btn-secondary text-sm">
              <Tractor className="w-4 h-4" />
              {t('nav_farms')}
            </Link>
            <Link to="/scanner" className="agro-btn-primary text-sm">
              <ScanLine className="w-4 h-4" />
              {t('start_scanning')}
            </Link>
          </>
        }
      />

      {!user && (
        <div className="agro-card p-4 mb-6 bg-forest-50 border-forest-100 flex flex-col sm:flex-row sm:items-center sm:justify-between gap-3">
          <div className="flex items-center gap-3">
            <Sparkles className="w-5 h-5 text-forest shrink-0" />
            <p className="text-sm text-forest">
              {lang === 'kn'
                ? 'ಜಮೀನುಗಳು, ಸ್ಕ್ಯಾನ್ ಇತಿಹಾಸ ಮತ್ತು ಚೇತರಿಕೆ ಟ್ರ್ಯಾಕರ್ ಅನ್ನು MySQL ನಲ್ಲಿ ಉಳಿಸಲು ಲಾಗ್ ಇನ್ ಮಾಡಿ.'
                : 'Sign in to persist your farms, plots, scan history, recovery timelines, and alerts in MySQL.'}
            </p>
          </div>
          <Link to="/login" className="agro-btn-primary py-2 text-xs shrink-0">{t('login')}</Link>
        </div>
      )}

      {/* KPI Row */}
      <div className="grid sm:grid-cols-2 xl:grid-cols-4 gap-4 mb-6">
        <StatCard label={t('total_farms')} value={m.total_farms} icon={Tractor} hint={`${m.total_plots} plots`} />
        <StatCard label={t('total_scans')} value={m.total_scans} icon={ScanLine} hint={`${m.diseased_scans} flagged`} accent="blue" />
        <StatCard label={t('healthy_rate')} value={`${m.healthy_percentage}%`} icon={ShieldCheck} hint="Calculated from real scans" accent="green" />
        <StatCard label={t('unread_alerts')} value={m.unread_notifications} icon={Bell} hint="Active notifications" accent={m.unread_notifications > 0 ? 'amber' : 'green'} />
      </div>

      {/* Charts + Weather Row */}
      <div className="grid lg:grid-cols-3 gap-6 mb-6">
        <div className="agro-card p-5 lg:col-span-2">
          <div className="flex items-center justify-between mb-4">
            <h2 className="font-bold text-ink">{lang === 'kn' ? 'ಬೆಳೆ ರೋಗ ಹಂಚಿಕೆ' : 'Disease Detection Distribution'}</h2>
            <Link to="/history" className="text-xs font-semibold text-forest hover:underline flex items-center gap-1">
              {t('nav_history')} <ArrowRight className="w-3.5 h-3.5" />
            </Link>
          </div>
          {dashQuery.data?.disease_distribution?.length ? (
            <div className="h-64">
              <ResponsiveContainer width="100%" height="100%">
                <BarChart data={dashQuery.data.disease_distribution}>
                  <CartesianGrid strokeDasharray="3 3" stroke="#EBF0EC" />
                  <XAxis dataKey="disease_name" tick={{ fontSize: 11 }} interval={0} angle={-18} textAnchor="end" height={58} />
                  <YAxis allowDecimals={false} tick={{ fontSize: 12 }} />
                  <Tooltip />
                  <Bar dataKey="count" fill="#287A4B" radius={[6, 6, 0, 0]} />
                </BarChart>
              </ResponsiveContainer>
            </div>
          ) : (
            <EmptyState
              icon={ScanLine}
              title={lang === 'kn' ? 'ಇನ್ನೂ ಸ್ಕ್ಯಾನ್ ಡೇಟಾ ಇಲ್ಲ' : 'No scan analytics yet'}
              subtitle={t('no_data')}
              action={<Link to="/scanner" className="agro-btn-primary text-xs">{t('start_scanning')}</Link>}
            />
          )}
        </div>

        <div className="flex flex-col gap-6">
          {/* Weather Card */}
          <div className="agro-card p-5">
            <div className="flex items-center justify-between mb-3">
              <h2 className="font-bold text-ink flex items-center gap-2">
                <CloudSun className="w-5 h-5 text-forest" />
                {t('nav_weather')}
              </h2>
              {weather && (
                <StatusPill tone={weather.risk_level === 'high' ? 'red' : weather.risk_level === 'moderate' ? 'amber' : 'green'}>
                  {weather.risk_level.toUpperCase()}
                </StatusPill>
              )}
            </div>
            {weather ? (
              <>
                <p className="text-sm font-semibold text-forest">{weather.district}</p>
                <div className="grid grid-cols-2 gap-2.5 my-3 text-sm">
                  <div className="bg-agrobg rounded-xl p-2.5"><span className="text-xs text-muted block">Temp</span><strong>{weather.temperature_c}°C</strong></div>
                  <div className="bg-agrobg rounded-xl p-2.5"><span className="text-xs text-muted block">Humidity</span><strong>{weather.humidity_pct}%</strong></div>
                  <div className="bg-agrobg rounded-xl p-2.5"><span className="text-xs text-muted block">Rain 24h</span><strong>{weather.rain_prob_24h}%</strong></div>
                  <div className="bg-agrobg rounded-xl p-2.5"><span className="text-xs text-muted block">Wind</span><strong>{weather.wind_kmh} km/h</strong></div>
                </div>
                <p className="text-xs text-muted leading-relaxed">{weather.spray_window_advice}</p>
              </>
            ) : (
              <p className="text-xs text-muted">{t('loading')}</p>
            )}
          </div>

          {/* Healthy vs Diseased Pie */}
          <div className="agro-card p-5 flex-1">
            <h2 className="font-bold text-ink mb-2">{lang === 'kn' ? 'ಆರೋಗ್ಯಕರ vs ರೋಗ' : 'Healthy vs Diseased'}</h2>
            {pieData.length > 0 ? (
              <div className="h-44">
                <ResponsiveContainer width="100%" height="100%">
                  <PieChart>
                    <Pie data={pieData} dataKey="value" nameKey="name" innerRadius={42} outerRadius={64} paddingAngle={4}>
                      <Cell fill="#287A4B" />
                      <Cell fill="#D9534F" />
                    </Pie>
                    <Tooltip />
                  </PieChart>
                </ResponsiveContainer>
              </div>
            ) : (
              <p className="text-xs text-muted py-6 text-center">{t('no_data')}</p>
            )}
          </div>
        </div>
      </div>

      {/* Recent Scans & Upcoming Tasks */}
      <div className="grid lg:grid-cols-2 gap-6">
        <div className="agro-card p-5">
          <div className="flex items-center justify-between mb-4">
            <h2 className="font-bold text-ink">{t('recent_scans')}</h2>
            <Link to="/history" className="text-xs font-semibold text-forest hover:underline">View all</Link>
          </div>
          {dashQuery.data?.recent_scans?.length ? (
            <div className="divide-y divide-[#EEF2EE]">
              {dashQuery.data.recent_scans.map((s: { id: number; crop_name: string; disease_name: string; is_healthy: number; confidence_percentage: number; infected_percentage?: number; created_at: string }) => (
                <div key={s.id} className="py-3 flex items-center justify-between gap-3">
                  <div>
                    <p className="text-sm font-semibold text-ink">{s.crop_name} — {s.disease_name}</p>
                    <p className="text-xs text-muted">{new Date(s.created_at).toLocaleString()} • Severity {s.infected_percentage ?? 0}%</p>
                  </div>
                  <StatusPill tone={s.is_healthy ? 'green' : 'amber'}>{s.confidence_percentage}%</StatusPill>
                </div>
              ))}
            </div>
          ) : (
            <p className="text-sm text-muted py-6 text-center">{t('no_data')}</p>
          )}
        </div>

        <div className="agro-card p-5">
          <div className="flex items-center justify-between mb-4">
            <h2 className="font-bold text-ink flex items-center gap-2"><CalendarDays className="w-4 h-4 text-forest" />{t('upcoming_tasks')}</h2>
            <Link to="/calendar" className="text-xs font-semibold text-forest hover:underline">Open calendar</Link>
          </div>
          {dashQuery.data?.upcoming_activities?.length ? (
            <div className="divide-y divide-[#EEF2EE]">
              {dashQuery.data.upcoming_activities.map((a: { id: number; title: string; activity_type: string; scheduled_date: string }) => (
                <div key={a.id} className="py-3 flex items-center justify-between gap-3">
                  <div>
                    <p className="text-sm font-semibold text-ink">{a.title}</p>
                    <p className="text-xs text-muted capitalize">{a.activity_type}</p>
                  </div>
                  <StatusPill tone="gray">{a.scheduled_date}</StatusPill>
                </div>
              ))}
            </div>
          ) : (
            <p className="text-sm text-muted py-6 text-center">No upcoming tasks scheduled.</p>
          )}
        </div>
      </div>
    </div>
  );
};
