import React from 'react';
import { useQuery, useQueryClient } from '@tanstack/react-query';
import { ShieldCheck, Stethoscope, Users, Activity, CheckCircle2 } from 'lucide-react';
import { api } from '../services/api';
import { useAuth } from '../contexts/AuthContext';
import { PageHeader, StatCard, StatusPill, EmptyState } from '../components/common/UI';

export const ExpertDashboardPage: React.FC = () => {
  const { hasRole } = useAuth();
  const qc = useQueryClient();

  const reviewsQuery = useQuery({
    queryKey: ['expert-reviews'],
    queryFn: async () => (await api.get('/api/expert/reviews')).data.reviews,
    enabled: hasRole('expert', 'admin'),
  });

  if (!hasRole('expert', 'admin')) {
    return <EmptyState icon={Stethoscope} title="Expert access required" subtitle="Only authorized agricultural experts or administrators may access this queue." />;
  }

  return (
    <div className="space-y-6">
      <PageHeader title="Expert Review Queue" subtitle="Verify farmer-flagged scans and confirm diagnoses." />
      {reviewsQuery.data?.length ? (
        <div className="space-y-3">
          {reviewsQuery.data.map((r: { id: number; crop_name: string; disease_name: string; farmer_name: string; comment?: string; review_status: string; confidence_percentage: number }) => (
            <div key={r.id} className="agro-card p-5 flex flex-col sm:flex-row sm:items-center justify-between gap-4">
              <div>
                <h3 className="font-bold text-ink">{r.crop_name} — {r.disease_name} ({r.confidence_percentage}%)</h3>
                <p className="text-xs text-muted">Submitted by {r.farmer_name || 'Farmer'} {r.comment ? `• "${r.comment}"` : ''}</p>
              </div>
              <div className="flex items-center gap-2">
                <StatusPill tone={r.review_status === 'pending' ? 'amber' : 'green'}>{r.review_status}</StatusPill>
                {r.review_status === 'pending' && (
                  <button
                    onClick={async () => {
                      await api.post(`/api/expert/reviews/${r.id}`, { review_status: 'verified', expert_notes: 'Reviewed via Expert Dashboard' });
                      qc.invalidateQueries({ queryKey: ['expert-reviews'] });
                    }}
                    className="agro-btn-primary py-1.5 px-3 text-xs"
                  >
                    <CheckCircle2 className="w-3.5 h-3.5" /> Mark Verified
                  </button>
                )}
              </div>
            </div>
          ))}
        </div>
      ) : (
        <EmptyState icon={Stethoscope} title="No pending expert reviews" subtitle="Farmer feedback on AI predictions will appear here." />
      )}
    </div>
  );
};

export const AdminDashboardPage: React.FC = () => {
  const { hasRole } = useAuth();

  const overviewQuery = useQuery({
    queryKey: ['admin-overview'],
    queryFn: async () => (await api.get('/api/admin/overview')).data,
    enabled: hasRole('admin'),
  });

  const modelQuery = useQuery({
    queryKey: ['model-performance'],
    queryFn: async () => (await api.get('/api/admin/model-performance')).data,
  });

  const logsQuery = useQuery({
    queryKey: ['admin-audit-logs'],
    queryFn: async () => (await api.get('/api/admin/audit-logs')).data.logs,
    enabled: hasRole('admin'),
  });

  if (!hasRole('admin')) {
    return <EmptyState icon={ShieldCheck} title="Administrator access required" subtitle="This dashboard is restricted to system administrators." />;
  }

  const totals = overviewQuery.data?.totals || { users: 0, farms: 0, scans: 0, community_posts: 0, open_reports: 0 };
  const ev = modelQuery.data?.evaluation || {};

  return (
    <div className="space-y-6">
      <PageHeader title="Admin & Model Performance" subtitle="System health, transparent MobileNetV2 metrics, and audit logs." />

      <div className="grid sm:grid-cols-2 lg:grid-cols-4 gap-4">
        <StatCard label="Users" value={totals.users} icon={Users} />
        <StatCard label="Farms" value={totals.farms} icon={Activity} />
        <StatCard label="Scans" value={totals.scans} icon={ShieldCheck} />
        <StatCard label="Open Reports" value={totals.open_reports} icon={Activity} accent={totals.open_reports > 0 ? 'amber' : 'green'} />
      </div>

      <div className="agro-card p-6">
        <h3 className="font-bold text-ink mb-2">Active Model Evaluation (`{modelQuery.data?.model_version}`)</h3>
        <p className="text-xs text-muted mb-4">{modelQuery.data?.discrepancy_note}</p>
        <div className="grid sm:grid-cols-4 gap-3 text-sm">
          <div className="bg-agrobg rounded-xl p-3"><span className="text-xs text-muted block">Test Accuracy</span><strong>{ev.testing_accuracy ? `${(ev.testing_accuracy * 100).toFixed(2)}%` : '—'}</strong></div>
          <div className="bg-agrobg rounded-xl p-3"><span className="text-xs text-muted block">Macro Precision</span><strong>{ev.precision_macro ?? '—'}</strong></div>
          <div className="bg-agrobg rounded-xl p-3"><span className="text-xs text-muted block">Macro Recall</span><strong>{ev.recall_macro ?? '—'}</strong></div>
          <div className="bg-agrobg rounded-xl p-3"><span className="text-xs text-muted block">Macro F1</span><strong>{ev.f1_score_macro ?? '—'}</strong></div>
        </div>
      </div>

      <div className="agro-card p-5 overflow-x-auto">
        <h3 className="font-bold text-ink mb-3">Recent Audit Logs</h3>
        <table className="w-full text-xs text-left">
          <thead className="uppercase text-muted border-b"><tr><th className="py-2 pr-3">Action</th><th className="py-2 pr-3">User</th><th className="py-2 pr-3">Details</th><th className="py-2">Time</th></tr></thead>
          <tbody className="divide-y divide-[#EEF2EE]">
            {logsQuery.data?.slice(0, 20).map((l: { id: number; action: string; user_email?: string; details?: string; created_at: string }) => (
              <tr key={l.id}>
                <td className="py-2 pr-3 font-semibold text-forest">{l.action}</td>
                <td className="py-2 pr-3">{l.user_email || '—'}</td>
                <td className="py-2 pr-3 text-muted">{l.details || '—'}</td>
                <td className="py-2 text-muted">{new Date(l.created_at).toLocaleString()}</td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </div>
  );
};
