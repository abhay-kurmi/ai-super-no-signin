# AI SUPER — Phase 3: UI/UX & Design System

## 1. Brand Identity
- **Name:** `AI SUPER`
- **Tagline:** `ONE APP. EVERY AI. UNLIMITED POSSIBILITIES.`
- **Personality:** Intelligent, premium, modern, futuristic, minimalist, effortless.
- **Logo Mark:** Original crystalline **A/S orbital prism** on deep navy (`#070B14`) with electric blue (`#3B82F6`), royal purple (`#7C3AED`), and cyan (`#06B6D4`) luminescence. Stored as `assets/branding/ai_super_icon.png` and rendered natively as Android launcher mipmaps (`mdpi`–`xxxhdpi`) plus adaptive splash branding.

## 2. Color Tokens

### Dark Theme (Default)
| Token | Hex | Usage |
| --- | --- | --- |
| `bgPrimary` | `#070B14` | App canvas & splash backdrop |
| `bgSecondary` | `#0B0F1A` | Drawer, sidebar, bottom bar |
| `surface` | `#131A29` | Cards, panels, sheets |
| `surfaceElevated` | `#1B2438` | Inputs, hover states, code blocks |
| `border` | `#243047` | Subtle 1px dividers |
| `primary` | `#3B82F6` | Electric blue primary actions |
| `secondary` | `#7C3AED` | Royal purple accents & active badges |
| `accent` | `#06B6D4` | Cyan highlights, streaming cursor, voice orb |
| `textPrimary` | `#F8FAFC` | Primary copy & headings |
| `textSecondary` | `#94A3B8` | Subtitles, metadata, timestamps |
| `success` | `#10B981` | Ready/configured provider pills |
| `warning` | `#F59E0B` | Missing key / rate-limit warnings |
| `error` | `#EF4444` | Validation & request errors |

### Light Theme
| Token | Hex | Usage |
| --- | --- | --- |
| `bgPrimary` | `#F8FAFC` | App canvas |
| `bgSecondary` | `#F1F5F9` | Sidebar & grouped panels |
| `surface` | `#FFFFFF` | Cards & composer |
| `surfaceElevated` | `#EEF2F7` | Code blocks & pills |
| `border` | `#CBD5E1` | Crisp 1px dividers |
| `primary` | `#2563EB` | Electric blue primary |
| `secondary` | `#6D28D9` | Royal purple secondary |
| `accent` | `#0891B2` | Cyan accent |
| `textPrimary` | `#0F172A` | Primary headings & body |
| `textSecondary` | `#475569` | Secondary labels |

## 3. Typography & Spacing
- **Display & Headings:** Clean sans-serif (`Inter` / system geometric sans fallback) with tight tracking (`-0.5px` on display titles).
- **Body:** `15px / 1.55` for chat readability; `13px` metadata; `11px` compact badges.
- **Monospace:** `JetBrains Mono` / `monospace` fallback for Coding Workspace, terminal, and fenced code blocks.
- **Spacing Grid:** `4 / 8 / 12 / 16 / 20 / 24 / 32 px`.
- **Corner Radii:** Cards `16px`, buttons `12px`, pills/chips `999px`, bottom sheets `24px`.

## 4. Navigation Architecture
- **Splash (`/`):** Brief 1.1s premium brand reveal → direct route to `/dashboard`. **Zero sign-in check.**
- **Mobile Layout (< 840px):** Persistent drawer menu giving instant 1-tap access to all 20 screens + clean 5-item bottom navigation bar (`Home`, `Chat`, `Studios`, `Projects`, `More`).
- **Tablet / Desktop / Web Layout (≥ 840px):** Collapsible left navigation rail/sidebar with pinned chats, projects, studio switcher, active model selector, and theme toggle.

## 5. UX States & Accessibility
- Every async screen implements explicit **loading**, **empty**, and **error** states with retry actions.
- High-contrast text ratios across both dark and light themes.
- Tactile feedback on send/copy/stop/toggle actions.
- Zero deceptive mockups: whenever no backend API key is configured for a live AI model, the UI clearly shows an inline amber status badge (`Configure Server API Key`) with a direct link to Help & Backend Settings.
