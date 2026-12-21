import React, { useRef, useState } from 'react';
import { useQuery, useQueryClient } from '@tanstack/react-query';
import {
  UploadCloud,
  Camera,
  CheckCircle2,
  XCircle,
  AlertTriangle,
  Loader2,
  Flame,
  Image as ImageIcon,
  FileDown,
  Calculator,
  CloudSun,
  MessageSquarePlus,
} from 'lucide-react';
import { Link } from 'react-router-dom';
import { api, API_BASE_URL } from '../services/api';
import { useAuth } from '../contexts/AuthContext';
import { useLang } from '../contexts/LanguageContext';
import { PageHeader, StatusPill, VoiceButton } from '../components/common/UI';
import { FarmPlot, PredictionResponse, QualityReport } from '../types';

export const ScannerPage: React.FC = () => {
  const { user } = useAuth();
  const { lang, t } = useLang();
  const qc = useQueryClient();
  const fileRef = useRef<HTMLInputElement>(null);
  const camRef = useRef<HTMLInputElement>(null);

  const [file, setFile] = useState<File | null>(null);
  const [preview, setPreview] = useState<string | null>(null);
  const [plotId, setPlotId] = useState<string>('');
  const [quality, setQuality] = useState<QualityReport | null>(null);
  const [validating, setValidating] = useState(false);
  const [diagnosing, setDiagnosing] = useState(false);
  const [errorMsg, setErrorMsg] = useState<string | null>(null);
  const [result, setResult] = useState<PredictionResponse | null>(null);
  const [showGradCam, setShowGradCam] = useState(false);
  const [advTab, setAdvTab] = useState<'overview' | 'symptoms' | 'causes' | 'treatment'>('overview');
  const [fbText, setFbText] = useState('');
  const [fbDone, setFbDone] = useState<string | null>(null);
  const [actionPlan, setActionPlan] = useState<{ text: string; provider: string } | null>(null);
  const [loadingPlan, setLoadingPlan] = useState(false);

  const samplesQuery = useQuery({
    queryKey: ['sample-leaves'],
    queryFn: async () => (await api.get('/samples')).data.samples as { filename: string; label: string; url: string }[],
  });

  const plotsQuery = useQuery({
    queryKey: ['user-plots', user?.id],
    queryFn: async () => (await api.get('/api/plots')).data.plots as FarmPlot[],
    enabled: Boolean(user),
  });

  const handleSelectedFile = async (selected: File) => {
    setFile(selected);
    setResult(null);
    setShowGradCam(false);
    setErrorMsg(null);
    setQuality(null);
    setFbDone(null);
    setActionPlan(null);

    const reader = new FileReader();
    reader.onload = () => setPreview(reader.result as string);
    reader.readAsDataURL(selected);

    setValidating(true);
    try {
      const fd = new FormData();
      fd.append('image', selected);
      fd.append('language', lang);
      const res = await api.post('/validate-image', fd);
      setQuality(res.data);
    } catch (e: unknown) {
      const data = (e as { response?: { data?: QualityReport } })?.response?.data;
      if (data) {
        setQuality(data);
        setErrorMsg(data.error || 'Image failed quality checks.');
      } else {
        setErrorMsg('Could not reach backend validation API.');
      }
    } finally {
      setValidating(false);
    }
  };

  const useSample = async (sample: { filename: string; url: string }) => {
    const resp = await fetch(`${API_BASE_URL}${sample.url}`);
    const blob = await resp.blob();
    const f = new File([blob], sample.filename, { type: blob.type || 'image/jpeg' });
    handleSelectedFile(f);
  };

  const runDiagnosis = async () => {
    if (!file) return;
    setDiagnosing(true);
    setErrorMsg(null);
    try {
      const fd = new FormData();
      fd.append('image', file);
      fd.append('language', lang);
      if (plotId) fd.append('plot_id', plotId);
      const res = await api.post('/predict', fd);
      setResult(res.data);
      setShowGradCam(false);
      if (user) qc.invalidateQueries({ queryKey: ['dashboard-analytics'] });
    } catch (e: unknown) {
      const msg =
        (e as { response?: { data?: { message?: string; error?: string } } })?.response?.data?.message ||
        (e as { response?: { data?: { error?: string } } })?.response?.data?.error ||
        'Prediction failed.';
      setErrorMsg(msg);
    } finally {
      setDiagnosing(false);
    }
  };

  const openReport = async () => {
    if (!result) return;
    const res = await api.post(
      '/api/reports/generate',
      {
        language: lang,
        crop: result.crop,
        disease: result.disease,
        confidence_percentage: result.confidence_percentage,
        severity_percentage: result.severity?.infected_percentage ?? 0,
        severity_label: result.severity?.severity_label ?? '',
        advisory: result.advisory,
        original_image: preview,
        gradcam_image: result.gradcam_image,
      },
      { responseType: 'text' }
    );
    const w = window.open('', '_blank');
    if (w) {
      w.document.write(res.data);
      w.document.close();
    }
  };

  const submitFeedback = async () => {
    if (!result?.scan_id || !fbText.trim()) return;
    await api.post(`/api/scans/${result.scan_id}/feedback`, { comment: fbText.trim() });
    setFbDone('Feedback sent to expert review queue.');
    setFbText('');
  };

  const advText = result
    ? `${result.crop} ${result.disease}. ${result.advisory.overview} ${result.advisory.treatment}`
    : '';

  return (
    <div>
      <PageHeader
        title={t('nav_scanner')}
        subtitle="Multi-gate blur, exposure, non-leaf & OOD protection • 3-view TTA • Severity (%) • Grad-CAM"
      />

      <div className="grid xl:grid-cols-12 gap-6">
        {/* Upload & Quality Panel */}
        <div className="xl:col-span-5 space-y-5">
          <div className="agro-card p-5">
            <div
              onDragOver={(e) => e.preventDefault()}
              onDrop={(e) => {
                e.preventDefault();
                const dropped = e.dataTransfer.files?.[0];
                if (dropped) handleSelectedFile(dropped);
              }}
              className={`border-2 border-dashed rounded-2xl p-5 text-center transition ${
                errorMsg ? 'border-red-300 bg-red-50/40' : preview ? 'border-forest-600 bg-forest-50/30' : 'border-[#CBD8CE] bg-agrobg'
              }`}
            >
              {preview ? (
                <img
                  src={result && showGradCam && result.gradcam_image ? result.gradcam_image : preview}
                  alt="Leaf preview"
                  className="max-h-72 mx-auto rounded-xl object-contain"
                />
              ) : (
                <div className="py-10">
                  <UploadCloud className="w-10 h-10 text-forest mx-auto mb-3" />
                  <p className="font-semibold text-ink">Drag & drop a leaf photo here</p>
                  <p className="text-xs text-muted mt-1">JPG, PNG, or WEBP • min 128×128 px</p>
                </div>
              )}

              {result?.gradcam_image && (
                <div className="mt-3 flex justify-center">
                  <button
                    onClick={() => setShowGradCam((v) => !v)}
                    className="agro-btn-secondary py-1.5 px-3 text-xs"
                  >
                    {showGradCam ? <ImageIcon className="w-3.5 h-3.5" /> : <Flame className="w-3.5 h-3.5" />}
                    {showGradCam ? 'Show Original Photo' : 'Show Grad-CAM Heatmap'}
                  </button>
                </div>
              )}
            </div>

            <input ref={fileRef} type="file" accept="image/*" hidden onChange={(e) => e.target.files?.[0] && handleSelectedFile(e.target.files[0])} />
            <input ref={camRef} type="file" accept="image/*" capture="environment" hidden onChange={(e) => e.target.files?.[0] && handleSelectedFile(e.target.files[0])} />

            <div className="grid grid-cols-2 gap-3 mt-4">
              <button type="button" onClick={() => camRef.current?.click()} className="agro-btn-secondary text-sm">
                <Camera className="w-4 h-4" /> Camera
              </button>
              <button type="button" onClick={() => fileRef.current?.click()} className="agro-btn-secondary text-sm">
                <UploadCloud className="w-4 h-4" /> Upload File
              </button>
            </div>

            {user && plotsQuery.data && plotsQuery.data.length > 0 && (
              <div className="mt-4">
                <label className="block text-xs font-semibold text-muted mb-1">Link Scan to Plot (Optional)</label>
                <select className="agro-input text-sm" value={plotId} onChange={(e) => setPlotId(e.target.value)}>
                  <option value="">— Unassigned —</option>
                  {plotsQuery.data.map((p) => (
                    <option key={p.id} value={p.id}>{p.farm_name} / {p.name} ({p.crop_type})</option>
                  ))}
                </select>
              </div>
            )}

            {/* Quick Demo Samples */}
            {samplesQuery.data && samplesQuery.data.length > 0 && (
              <div className="mt-4">
                <p className="text-xs font-semibold text-muted mb-2">Sample Leaf Library:</p>
                <div className="flex flex-wrap gap-2">
                  {samplesQuery.data.map((s) => (
                    <button
                      key={s.filename}
                      onClick={() => useSample(s)}
                      className="px-3 py-1.5 rounded-full text-xs font-medium bg-leaf-light text-forest border border-[#C6E2B3] hover:bg-[#ddf0d0] transition"
                    >
                      {s.label}
                    </button>
                  ))}
                </div>
              </div>
            )}

            {errorMsg && (
              <div className="mt-4 p-3 rounded-xl bg-red-50 border border-red-200 flex gap-2 text-xs text-red-800">
                <XCircle className="w-4 h-4 shrink-0 mt-0.5" />
                <span>{errorMsg}</span>
              </div>
            )}

            {validating && (
              <div className="mt-4 flex items-center gap-2 text-xs text-forest">
                <Loader2 className="w-4 h-4 animate-spin" /> Running pre-flight image quality checks...
              </div>
            )}

            {quality?.checks && (
              <div className="mt-4 p-4 rounded-xl bg-agrobg border border-[#DCE5DD]">
                <div className="flex items-center justify-between mb-2">
                  <span className="text-xs font-bold text-ink">Image Quality Score</span>
                  <StatusPill tone={quality.quality_score >= 60 ? 'green' : 'amber'}>{quality.quality_score}/100</StatusPill>
                </div>
                <div className="grid grid-cols-2 gap-2 text-xs">
                  {Object.entries(quality.checks).map(([k, ok]) => (
                    <div key={k} className={`flex items-center gap-1.5 font-medium ${ok ? 'text-emerald-700' : 'text-red-700'}`}>
                      {ok ? <CheckCircle2 className="w-3.5 h-3.5" /> : <XCircle className="w-3.5 h-3.5" />}
                      <span className="capitalize">{k.replace('_', ' ')}</span>
                    </div>
                  ))}
                </div>
              </div>
            )}

            <button
              onClick={runDiagnosis}
              disabled={!file || validating || diagnosing || (quality !== null && !quality.valid)}
              className="agro-btn-primary w-full mt-5 py-3 text-sm"
            >
              {diagnosing && <Loader2 className="w-4 h-4 animate-spin" />}
              {diagnosing ? 'Analyzing Leaf (TTA + Grad-CAM)...' : 'Run AI Disease Diagnosis'}
            </button>
          </div>
        </div>

        {/* Diagnosis Results Panel */}
        <div className="xl:col-span-7 space-y-5">
          {!result ? (
            <div className="agro-card p-10 text-center text-muted h-full flex flex-col items-center justify-center">
              <ImageIcon className="w-12 h-12 text-forest/30 mb-3" />
              <h3 className="font-bold text-ink text-lg">AI Crop Disease Intelligence Center</h3>
              <p className="text-sm max-w-md mt-1.5">
                Upload a leaf photo or choose a sample leaf on the left to view calibrated prediction confidence, top-3 alternatives, infected leaf area severity, Grad-CAM visual clues, and bilingual treatment guidance.
              </p>
            </div>
          ) : (
            <>
              <div className="agro-card p-6">
                <div className="flex flex-wrap items-start justify-between gap-3 mb-4">
                  <div>
                    <div className="flex flex-wrap gap-2">
                      <StatusPill tone={result.is_healthy ? 'green' : 'amber'}>
                        {result.is_healthy ? 'Healthy Crop' : 'Disease Detected'}
                      </StatusPill>
                      {result.prediction_source === 'gemini_vision_fallback' && (
                        <StatusPill tone="gray">Gemini Vision Fallback (Outside 38 Classes)</StatusPill>
                      )}
                    </div>
                    <h2 className="text-2xl font-extrabold text-forest mt-2">{result.crop} — {result.disease}</h2>
                    <p className="text-xs text-muted mt-1">
                      Advisory AI indicator • Not a substitute for certified expert inspection
                    </p>
                  </div>
                  <div className="text-right">
                    <p className="text-3xl font-extrabold text-ink">{result.confidence_percentage}%</p>
                    <p className="text-xs font-semibold uppercase tracking-wide text-muted">{result.confidence_tier} confidence</p>
                  </div>
                </div>

                {result.is_low_confidence && result.warning && (
                  <div className="mb-4 p-3.5 rounded-xl bg-amber-50 border border-amber-200 flex gap-2 text-xs text-amber-900">
                    <AlertTriangle className="w-4 h-4 shrink-0 mt-0.5" />
                    <span>{result.warning}</span>
                  </div>
                )}

                {/* Severity Bar */}
                <div className="bg-agrobg rounded-xl p-4 mb-4">
                  <div className="flex items-center justify-between text-xs font-semibold mb-1.5">
                    <span>Infected Leaf Area (Severity Estimate)</span>
                    <span className="text-forest">{result.severity.infected_percentage}% • {result.severity.severity_label}</span>
                  </div>
                  <div className="h-2.5 bg-[#E2EAE3] rounded-full overflow-hidden">
                    <div
                      className={`h-full rounded-full ${
                        result.severity.severity_level === 'severe'
                          ? 'bg-red-500'
                          : result.severity.severity_level === 'moderate'
                          ? 'bg-amber-500'
                          : 'bg-forest-600'
                      }`}
                      style={{ width: `${Math.min(100, result.severity.infected_percentage)}%` }}
                    />
                  </div>
                </div>

                {/* Actions */}
                <div className="flex flex-wrap items-center gap-2.5">
                  <VoiceButton text={advText} lang={lang} />
                  <button onClick={openReport} className="agro-btn-secondary py-2 px-3.5 text-xs">
                    <FileDown className="w-4 h-4" /> {t('download_report')}
                  </button>
                  <Link to="/calculator" className="agro-btn-secondary py-2 px-3.5 text-xs">
                    <Calculator className="w-4 h-4" /> Dosage Plan
                  </Link>
                  <Link to="/weather" className="agro-btn-secondary py-2 px-3.5 text-xs">
                    <CloudSun className="w-4 h-4" /> Spray Window
                  </Link>
                  <button
                    type="button"
                    disabled={loadingPlan}
                    onClick={async () => {
                      setLoadingPlan(true);
                      try {
                        const r = await api.post('/api/assistant/action-plan', {
                          crop: result.crop,
                          disease: result.disease,
                          severity_percentage: result.severity?.infected_percentage ?? 0,
                          district: user?.district || 'bengaluru',
                          language: lang,
                        });
                        setActionPlan({ text: r.data.action_plan, provider: r.data.provider });
                      } finally {
                        setLoadingPlan(false);
                      }
                    }}
                    className="agro-btn-secondary py-2 px-3.5 text-xs"
                  >
                    {loadingPlan ? <Loader2 className="w-4 h-4 animate-spin" /> : <MessageSquarePlus className="w-4 h-4" />}
                    AI Weather Action Plan
                  </button>
                </div>
                {actionPlan && (
                  <div className="mt-4 p-4 rounded-xl bg-leaf-light border border-[#C6E2B3] text-xs text-forest whitespace-pre-line leading-relaxed">
                    <div className="font-bold mb-1 uppercase tracking-wide text-[10px]">
                      Personalized Action Plan • {actionPlan.provider}
                    </div>
                    {actionPlan.text}
                  </div>
                )}
              </div>

              {/* Advisory Tabs */}
              <div className="agro-card p-5">
                <div className="flex gap-2 border-b pb-3 mb-4 overflow-x-auto">
                  {(['overview', 'symptoms', 'causes', 'treatment'] as const).map((tab) => (
                    <button
                      key={tab}
                      onClick={() => setAdvTab(tab)}
                      className={`px-3.5 py-1.5 rounded-lg text-xs font-semibold capitalize whitespace-nowrap transition ${
                        advTab === tab ? 'bg-forest text-white' : 'text-muted hover:bg-forest-50 hover:text-forest'
                      }`}
                    >
                      {tab}
                    </button>
                  ))}
                </div>
                <div className="text-sm text-[#2A3A30] whitespace-pre-line leading-relaxed">
                  {advTab === 'overview' && `${result.advisory.overview}\n\nPrecautions:\n${result.advisory.precautions}`}
                  {advTab === 'symptoms' && result.advisory.symptoms}
                  {advTab === 'causes' && `Causes:\n${result.advisory.causes}\n\nSpread:\n${result.advisory.spread}`}
                  {advTab === 'treatment' && `Prevention:\n${result.advisory.prevention}\n\nTreatment:\n${result.advisory.treatment}`}
                </div>
              </div>

              {/* Top-3 Predictions */}
              <div className="agro-card p-5">
                <h3 className="font-bold text-ink text-sm mb-3">Top-3 Alternative Predictions</h3>
                <div className="space-y-3">
                  {result.top_predictions.map((alt) => (
                    <div key={alt.class_name}>
                      <div className="flex justify-between text-xs font-medium mb-1">
                        <span>{alt.crop} — {alt.disease}</span>
                        <span className="font-bold text-forest">{alt.confidence_percentage}%</span>
                      </div>
                      <div className="h-2 bg-[#EEF2EE] rounded-full overflow-hidden">
                        <div className="h-full bg-forest-600 rounded-full" style={{ width: `${Math.min(100, alt.confidence_percentage)}%` }} />
                      </div>
                    </div>
                  ))}
                </div>
              </div>

              {/* Feedback Submission */}
              {result.scan_id && (
                <div className="agro-card p-5">
                  <h3 className="font-bold text-ink text-sm flex items-center gap-2 mb-2">
                    <MessageSquarePlus className="w-4 h-4 text-forest" /> Submit Correction for Expert Review
                  </h3>
                  {fbDone ? (
                    <p className="text-xs text-emerald-700 font-medium">{fbDone}</p>
                  ) : (
                    <div className="flex gap-2">
                      <input
                        className="agro-input text-xs"
                        value={fbText}
                        onChange={(e) => setFbText(e.target.value)}
                        placeholder="Optional note if diagnosis looks incorrect..."
                      />
                      <button onClick={submitFeedback} className="agro-btn-secondary text-xs shrink-0">Submit</button>
                    </div>
                  )}
                </div>
              )}
            </>
          )}
        </div>
      </div>
    </div>
  );
};
