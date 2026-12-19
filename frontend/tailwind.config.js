/** @type {import('tailwindcss').Config} */
export default {
  content: ['./index.html', './src/**/*.{js,ts,jsx,tsx}'],
  theme: {
    extend: {
      colors: {
        forest: {
          DEFAULT: '#174D35',
          50: '#EEF5F1',
          100: '#D4E7DC',
          600: '#287A4B',
          700: '#1F633D',
          800: '#174D35',
          900: '#0F3625',
        },
        leaf: {
          DEFAULT: '#78B957',
          light: '#EBF5E5',
        },
        agrobg: '#F7F8F2',
        ink: '#17251D',
        muted: '#758178',
      },
      fontFamily: {
        sans: ['"Plus Jakarta Sans"', '"Inter"', '"Noto Sans Kannada"', 'system-ui', 'sans-serif'],
      },
      boxShadow: {
        card: '0 2px 14px rgba(23, 77, 53, 0.05)',
        soft: '0 10px 30px rgba(23, 77, 53, 0.08)',
      },
    },
  },
  plugins: [],
};
