import React, { useState } from 'react';
import { useQuery, useQueryClient } from '@tanstack/react-query';
import { Trash2, History as HistoryIcon } from 'lucide-react';
import { api, storageAssetUrl } from '../services/api';
import { useAuth } from '../contexts/AuthContext';
import { useLang } from '../contexts/LanguageContext';
import { PageHeader, StatusPill, EmptyState } from '../components/common/UI';
import { ScanRecord } from '../types';
import { Link } from 'react-router-dom';

export const HistoryPage: React.FC = () => {
  const { user } = useAuth();
  const { t } = useLang();
  const qc = useQueryClient();
  const [filter, setFilter] = useState('');

  const scansQuery = useQuery({
    queryKey: ['scans-history', filter],
    queryFn: async () => (await api.get(`/api/scans?status=${filter}`)).data.scans as ScanRecord[],
    enabled: Boolean(user),
  });

  const handleDelete = async (id: number) => {
    await api.delete(`/api/scans/${id}`);
    qc.invalidateQueries({ queryKey: ['scans-history'] });
    qc.invalidateQueries({ queryKey: ['dashboard-analytics'] });
  };

  if (!user) {
    return (
      <div>
        <PageHeader title={t('nav_history')} />
        <EmptyState
          icon={HistoryIcon}
          title="Sign in to view your scan history"
          subtitle="All scans are stored permanently in MySQL under your account."
          action={<Link to="/login" className="agro-btn-primary text-sm">{t('login')}</Link>}
        />
      </div>
    );
  }

  return (
    <div>
      <PageHeader
        title={t('nav_history')}
        subtitle="Permanent MySQL scan records with severity, confidence, and Grad-CAM links."
        actions={
          <select className="agro-input w-40 text-sm" value={filter} onChange={(e) => setFilter(e.target.value)}>
            <option value="">All Scans</option>
            <option value="healthy">Healthy</option>
            <option value="diseased">Diseased</option>
          </select>
        }
      />

      {scansQuery.data && scansQuery.data.length > 0 ? (
        <div className="grid sm:grid-cols-2 lg:grid-cols-3 gap-4">
          {scansQuery.data.map((s) => (
            <div key={s.id} className="agro-card overflow-hidden flex flex-col">
              {s.image_path && (
                <img src={storageAssetUrl(s.image_path)} alt={s.disease_name} className="h-44 w-full object-cover bg-agrobg" />
              )}
              <div className="p-4 flex-1 flex flex-col">
                <div className="flex items-center justify-between gap-2 mb-2">
                  <StatusPill tone={s.is_healthy ? 'green' : 'amber'}>{s.confidence_percentage}%</StatusPill>
                  <button onClick={() => handleDelete(s.id)} className="text-red-600 hover:bg-red-50 p-1.5 rounded-lg" title="Delete">
                    <Trash2 className="w-4 h-4" />
                  </button>
                </div>
                <h3 className="font-bold text-ink">{s.crop_name}</h3>
                <p className="text-sm text-forest">{s.disease_name}</p>
                <p className="text-xs text-muted mt-1">
                  Severity: {s.infected_percentage ?? 0}% {s.plot_name ? `• ${s.plot_name}` : ''}
                </p>
                <p className="text-[11px] text-muted mt-auto pt-3">{new Date(s.created_at).toLocaleString()}</p>
              </div>
            </div>
          ))}
        </div>
      ) : (
        <EmptyState
          icon={HistoryIcon}
          title="No scans recorded yet"
          subtitle={t('no_data')}
          action={<Link to="/scanner" className="agro-btn-primary text-sm">{t('start_scanning')}</Link>}
        />
      )}
    </div>
  );
};
