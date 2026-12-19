import React from 'react';
import { Link } from 'react-router-dom';
import { motion } from 'framer-motion';
import {
  Leaf,
  ScanLine,
  BookOpen,
  ShieldCheck,
  CloudSun,
  Calculator,
  Tractor,
  Globe,
  ArrowRight,
  Sparkles,
  CheckCircle2,
} from 'lucide-react';
import { useLang } from '../contexts/LanguageContext';

const CROPS = [
  'Apple', 'Blueberry', 'Cherry', 'Corn (Maize)', 'Grape', 'Orange', 'Peach',
  'Bell Pepper', 'Potato', 'Raspberry', 'Soybean', 'Squash', 'Strawberry', 'Tomato',
];

export const LandingPage: React.FC = () => {
  const { lang, toggleLang, t } = useLang();

  return (
    <div className="min-h-screen bg-agrobg text-ink">
      {/* Top Navbar */}
      <header className="sticky top-0 z-30 bg-white/90 backdrop-blur border-b border-[#E5ECE6]">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 h-16 flex items-center justify-between gap-4">
          <Link to="/" className="flex items-center gap-2.5">
            <div className="w-9 h-9 rounded-xl bg-forest text-white flex items-center justify-center">
              <Leaf className="w-5 h-5" />
            </div>
            <div>
              <span className="font-extrabold text-forest text-lg tracking-tight">{t('brand')}</span>
            </div>
          </Link>
          <div className="flex items-center gap-2 sm:gap-3">
            <Link to="/library" className="hidden md:inline-block text-sm font-medium text-[#394A40] hover:text-forest px-3 py-1.5">
              {t('nav_library')}
            </Link>
            <button onClick={toggleLang} className="agro-btn-secondary py-1.5 px-3 text-xs">
              <Globe className="w-3.5 h-3.5" />
              {lang === 'en' ? 'ಕನ್ನಡ' : 'English'}
            </button>
            <Link to="/login" className="text-sm font-semibold text-forest px-3 py-1.5 hover:underline">
              {t('login')}
            </Link>
            <Link to="/register" className="agro-btn-primary py-2 px-4 text-sm hidden sm:inline-flex">
              {t('register')}
            </Link>
          </div>
        </div>
      </header>

      {/* Hero Section */}
      <section className="max-w-7xl mx-auto px-4 sm:px-6 pt-12 pb-16 lg:pt-20 lg:pb-24 grid lg:grid-cols-12 gap-10 items-center">
        <motion.div
          initial={{ opacity: 0, y: 16 }}
          animate={{ opacity: 1, y: 0 }}
          transition={{ duration: 0.45 }}
          className="lg:col-span-7"
        >
          <span className="inline-flex items-center gap-2 px-3.5 py-1.5 rounded-full bg-leaf-light border border-[#C6E2B3] text-forest text-xs font-semibold mb-5">
            <Sparkles className="w-3.5 h-3.5" />
            {lang === 'kn' ? 'ಕೃಷಿ AI ಗುಪ್ತಚರ ವೇದಿಕೆ • 38 ರೋಗ ವರ್ಗಗಳು' : 'KrishiRaksha 2.0 • 38 Crop Disease Classes'}
          </span>
          <h1 className="text-4xl sm:text-5xl lg:text-6xl font-extrabold tracking-tight text-[#12261C] leading-[1.08]">
            {t('hero_title')}
          </h1>
          <p className="text-base sm:text-lg text-[#56645C] mt-5 max-w-2xl leading-relaxed">
            {t('hero_subtitle')}
          </p>
          <div className="flex flex-wrap items-center gap-3 mt-8">
            <Link to="/scanner" className="agro-btn-primary px-6 py-3.5 text-sm sm:text-base shadow-soft">
              <ScanLine className="w-5 h-5" />
              {t('start_scanning')}
              <ArrowRight className="w-4 h-4" />
            </Link>
            <Link to="/library" className="agro-btn-secondary px-6 py-3.5 text-sm sm:text-base">
              <BookOpen className="w-5 h-5" />
              {t('explore_guide')}
            </Link>
          </div>
          <div className="flex flex-wrap gap-6 mt-8 text-xs sm:text-sm text-[#4A5950]">
            {['MobileNetV2 + 3-View TTA', 'Blur & Non-Leaf Gate', 'English & ಕನ್ನಡ Voice'].map((item) => (
              <span key={item} className="inline-flex items-center gap-1.5 font-medium">
                <CheckCircle2 className="w-4 h-4 text-leaf" />
                {item}
              </span>
            ))}
          </div>
        </motion.div>

        <motion.div
          initial={{ opacity: 0, scale: 0.96 }}
          animate={{ opacity: 1, scale: 1 }}
          transition={{ duration: 0.5, delay: 0.1 }}
          className="lg:col-span-5"
        >
          <div className="bg-forest text-white rounded-3xl p-6 sm:p-8 shadow-soft relative overflow-hidden">
            <div className="absolute -right-12 -top-12 w-48 h-48 rounded-full bg-leaf/20 blur-2xl" />
            <p className="text-xs uppercase tracking-widest text-[#BBE0A8] font-semibold">Live Platform Capabilities</p>
            <h2 className="text-2xl font-bold mt-2">{t('tagline')}</h2>
            <div className="grid grid-cols-2 gap-3 mt-6">
              {[
                { label: 'Plant Species', val: '14' },
                { label: 'Disease Classes', val: '38' },
                { label: 'Test Accuracy*', val: '92.9%' },
                { label: 'Languages', val: 'EN / KN' },
              ].map((s) => (
                <div key={s.label} className="bg-white/10 backdrop-blur rounded-2xl p-4 border border-white/10">
                  <p className="text-2xl font-extrabold">{s.val}</p>
                  <p className="text-xs text-[#D5E6DB] mt-0.5">{s.label}</p>
                </div>
              ))}
            </div>
            <p className="text-[11px] text-[#C5DCD0] mt-4">
              *Measured on 798 held-out PlantVillage lab test images (macro F1: 0.927). Field results depend on photo quality.
            </p>
          </div>
        </motion.div>
      </section>

      {/* Feature Bento Grid */}
      <section className="max-w-7xl mx-auto px-4 sm:px-6 pb-16">
        <div className="grid sm:grid-cols-2 lg:grid-cols-4 gap-5">
          {[
            { icon: ShieldCheck, title: 'Quality & OOD Gate', desc: 'Rejects blurry, dark, glare, and non-leaf photos before AI runs.' },
            { icon: Tractor, title: 'Farms, Plots & Cycles', desc: 'Track User → Farm → Plot → Crop Cycle → Scan health history.' },
            { icon: CloudSun, title: 'Weather Outbreak Risk', desc: 'Open-Meteo forecasts with rain-free spray windows & risk score.' },
            { icon: Calculator, title: 'Spray Dosage Planner', desc: 'Exact water volume, tank count & cost estimates for Acre/Gunta/Ha.' },
          ].map((f) => {
            const Icon = f.icon;
            return (
              <div key={f.title} className="agro-card p-6 hover:shadow-soft transition">
                <div className="w-11 h-11 rounded-xl bg-forest-50 text-forest flex items-center justify-center mb-4">
                  <Icon className="w-5 h-5" />
                </div>
                <h3 className="font-bold text-ink">{f.title}</h3>
                <p className="text-sm text-muted mt-1.5 leading-relaxed">{f.desc}</p>
              </div>
            );
          })}
        </div>
      </section>

      {/* Supported Crops */}
      <section className="max-w-7xl mx-auto px-4 sm:px-6 pb-16">
        <div className="agro-card p-7 sm:p-9">
          <h2 className="text-2xl font-bold text-ink">14 Supported Crop Species</h2>
          <p className="text-sm text-muted mt-1">38 healthy and diseased classes backed by bilingual English & Kannada advisories.</p>
          <div className="flex flex-wrap gap-2.5 mt-5">
            {CROPS.map((crop) => (
              <Link
                key={crop}
                to={`/library?q=${encodeURIComponent(crop.split(' ')[0])}`}
                className="px-4 py-2 rounded-full bg-agrobg border border-[#DCE5DD] text-sm font-medium text-forest hover:bg-forest-50 transition"
              >
                {crop}
              </Link>
            ))}
          </div>
        </div>
      </section>

      <footer className="border-t border-[#E5ECE6] bg-white py-8 px-4">
        <div className="max-w-7xl mx-auto flex flex-col sm:flex-row items-center justify-between gap-3 text-sm text-muted">
          <span className="font-semibold text-forest">KrishiRaksha 2.0 (ಕೃಷಿರಕ್ಷಾ)</span>
          <span>Advisory platform only — always verify critical crop treatments with certified agronomists.</span>
        </div>
      </footer>
    </div>
  );
};
