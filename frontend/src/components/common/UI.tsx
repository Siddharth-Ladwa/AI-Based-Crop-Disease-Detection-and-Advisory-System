import React from 'react';
import { Volume2, Square, LucideIcon } from 'lucide-react';
import { speakText, stopSpeaking } from '../../utils/speech';
import { Language } from '../../types';

export const PageHeader: React.FC<{ title: string; subtitle?: string; actions?: React.ReactNode }> = ({
  title,
  subtitle,
  actions,
}) => (
  <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-3 mb-6">
    <div>
      <h1 className="text-2xl sm:text-3xl font-bold text-ink tracking-tight">{title}</h1>
      {subtitle && <p className="text-sm text-muted mt-1">{subtitle}</p>}
    </div>
    {actions && <div className="flex items-center gap-2 flex-wrap">{actions}</div>}
  </div>
);

export const StatCard: React.FC<{
  label: string;
  value: string | number;
  icon: LucideIcon;
  hint?: string;
  accent?: 'green' | 'amber' | 'red' | 'blue';
}> = ({ label, value, icon: Icon, hint, accent = 'green' }) => {
  const styles = {
    green: 'bg-forest-50 text-forest',
    amber: 'bg-amber-50 text-amber-700',
    red: 'bg-red-50 text-red-700',
    blue: 'bg-sky-50 text-sky-700',
  }[accent];
  return (
    <div className="agro-card p-5 flex items-start justify-between gap-3">
      <div>
        <p className="text-xs font-medium uppercase tracking-wider text-muted">{label}</p>
        <p className="text-2xl sm:text-3xl font-bold text-ink mt-1.5">{value}</p>
        {hint && <p className="text-xs text-muted mt-1">{hint}</p>}
      </div>
      <div className={`w-11 h-11 rounded-xl flex items-center justify-center shrink-0 ${styles}`}>
        <Icon className="w-5 h-5" />
      </div>
    </div>
  );
};

export const StatusPill: React.FC<{ tone: 'green' | 'amber' | 'red' | 'gray'; children: React.ReactNode }> = ({
  tone,
  children,
}) => {
  const cls = {
    green: 'bg-emerald-50 text-emerald-800 border-emerald-200',
    amber: 'bg-amber-50 text-amber-800 border-amber-200',
    red: 'bg-red-50 text-red-800 border-red-200',
    gray: 'bg-slate-100 text-slate-700 border-slate-200',
  }[tone];
  return <span className={`inline-flex items-center gap-1.5 px-2.5 py-1 rounded-full text-xs font-semibold border ${cls}`}>{children}</span>;
};

export const EmptyState: React.FC<{ icon: LucideIcon; title: string; subtitle?: string; action?: React.ReactNode }> = ({
  icon: Icon,
  title,
  subtitle,
  action,
}) => (
  <div className="agro-card p-10 text-center">
    <div className="w-12 h-12 rounded-2xl bg-forest-50 text-forest mx-auto flex items-center justify-center mb-3">
      <Icon className="w-6 h-6" />
    </div>
    <h3 className="font-semibold text-ink">{title}</h3>
    {subtitle && <p className="text-sm text-muted mt-1 max-w-md mx-auto">{subtitle}</p>}
    {action && <div className="mt-4">{action}</div>}
  </div>
);

export const VoiceButton: React.FC<{ text: string; lang: Language; label?: string }> = ({ text, lang, label }) => {
  const [speaking, setSpeaking] = React.useState(false);

  const toggle = () => {
    if (speaking) {
      stopSpeaking();
      setSpeaking(false);
    } else {
      setSpeaking(true);
      speakText(text, lang, 1.0, () => setSpeaking(false));
    }
  };

  return (
    <button
      type="button"
      onClick={toggle}
      className={`inline-flex items-center gap-2 px-4 py-2 rounded-full text-xs font-semibold border transition ${
        speaking
          ? 'bg-red-50 border-red-200 text-red-700'
          : 'bg-leaf-light border-[#B7DC9F] text-forest hover:bg-[#dff0d4]'
      }`}
    >
      {speaking ? <Square className="w-3.5 h-3.5 fill-current" /> : <Volume2 className="w-4 h-4" />}
      {speaking ? (lang === 'kn' ? 'ಧ್ವನಿ ನಿಲ್ಲಿಸಿ' : 'Stop Voice') : label || (lang === 'kn' ? 'ಸಲಹೆ ಕೇಳಿ (1x)' : 'Listen (1x)')}
    </button>
  );
};
