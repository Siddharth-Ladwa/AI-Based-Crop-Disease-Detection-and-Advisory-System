export type Language = 'en' | 'kn';

export interface UserPreferences {
  language: Language;
  tts_rate: number;
  notifications_enabled?: boolean | number;
  weather_alerts_enabled?: boolean | number;
  default_district: string;
}

export interface User {
  id: number;
  full_name: string;
  email: string;
  phone?: string;
  district: string;
  state: string;
  roles: string[];
  preferences: UserPreferences;
  created_at?: string;
}

export interface Advisory {
  raw_class?: string;
  species?: string;
  crop: string;
  disease: string;
  is_healthy: boolean;
  overview: string;
  symptoms: string;
  causes: string;
  spread: string;
  prevention: string;
  treatment: string;
  precautions: string;
}

export interface QualityReport {
  valid: boolean;
  reason_code: string;
  quality_score: number;
  warnings: string[];
  error?: string;
  message?: string;
  metrics: Record<string, number>;
  checks: Record<string, boolean>;
}

export interface SeverityInfo {
  infected_percentage: number;
  severity_level: 'healthy' | 'mild' | 'moderate' | 'severe' | 'unknown';
  severity_label: string;
}

export interface AlternativePrediction {
  class_name: string;
  crop: string;
  disease: string;
  confidence_percentage: number;
}

export interface PredictionResponse {
  status: string;
  scan_id?: number;
  prediction_source?: string;
  ai_provider?: string;
  is_low_confidence: boolean;
  confidence_tier: 'high' | 'moderate' | 'low';
  confidence: number;
  confidence_percentage: number;
  raw_class: string;
  crop: string;
  disease: string;
  is_healthy: boolean;
  language: Language;
  advisory: Advisory;
  warning?: string | null;
  top_predictions: AlternativePrediction[];
  quality: QualityReport;
  severity: SeverityInfo;
  gradcam_image?: string | null;
}

export interface Farm {
  id: number;
  name: string;
  location?: string;
  district: string;
  state: string;
  area_value: number;
  area_unit: string;
  soil_type?: string;
  irrigation_type?: string;
  description?: string;
  plots_count?: number;
  scans_count?: number;
  plots?: FarmPlot[];
}

export interface FarmPlot {
  id: number;
  farm_id: number;
  farm_name?: string;
  name: string;
  crop_type: string;
  crop_variety?: string;
  sowing_date?: string;
  expected_harvest_date?: string;
  area_value: number;
  area_unit: string;
  growth_stage?: string;
  irrigation_method?: string;
}

export interface ScanRecord {
  id: number;
  raw_class: string;
  crop_name: string;
  disease_name: string;
  is_healthy: number | boolean;
  confidence_percentage: number;
  confidence_tier: string;
  infected_percentage?: number;
  severity_level?: string;
  severity_label?: string;
  quality_score?: number;
  image_path?: string;
  gradcam_path?: string;
  farm_name?: string;
  plot_name?: string;
  expert_status?: string;
  created_at: string;
}

export interface WeatherRisk {
  district: string;
  source: string;
  temperature_c: number;
  humidity_pct: number;
  wind_kmh: number;
  rain_prob_24h: number;
  risk_score: number;
  risk_level: 'low' | 'moderate' | 'high';
  risk_label: string;
  spray_window_advice: string;
  available_districts: { key: string; name: string }[];
}
