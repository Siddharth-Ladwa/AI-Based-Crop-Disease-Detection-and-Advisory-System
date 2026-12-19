import React from 'react';
import { BrowserRouter, Routes, Route, Navigate } from 'react-router-dom';
import { AppLayout } from './layouts/AppLayout';
import { LandingPage } from './pages/LandingPage';
import { LoginPage, RegisterPage, ForgotPasswordPage } from './pages/AuthPages';
import { DashboardPage } from './pages/DashboardPage';
import { ScannerPage } from './pages/ScannerPage';
import { DiseaseLibraryPage, DiseaseDetailPage } from './pages/LibraryPages';
import { HistoryPage } from './pages/HistoryPage';
import { FarmsPage } from './pages/FarmsPage';
import { HealthRecoveryPage } from './pages/HealthRecoveryPage';
import { WeatherPage, CalculatorPage } from './pages/WeatherCalculatorPages';
import {
  CalendarPage,
  AssistantPage,
  MarketPage,
  CommunityPage,
  NotificationsPage,
  SettingsPage,
} from './pages/CommunityToolsPages';
import { ExpertDashboardPage, AdminDashboardPage } from './pages/AdminExpertPages';

export const App: React.FC = () => {
  return (
    <BrowserRouter>
      <Routes>
        <Route path="/" element={<LandingPage />} />
        <Route path="/login" element={<LoginPage />} />
        <Route path="/register" element={<RegisterPage />} />
        <Route path="/forgot-password" element={<ForgotPasswordPage />} />

        <Route element={<AppLayout />}>
          <Route path="/dashboard" element={<DashboardPage />} />
          <Route path="/scanner" element={<ScannerPage />} />
          <Route path="/farms" element={<FarmsPage />} />
          <Route path="/health" element={<HealthRecoveryPage />} />
          <Route path="/library" element={<DiseaseLibraryPage />} />
          <Route path="/library/:rawClass" element={<DiseaseDetailPage />} />
          <Route path="/assistant" element={<AssistantPage />} />
          <Route path="/weather" element={<WeatherPage />} />
          <Route path="/calculator" element={<CalculatorPage />} />
          <Route path="/calendar" element={<CalendarPage />} />
          <Route path="/history" element={<HistoryPage />} />
          <Route path="/market" element={<MarketPage />} />
          <Route path="/community" element={<CommunityPage />} />
          <Route path="/notifications" element={<NotificationsPage />} />
          <Route path="/settings" element={<SettingsPage />} />
          <Route path="/expert" element={<ExpertDashboardPage />} />
          <Route path="/admin" element={<AdminDashboardPage />} />
        </Route>

        <Route path="*" element={<Navigate to="/" replace />} />
      </Routes>
    </BrowserRouter>
  );
};

export default App;
