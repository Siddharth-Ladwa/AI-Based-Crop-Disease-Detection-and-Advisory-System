import React, { useState } from 'react';
import { Link, useParams, useSearchParams } from 'react-router-dom';
import { useQuery } from '@tanstack/react-query';
import { Search, ArrowLeft, BookOpen } from 'lucide-react';
import { api } from '../services/api';
import { useLang } from '../contexts/LanguageContext';
import { PageHeader, StatusPill, VoiceButton } from '../components/common/UI';
import { Advisory } from '../types';

export const DiseaseLibraryPage: React.FC = () => {
  const { lang, t } = useLang();
  const [params] = useSearchParams();
  const [q, setQ] = useState(params.get('q') || '');
  const [status, setStatus] = useState('');

  const advQuery = useQuery({
    queryKey: ['advisories', lang, q, status],
    queryFn: async () =>
      (await api.get(`/api/advisories?lang=${lang}&q=${encodeURIComponent(q)}&status=${status}`)).data.advisories as Advisory[],
  });

  return (
    <div>
      <PageHeader title={t('nav_library')} subtitle="Searchable bilingual encyclopedia covering all 38 PlantVillage crop & disease classes." />

      <div className="agro-card p-4 mb-6 flex flex-col sm:flex-row gap-3">
        <div className="relative flex-1">
          <Search className="w-4 h-4 text-muted absolute left-3.5 top-3" />
          <input
            className="agro-input pl-10 text-sm"
            value={q}
            onChange={(e) => setQ(e.target.value)}
            placeholder="Search crop or disease (e.g., Tomato, Blight, Apple)..."
          />
        </div>
        <select className="agro-input sm:w-48 text-sm" value={status} onChange={(e) => setStatus(e.target.value)}>
          <option value="">All Classes (38)</option>
          <option value="diseased">Diseased Only</option>
          <option value="healthy">Healthy Only</option>
        </select>
      </div>

      <div className="grid sm:grid-cols-2 lg:grid-cols-3 gap-4">
        {advQuery.data?.map((item) => (
          <Link
            key={item.raw_class}
            to={`/library/${encodeURIComponent(item.raw_class || '')}`}
            className="agro-card p-5 hover:shadow-soft hover:border-forest-100 transition flex flex-col"
          >
            <div className="flex items-center justify-between gap-2 mb-3">
              <StatusPill tone={item.is_healthy ? 'green' : 'amber'}>
                {item.is_healthy ? 'Healthy' : 'Disease'}
              </StatusPill>
              <span className="text-[11px] text-muted">{item.species}</span>
            </div>
            <h3 className="font-bold text-ink">{item.crop}</h3>
            <p className="text-sm font-medium text-forest mt-0.5">{item.disease}</p>
            <p className="text-xs text-muted mt-2 line-clamp-2 leading-relaxed">{item.overview}</p>
          </Link>
        ))}
      </div>
    </div>
  );
};

export const DiseaseDetailPage: React.FC = () => {
  const { rawClass } = useParams();
  const { lang } = useLang();

  const detailQuery = useQuery({
    queryKey: ['advisory-detail', rawClass, lang],
    queryFn: async () => (await api.get(`/api/advisories/${encodeURIComponent(rawClass || '')}?lang=${lang}`)).data,
    enabled: Boolean(rawClass),
  });

  const adv: Advisory | undefined = detailQuery.data?.advisory;
  const related = (detailQuery.data?.related || []) as { raw_class: string; disease: string; is_healthy: boolean }[];

  if (!adv) {
    return <div className="agro-card p-10 text-center text-muted">Loading disease guide...</div>;
  }

  return (
    <div className="space-y-5">
      <Link to="/library" className="inline-flex items-center gap-1.5 text-sm font-semibold text-forest hover:underline">
        <ArrowLeft className="w-4 h-4" /> Back to Disease Library
      </Link>

      <div className="agro-card p-6 sm:p-8">
        <div className="flex flex-wrap items-start justify-between gap-4">
          <div>
            <StatusPill tone={adv.is_healthy ? 'green' : 'amber'}>{adv.is_healthy ? 'Healthy' : 'Disease'}</StatusPill>
            <h1 className="text-2xl sm:text-3xl font-extrabold text-forest mt-2">{adv.crop} — {adv.disease}</h1>
          </div>
          <VoiceButton text={`${adv.crop} ${adv.disease}. ${adv.overview} ${adv.treatment}`} lang={lang} />
        </div>
        <div className="grid md:grid-cols-2 gap-5 mt-6 text-sm leading-relaxed">
          <div className="bg-agrobg rounded-2xl p-4"><h3 className="font-bold text-ink mb-2">Overview</h3><p className="whitespace-pre-line">{adv.overview}</p></div>
          <div className="bg-agrobg rounded-2xl p-4"><h3 className="font-bold text-ink mb-2">Symptoms</h3><p className="whitespace-pre-line">{adv.symptoms}</p></div>
          <div className="bg-agrobg rounded-2xl p-4"><h3 className="font-bold text-ink mb-2">Causes & Spread</h3><p className="whitespace-pre-line">{adv.causes}\n\n{adv.spread}</p></div>
          <div className="bg-agrobg rounded-2xl p-4"><h3 className="font-bold text-ink mb-2">Prevention</h3><p className="whitespace-pre-line">{adv.prevention}</p></div>
          <div className="bg-agrobg rounded-2xl p-4"><h3 className="font-bold text-ink mb-2">Treatment</h3><p className="whitespace-pre-line">{adv.treatment}</p></div>
          <div className="bg-agrobg rounded-2xl p-4"><h3 className="font-bold text-ink mb-2">Precautions</h3><p className="whitespace-pre-line">{adv.precautions}</p></div>
        </div>
      </div>

      {related.length > 0 && (
        <div className="agro-card p-5">
          <h3 className="font-bold text-ink mb-3 flex items-center gap-2"><BookOpen className="w-4 h-4 text-forest" /> Related Conditions</h3>
          <div className="flex flex-wrap gap-2">
            {related.map((r) => (
              <Link
                key={r.raw_class}
                to={`/library/${encodeURIComponent(r.raw_class)}`}
                className="px-3.5 py-1.5 rounded-full bg-forest-50 text-forest text-xs font-semibold hover:bg-forest-100"
              >
                {r.disease}
              </Link>
            ))}
          </div>
        </div>
      )}
    </div>
  );
};
