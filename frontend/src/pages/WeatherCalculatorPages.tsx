import React, { useState } from 'react';
import { useQuery, useQueryClient } from '@tanstack/react-query';
import { CloudSun, Calculator, Trash2, Wind, Droplets, Umbrella, Thermometer } from 'lucide-react';
import { api } from '../services/api';
import { useAuth } from '../contexts/AuthContext';
import { useLang } from '../contexts/LanguageContext';
import { PageHeader, StatusPill } from '../components/common/UI';
import { WeatherRisk } from '../types';

export const WeatherPage: React.FC = () => {
  const { lang, t } = useLang();
  const [district, setDistrict] = useState('bengaluru');

  const weatherQuery = useQuery<WeatherRisk>({
    queryKey: ['weather-page', district, lang],
    queryFn: async () => (await api.get(`/weather-risk?district=${district}&lang=${lang}`)).data,
  });

  const histQuery = useQuery({
    queryKey: ['weather-history', district],
    queryFn: async () => (await api.get(`/api/weather/history?district=${district}`)).data.records,
  });

  const w = weatherQuery.data;

  return (
    <div className="space-y-6">
      <PageHeader
        title={t('nav_weather')}
        subtitle="Open-Meteo live forecast • Disease outbreak risk score • Best rain-free spray window"
        actions={
          <select className="agro-input w-52 text-sm" value={district} onChange={(e) => setDistrict(e.target.value)}>
            {(w?.available_districts || [{ key: 'bengaluru', name: 'Bengaluru' }]).map((d) => (
              <option key={d.key} value={d.key}>{d.name}</option>
            ))}
          </select>
        }
      />

      {w && (
        <div className="agro-card p-6 space-y-5">
          <div className="flex flex-wrap items-center justify-between gap-3">
            <div>
              <h2 className="text-2xl font-bold text-forest flex items-center gap-2">
                <CloudSun className="w-6 h-6" /> {w.district}
              </h2>
              <p className="text-xs text-muted mt-0.5">Source: {w.source} • Weather risk is preventive guidance, not a confirmed diagnosis.</p>
            </div>
            <StatusPill tone={w.risk_level === 'high' ? 'red' : w.risk_level === 'moderate' ? 'amber' : 'green'}>
              {w.risk_label} ({w.risk_score}/100)
            </StatusPill>
          </div>

          <div className="grid sm:grid-cols-2 lg:grid-cols-4 gap-4">
            <div className="bg-agrobg rounded-xl p-4"><Thermometer className="w-4 h-4 text-forest mb-1" /><p className="text-xs text-muted">Temperature</p><p className="text-2xl font-bold">{w.temperature_c}°C</p></div>
            <div className="bg-agrobg rounded-xl p-4"><Droplets className="w-4 h-4 text-forest mb-1" /><p className="text-xs text-muted">Humidity</p><p className="text-2xl font-bold">{w.humidity_pct}%</p></div>
            <div className="bg-agrobg rounded-xl p-4"><Umbrella className="w-4 h-4 text-forest mb-1" /><p className="text-xs text-muted">Rain Prob (24h)</p><p className="text-2xl font-bold">{w.rain_prob_24h}%</p></div>
            <div className="bg-agrobg rounded-xl p-4"><Wind className="w-4 h-4 text-forest mb-1" /><p className="text-xs text-muted">Wind Speed</p><p className="text-2xl font-bold">{w.wind_kmh} km/h</p></div>
          </div>

          <div className="p-4 rounded-xl bg-leaf-light border border-[#C6E2B3] text-sm text-forest font-medium">
            {w.spray_window_advice}
          </div>
        </div>
      )}

      {histQuery.data?.length > 0 && (
        <div className="agro-card p-5 overflow-x-auto">
          <h3 className="font-bold text-ink mb-3">Recent Weather Log</h3>
          <table className="w-full text-sm text-left">
            <thead className="text-xs text-muted uppercase border-b">
              <tr><th className="py-2 pr-4">Time</th><th className="py-2 pr-4">Temp</th><th className="py-2 pr-4">Humidity</th><th className="py-2 pr-4">Risk</th><th className="py-2">Source</th></tr>
            </thead>
            <tbody className="divide-y divide-[#EEF2EE]">
              {histQuery.data.slice(0, 8).map((r: { id: number; recorded_at: string; temperature_c: number; humidity_pct: number; risk_score: number; risk_level: string; source: string }) => (
                <tr key={r.id}>
                  <td className="py-2 pr-4 text-xs text-muted">{new Date(r.recorded_at).toLocaleString()}</td>
                  <td className="py-2 pr-4">{r.temperature_c}°C</td>
                  <td className="py-2 pr-4">{r.humidity_pct}%</td>
                  <td className="py-2 pr-4 uppercase text-xs font-semibold">{r.risk_level} ({r.risk_score})</td>
                  <td className="py-2 text-xs text-muted">{r.source}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      )}
    </div>
  );
};

export const CalculatorPage: React.FC = () => {
  const { user } = useAuth();
  const { lang, t } = useLang();
  const qc = useQueryClient();

  const [areaValue, setAreaValue] = useState('1.0');
  const [areaUnit, setAreaUnit] = useState('acre');
  const [tankLiters, setTankLiters] = useState('15');
  const [stage, setStage] = useState('moderate');
  const [result, setResult] = useState<Record<string, string | number> | null>(null);

  const histQuery = useQuery({
    queryKey: ['saved-calculations'],
    queryFn: async () => (await api.get('/api/calculations')).data.calculations,
    enabled: Boolean(user),
  });

  const runCalc = async (e: React.FormEvent) => {
    e.preventDefault();
    const payload = {
      is_healthy: stage === 'healthy',
      severity_level: stage === 'healthy' ? 'healthy' : stage,
      area_value: Number(areaValue) || 1,
      area_unit: areaUnit,
      tank_liters: Number(tankLiters) || 15,
      language: lang,
    };
    const res = user
      ? await api.post('/api/calculations', payload)
      : await api.post('/dosage-calculate', payload);
    setResult(res.data);
    if (user) qc.invalidateQueries({ queryKey: ['saved-calculations'] });
  };

  return (
    <div className="space-y-6">
      <PageHeader title={t('nav_calculator')} subtitle="Water volume, sprayer tank count, formulation estimate & ₹ cost planner." />

      <div className="grid lg:grid-cols-2 gap-6">
        <form onSubmit={runCalc} className="agro-card p-6 space-y-4">
          <div className="grid grid-cols-2 gap-3">
            <div>
              <label className="block text-xs font-semibold text-muted mb-1">Farm Area</label>
              <input className="agro-input" type="number" step="0.1" value={areaValue} onChange={(e) => setAreaValue(e.target.value)} required />
            </div>
            <div>
              <label className="block text-xs font-semibold text-muted mb-1">Unit</label>
              <select className="agro-input" value={areaUnit} onChange={(e) => setAreaUnit(e.target.value)}>
                <option value="acre">Acre</option>
                <option value="gunta">Gunta (1/40 Acre)</option>
                <option value="hectare">Hectare</option>
              </select>
            </div>
          </div>
          <div className="grid grid-cols-2 gap-3">
            <div>
              <label className="block text-xs font-semibold text-muted mb-1">Tank Size (Liters)</label>
              <input className="agro-input" type="number" value={tankLiters} onChange={(e) => setTankLiters(e.target.value)} required />
            </div>
            <div>
              <label className="block text-xs font-semibold text-muted mb-1">Disease Stage</label>
              <select className="agro-input" value={stage} onChange={(e) => setStage(e.target.value)}>
                <option value="healthy">Healthy (Preventive)</option>
                <option value="mild">Mild (&lt;10%)</option>
                <option value="moderate">Moderate (10–30%)</option>
                <option value="severe">Severe (&gt;30%)</option>
              </select>
            </div>
          </div>
          <button type="submit" className="agro-btn-primary w-full py-3"><Calculator className="w-4 h-4" /> Calculate {user ? '& Save' : 'Plan'}</button>
        </form>

        <div className="agro-card p-6">
          <h3 className="font-bold text-ink mb-4">Spray Plan Result</h3>
          {result ? (
            <div className="space-y-4">
              <p className="font-semibold text-forest">{String(result.product_guidance)}</p>
              <div className="grid grid-cols-2 gap-3 text-sm">
                <div className="bg-agrobg p-3 rounded-xl"><span className="text-xs text-muted block">Total Water</span><strong>{result.total_water_liters} L</strong></div>
                <div className="bg-agrobg p-3 rounded-xl"><span className="text-xs text-muted block">Tanks Needed</span><strong>{result.tanks_needed}</strong></div>
                <div className="bg-agrobg p-3 rounded-xl"><span className="text-xs text-muted block">Per Tank Dose*</span><strong>{result.per_tank_dose_ml} ml</strong></div>
                <div className="bg-agrobg p-3 rounded-xl"><span className="text-xs text-muted block">Est. Cost</span><strong>{result.estimated_cost_inr}</strong></div>
              </div>
              <p className="text-xs text-muted">{String(result.safety_note || '')} *Always follow official product label instructions and local agricultural regulations.</p>
            </div>
          ) : (
            <p className="text-sm text-muted py-8 text-center">Enter area & tank size to compute your spray plan.</p>
          )}
        </div>
      </div>

      {user && histQuery.data?.length > 0 && (
        <div className="agro-card p-5">
          <h3 className="font-bold text-ink mb-3">Saved Calculations</h3>
          <div className="divide-y divide-[#EEF2EE]">
            {histQuery.data.map((c: { id: number; area_value: number; area_unit: string; total_water_liters: number; tanks_needed: number; estimated_cost_inr: string; created_at: string }) => (
              <div key={c.id} className="py-2.5 flex items-center justify-between text-sm">
                <span>{c.area_value} {c.area_unit} • {c.total_water_liters} L ({c.tanks_needed} tanks) • <strong>{c.estimated_cost_inr}</strong></span>
                <button
                  onClick={async () => {
                    await api.delete(`/api/calculations/${c.id}`);
                    qc.invalidateQueries({ queryKey: ['saved-calculations'] });
                  }}
                  className="text-red-600 p-1 hover:bg-red-50 rounded"
                >
                  <Trash2 className="w-4 h-4" />
                </button>
              </div>
            ))}
          </div>
        </div>
      )}
    </div>
  );
};
