import React, { useState } from 'react';
import { useQuery, useQueryClient } from '@tanstack/react-query';
import { Plus, Tractor, Trash2, Layers } from 'lucide-react';
import { Link } from 'react-router-dom';
import { api } from '../services/api';
import { useAuth } from '../contexts/AuthContext';
import { useLang } from '../contexts/LanguageContext';
import { PageHeader, EmptyState, StatusPill } from '../components/common/UI';
import { Farm } from '../types';

export const FarmsPage: React.FC = () => {
  const { user } = useAuth();
  const { t } = useLang();
  const qc = useQueryClient();

  const [name, setName] = useState('');
  const [district, setDistrict] = useState('bengaluru');
  const [area, setArea] = useState('2.0');
  const [soil, setSoil] = useState('Red Loam');
  const [irrigation, setIrrigation] = useState('Drip');

  const [plotFarmId, setPlotFarmId] = useState<number | null>(null);
  const [plotName, setPlotName] = useState('');
  const [plotCrop, setPlotCrop] = useState('Tomato');
  const [plotArea, setPlotArea] = useState('1.0');

  const farmsQuery = useQuery({
    queryKey: ['farms'],
    queryFn: async () => (await api.get('/api/farms')).data.farms as Farm[],
    enabled: Boolean(user),
  });

  const addFarm = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!name.trim()) return;
    await api.post('/api/farms', {
      name: name.trim(),
      district,
      area_value: Number(area) || 1,
      area_unit: 'acre',
      soil_type: soil,
      irrigation_type: irrigation,
    });
    setName('');
    qc.invalidateQueries({ queryKey: ['farms'] });
    qc.invalidateQueries({ queryKey: ['dashboard-analytics'] });
  };

  const deleteFarm = async (id: number) => {
    await api.delete(`/api/farms/${id}`);
    qc.invalidateQueries({ queryKey: ['farms'] });
  };

  const addPlot = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!plotFarmId || !plotName.trim()) return;
    await api.post(`/api/farms/${plotFarmId}/plots`, {
      name: plotName.trim(),
      crop_type: plotCrop,
      area_value: Number(plotArea) || 0.5,
      area_unit: 'acre',
      growth_stage: 'Vegetative',
    });
    setPlotName('');
    setPlotFarmId(null);
    qc.invalidateQueries({ queryKey: ['farms'] });
    qc.invalidateQueries({ queryKey: ['user-plots'] });
  };

  if (!user) {
    return (
      <div>
        <PageHeader title={t('nav_farms')} />
        <EmptyState
          icon={Tractor}
          title="Sign in to manage farms & plots"
          subtitle="Link scans directly to your farm plots and track crop health across seasons."
          action={<Link to="/login" className="agro-btn-primary text-sm">{t('login')}</Link>}
        />
      </div>
    );
  }

  return (
    <div className="space-y-6">
      <PageHeader title={t('nav_farms')} subtitle="User → Farms → Plots → Crop Cycles → Disease Scans" />

      <form onSubmit={addFarm} className="agro-card p-5 grid sm:grid-cols-2 lg:grid-cols-6 gap-3 items-end">
        <div className="lg:col-span-2">
          <label className="block text-xs font-semibold text-muted mb-1">Farm Name</label>
          <input className="agro-input text-sm" value={name} onChange={(e) => setName(e.target.value)} placeholder="e.g., Green Valley Estate" required />
        </div>
        <div>
          <label className="block text-xs font-semibold text-muted mb-1">District</label>
          <select className="agro-input text-sm" value={district} onChange={(e) => setDistrict(e.target.value)}>
            <option value="bengaluru">Bengaluru</option>
            <option value="mysuru">Mysuru</option>
            <option value="mandya">Mandya</option>
            <option value="hassan">Hassan</option>
            <option value="shivamogga">Shivamogga</option>
            <option value="hubballi">Hubballi</option>
            <option value="belagavi">Belagavi</option>
          </select>
        </div>
        <div>
          <label className="block text-xs font-semibold text-muted mb-1">Area (Acres)</label>
          <input className="agro-input text-sm" type="number" step="0.1" value={area} onChange={(e) => setArea(e.target.value)} />
        </div>
        <div>
          <label className="block text-xs font-semibold text-muted mb-1">Soil / Irrigation</label>
          <input className="agro-input text-sm" value={soil} onChange={(e) => { setSoil(e.target.value); setIrrigation('Drip'); }} placeholder="Red Loam" />
        </div>
        <button type="submit" className="agro-btn-primary text-sm"><Plus className="w-4 h-4" /> Add Farm</button>
      </form>

      {farmsQuery.data && farmsQuery.data.length > 0 ? (
        <div className="grid md:grid-cols-2 gap-5">
          {farmsQuery.data.map((f) => (
            <div key={f.id} className="agro-card p-5 space-y-3">
              <div className="flex items-start justify-between gap-2">
                <div>
                  <h3 className="text-lg font-bold text-forest">{f.name}</h3>
                  <p className="text-xs text-muted capitalize">{f.district}, {f.state} • {f.area_value} {f.area_unit}</p>
                </div>
                <button onClick={() => deleteFarm(f.id)} className="text-red-600 hover:bg-red-50 p-1.5 rounded-lg"><Trash2 className="w-4 h-4" /></button>
              </div>
              <div className="flex flex-wrap gap-2">
                <StatusPill tone="green">{f.plots_count ?? 0} Plots</StatusPill>
                <StatusPill tone="gray">{f.scans_count ?? 0} Scans</StatusPill>
                {f.soil_type && <StatusPill tone="amber">{f.soil_type}</StatusPill>}
              </div>
              <button onClick={() => setPlotFarmId(plotFarmId === f.id ? null : f.id)} className="agro-btn-secondary py-1.5 px-3 text-xs">
                <Layers className="w-3.5 h-3.5" /> Add Plot to Farm
              </button>
              {plotFarmId === f.id && (
                <form onSubmit={addPlot} className="pt-3 border-t grid grid-cols-3 gap-2">
                  <input className="agro-input text-xs" value={plotName} onChange={(e) => setPlotName(e.target.value)} placeholder="Plot Name" required />
                  <input className="agro-input text-xs" value={plotCrop} onChange={(e) => setPlotCrop(e.target.value)} placeholder="Crop" required />
                  <div className="flex gap-1.5">
                    <input className="agro-input text-xs" type="number" step="0.1" value={plotArea} onChange={(e) => setPlotArea(e.target.value)} />
                    <button type="submit" className="agro-btn-primary py-1.5 px-3 text-xs">Save</button>
                  </div>
                </form>
              )}
            </div>
          ))}
        </div>
      ) : (
        <EmptyState icon={Tractor} title="No farms added yet" subtitle="Register your first farm above to organize plots and crop cycles." />
      )}
    </div>
  );
};
