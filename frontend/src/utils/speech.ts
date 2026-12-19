import { Language } from '../types';

export function speakText(text: string, lang: Language, rate = 1.0, onEnd?: () => void) {
  if (!('speechSynthesis' in window)) return;
  window.speechSynthesis.cancel();
  const clean = text.replace(/[*#_`]/g, ' ').replace(/\s+/g, ' ').trim();
  const utter = new SpeechSynthesisUtterance(clean);
  utter.lang = lang === 'kn' ? 'kn-IN' : 'en-US';
  utter.rate = rate; // Default 1.0x as requested
  utter.pitch = 1.0;
  if (onEnd) utter.onend = onEnd;
  window.speechSynthesis.speak(utter);
}

export function stopSpeaking() {
  if ('speechSynthesis' in window) {
    window.speechSynthesis.cancel();
  }
}

export function startVoiceInput(lang: Language, onText: (transcript: string) => void, onError?: () => void) {
  const SR = (window as unknown as Record<string, unknown>).SpeechRecognition ||
    (window as unknown as Record<string, unknown>).webkitSpeechRecognition;
  if (!SR) {
    onError?.();
    return null;
  }
  const recognition = new (SR as new () => {
    lang: string;
    interimResults: boolean;
    onresult: (e: { results: ArrayLike<ArrayLike<{ transcript: string }>> }) => void;
    onerror: () => void;
    start: () => void;
  })();
  recognition.lang = lang === 'kn' ? 'kn-IN' : 'en-US';
  recognition.interimResults = false;
  recognition.onresult = (e) => {
    const text = e.results?.[0]?.[0]?.transcript || '';
    if (text) onText(text);
  };
  recognition.onerror = () => onError?.();
  recognition.start();
  return recognition;
}
