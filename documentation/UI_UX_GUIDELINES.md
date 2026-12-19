# KrishiRaksha 2.0 — UI/UX Guidelines

## Color Palette
- **Primary Forest Green:** `#174D35`
- **Secondary Green:** `#287A4B`
- **Fresh Leaf Accent:** `#78B957`
- **Warm Agricultural Background:** `#F7F8F2`
- **Card Surface:** `#FFFFFF`
- **Dark Charcoal Text:** `#17251D`
- **Muted Text:** `#758178`
- **Warning Amber:** `#E6A23C`
- **Error Red:** `#D9534F`

## Typography & Accessibility
- Primary UI: `Plus Jakarta Sans` / `Inter` paired with `Noto Sans Kannada` (Google Fonts) for crisp Kannada Unicode rendering.
- Minimum `44px` touch targets on mobile buttons and bottom nav.
- High-contrast status pills, skeleton loaders, truthful empty states, and inline validation errors (no alert popups).

## Layout Architecture
- **Public Landing Page:** Editorial agritech SaaS layout with crisp imagery, feature bento grid, crop showcase, FAQ, and EN/KN toggle.
- **Authenticated App Shell:**
  - Desktop (`lg+`): Fixed left sidebar (`#174D35` accents on crisp white/forest-tinted shell), top search/language/notifications/AI-status/profile bar.
  - Mobile (`<lg`): Responsive drawer + bottom navigation (`Overview`, `Scan`, `Farms`, `Advisory`, `More`).
