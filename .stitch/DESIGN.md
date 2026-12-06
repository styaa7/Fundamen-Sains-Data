---
name: "SkripsiFlow"
projectId: "7511494132501707749"
description: >-
  Calm Academic Precision — Structured Indonesian thesis mentoring SaaS with
  soft Slate-50 surfaces, crisp white hairline-bordered cards, Indigo-Violet
  brand accents, semantic status pills, and a Slate-900 ML Analytics mode.
colors:
  primary: "#4F46E5"
  on-primary: "#FFFFFF"
  primary-dark: "#4338CA"
  primary-light: "#EEF2FF"
  accent: "#7C3AED"
  on-accent: "#FFFFFF"
  accent-light: "#F5F3FF"
  background: "#F8FAFC"
  on-background: "#0F172A"
  surface: "#FFFFFF"
  surface-container: "#FFFFFF"
  surface-container-low: "#F8FAFC"
  surface-variant: "#F1F5F9"
  on-surface: "#0F172A"
  on-surface-variant: "#475569"
  outline: "#E2E8F0"
  outline-variant: "#CBD5E1"
  slate-900: "#0F172A"
  slate-800: "#1E293B"
  slate-700: "#334155"
  slate-600: "#475569"
  slate-500: "#64748B"
  slate-400: "#94A3B8"
  slate-300: "#CBD5E1"
  slate-200: "#E2E8F0"
  slate-100: "#F1F5F9"
  slate-50: "#F8FAFC"
  white: "#FFFFFF"
  success: "#10B981"
  success-light: "#ECFDF5"
  warning: "#F59E0B"
  warning-light: "#FFFBEB"
  danger: "#EF4444"
  danger-light: "#FEF2F2"
  error: "#EF4444"
  on-error: "#FFFFFF"
  error-container: "#FEF2F2"
  info: "#3B82F6"
  info-light: "#EFF6FF"
  dark-surface: "#0F172A"
  dark-surface-container: "#1E293B"
  dark-on-surface: "#FFFFFF"
  dark-on-surface-variant: "#94A3B8"
  dark-indicator: "#818CF8"
typography:
  display-lg:
    fontFamily: "Inter"
    fontSize: "28px"
    fontWeight: "700"
    lineHeight: "34px"
    letterSpacing: "-0.5px"
  page-title:
    fontFamily: "Inter"
    fontSize: "22px"
    fontWeight: "700"
    lineHeight: "28px"
    letterSpacing: "-0.5px"
  analytics-title:
    fontFamily: "Outfit"
    fontSize: "22px"
    fontWeight: "700"
    lineHeight: "28px"
    letterSpacing: "-0.3px"
  title-lg:
    fontFamily: "Inter"
    fontSize: "20px"
    fontWeight: "600"
    lineHeight: "26px"
    letterSpacing: "-0.2px"
  appbar-title:
    fontFamily: "Inter"
    fontSize: "18px"
    fontWeight: "600"
    lineHeight: "24px"
    letterSpacing: "-0.2px"
  title-md:
    fontFamily: "Inter"
    fontSize: "16px"
    fontWeight: "600"
    lineHeight: "22px"
    letterSpacing: "-0.2px"
  body-lg:
    fontFamily: "Inter"
    fontSize: "14px"
    fontWeight: "400"
    lineHeight: "20px"
    letterSpacing: "0px"
  label-lg:
    fontFamily: "Inter"
    fontSize: "14px"
    fontWeight: "600"
    lineHeight: "20px"
    letterSpacing: "0px"
  body-md:
    fontFamily: "Inter"
    fontSize: "13px"
    fontWeight: "400"
    lineHeight: "19px"
    letterSpacing: "0px"
  analytics-tab:
    fontFamily: "Outfit"
    fontSize: "13px"
    fontWeight: "600"
    lineHeight: "18px"
    letterSpacing: "0px"
  caption:
    fontFamily: "Inter"
    fontSize: "12px"
    fontWeight: "500"
    lineHeight: "16px"
    letterSpacing: "0px"
  label-sm:
    fontFamily: "Inter"
    fontSize: "11px"
    fontWeight: "500"
    lineHeight: "15px"
    letterSpacing: "0px"
  micro:
    fontFamily: "Inter"
    fontSize: "10px"
    fontWeight: "600"
    lineHeight: "14px"
    letterSpacing: "0.2px"
rounded:
  sm: "10px"
  DEFAULT: "12px"
  md: "14px"
  lg: "16px"
  xl: "20px"
  2xl: "24px"
  full: "9999px"
spacing:
  unit: "4px"
  xs: "4px"
  sm: "8px"
  md: "12px"
  lg: "16px"
  xl: "20px"
  page-margin: "16px"
  auth-margin: "24px"
---

# Design System: SkripsiFlow
**Project ID:** projects/7511494132501707749

## 1. Visual Theme & Atmosphere

SkripsiFlow embodies **"Calm Academic Precision"**—a structured, high-trust Indonesian thesis mentoring SaaS tailored for Mahasiswa (students), Dosen Pembimbing (advisors), and Academic Administrators. Rather than feeling heavy or bureaucratic, the primary light-mode interface feels airy, organized, and reassuring: cool Slate-50 (`#F8FAFC`) canvases frame pure white cards (`#FFFFFF`) edged with crisp 1px hairline borders (`#E2E8F0`) and barely-there ambient elevation. Visual energy is reserved intentionally for moments that guide momentum, anchored by a signature Indigo-to-Violet gradient Hero Progress Card (`#4338CA` → `#6366F1` → `#7C3AED`) and soft pastel quick-action squircles.

While daily academic workflows (topic proposals, consultation scheduling, and the 8-stage thesis roadmap) stay bright and serene, the dedicated **ML Analytics** experience (`Prediksi Waktu`, `Risiko`, `Evaluasi Topik`, `Kategori Topik`) deliberately shifts into a focused, high-contrast **Deep Slate Dark Mode** (`#0F172A` scaffold, `#1E293B` elevated panels). Paired with geometric `Outfit` display headers and soft Indigo-400 (`#818CF8`) active indicators, this dark analytical contrast signals data intelligence without disrupting the calm clarity of the main workspace.

---

## 2. Color Palette & Roles

### Primary Foundation
- **Whisper-Cool Academic Canvas (`#F8FAFC` / `slate50`):** Main light-mode scaffold background and nested info containers inside cards.
- **Crisp Paper Surface (`#FFFFFF` / `white`):** Primary card surfaces (`AppCard`), top AppBars, authentication backgrounds, text inputs, and bottom navigation bars.
- **Soft Slate Wash (`#F1F5F9` / `slate100`):** Subtle list dividers, inactive icon containers, demo role selector boxes, and `DRAFT` / `NOT_STARTED` badge fills.
- **Hairline Slate Border (`#E2E8F0` / `slate200`):** Default 1px card strokes, input outlines, outline button borders, and pill counter edges.
- **Muted Pewter Divider (`#CBD5E1` / `slate300`):** Modal bottom sheet drag handles and locked timeline rail connectors.

### Accent & Interactive
- **Scholarly Indigo (`#4F46E5` / `primary`):** Primary CTA button fills, focused input borders, active bottom-nav icons, text links, and `IN_PROGRESS` timeline indicators.
- **Deep Royal Indigo (`#4338CA` / `primaryDark`):** Gradient start on the Hero Progress Card and pressed/hover emphasis states.
- **Misty Indigo Tint (`#EEF2FF` / `primaryLight`):** Secondary button fills, circular avatar backgrounds, `UNDER_REVIEW` badge fill, and unread notification highlights.
- **Electric Academic Violet (`#7C3AED` / `accent`):** Gradient endpoint on the Hero Progress Card and AI/ML feature highlights.
- **Soft Lavender Wash (`#F5F3FF` / `accentLight`):** Quick-action booking tile tint and subtle AI insight surfaces.

### Typography & Text Hierarchy
- **Midnight Ink (`#0F172A` / `slate900`):** Primary headings, AppBar titles, greeting names, and high-emphasis metrics (also serves as the ML Analytics dark scaffold background).
- **Charcoal Slate (`#1E293B` / `slate800`):** Section subheaders, card titles, and elevated panel surfaces in Dark Analytics mode.
- **Deep Graphite (`#334155` / `slate700`):** Primary body copy, AppBar action icons, and outline button text.
- **Readable Slate (`#475569` / `slate600`):** Secondary body copy, form input text, advisor feedback paragraphs, and draft badge labels.
- **Cool Ash (`#64748B` / `slate500`):** Captions, timestamps, subtitles, helper labels, and metadata keys.
- **Silver Slate (`#94A3B8` / `slate400`):** Input placeholders, unselected navigation icons, disclosure chevrons, and dark-mode secondary labels.

### Functional States & Quick-Action Accents
- **Verified Emerald (`#10B981`) on Mint Mist (`#ECFDF5`):** Used for `APPROVED`, `COMPLETED`, `CONFIRMED` status pills, completed roadmap checkmarks, and online status dots.
- **Cautionary Amber (`#F59E0B`) on Warm Cream (`#FFFBEB`):** Used for `REVISION` status pills, pending caution banners, and medium-risk ML indicators (with `#D97706` on `#FFFBEB` for Roadmap quick-action tiles).
- **Alert Coral Red (`#EF4444`) on Soft Rose (`#FEF2F2`):** Used for `REJECTED`, `CANCELLED` status pills, unread counter dots, 409 schedule conflict banners, form validation errors, and Logout danger actions.
- **Informational Cobalt (`#3B82F6`) on Ice Blue (`#EFF6FF`):** Used for `SUBMITTED`, `REQUESTED` status pills, advisor verification notice banners, and linear regression result accents (with `#0284C7` on `#F0F9FF` for Schedule quick-action tiles).
- **Analytics Magenta (`#EC4899`) on Blush Tint (`#FDF2F8`):** Quick-action tile accent for the ML Analytics shortcut.
- **Luminous Periwinkle (`#818CF8`):** Active tab indicator and icon highlight inside the Dark ML Analytics suite.

---

## 3. Typography Rules

### Hierarchy & Weights
- **Primary UI Font (`Inter`):** Humanist-leaning neo-grotesque used across all Light Mode workflows for clean scannability of Bahasa Indonesia academic terms and dense status tables.
  - **Display Large (`28px`, Bold `700`, `-0.5px` tracking):** Hero metrics and splash branding (`26px` Bold on splash).
  - **Page Title (`22px`, Bold `700`, `-0.5px` tracking):** Authentication welcome headlines.
  - **Title Large (`20px`, SemiBold `600`, `-0.2px` tracking):** Major screen section headers.
  - **AppBar Title (`18px`, SemiBold `600`, `-0.2px` tracking):** Left-aligned screen titles.
  - **Title Medium (`16px`, SemiBold `600`, `-0.2px` tracking):** Card headers and dashboard section titles.
  - **Body Large (`14px`, Regular `400` / SemiBold `600` for buttons):** Card prose, list rows, and button labels.
  - **Body Medium (`13px`, Regular `400`):** Form fields, feedback notes, and notification summaries.
  - **Caption & Label Small (`11px–12px`, Medium `500`–SemiBold `600`):** Status pill text (`12px` SemiBold), bottom navigation labels (`11px`), and timestamps.
  - **Micro (`10px`, SemiBold `600`, `+0.2px` tracking):** Compact metric tile sub-labels and milestone numbers.
- **Analytics Display Font (`Outfit`):** Used exclusively in `AnalyticsDashboardScreen` (`22px` Bold title, `13px` SemiBold scrollable tab labels) to give data-science predictions a crisp, technical contrast.

### Spacing Principles
- Tight negative letter-spacing (`-0.2px` to `-0.5px`) keeps larger `Inter` and `Outfit` headlines cohesive without feeling wide.
- Body copy uses neutral tracking (`0px`) and comfortable line-heights (`19px–20px`) so multi-line thesis abstracts, rumusan masalah, and lecturer revision notes remain effortless to scan on mobile screens.

---

## 4. Component Stylings

- **Buttons (`AppButton`):**
  - Generously proportioned touch targets (`14px` vertical, `20px` horizontal padding) with moderately rounded corners (`12px` radius), `0` elevation, and `14px` SemiBold `Inter` labels (plus optional `18px` leading icon with `8px` gap).
  - **Primary:** Scholarly Indigo (`#4F46E5`) fill with Crisp White (`#FFFFFF`) label.
  - **Secondary:** Misty Indigo (`#EEF2FF`) fill with Scholarly Indigo (`#4F46E5`) label.
  - **Outline:** Crisp White (`#FFFFFF`) fill with `1px` Hairline Slate border (`#E2E8F0`) and Deep Graphite (`#334155`) label.
  - **Danger:** Alert Coral Red (`#EF4444`) fill with Crisp White (`#FFFFFF`) label for destructive confirmations and logout.

- **Cards & Containers (`AppCard` & Hero Card):**
  - **Standard `AppCard`:** Crisp White (`#FFFFFF`), generously rounded corners (`16px` radius), `1px` Hairline Slate border (`#E2E8F0`), `16px` internal padding, `0` Material elevation, and an ultra-subtle ambient shadow (`0 2px 8px rgba(15, 23, 42, 0.03)`). Interactive cards wrap content in an `InkWell` ripple matched to `16px` radius.
  - **Hero Progress Card:** Bold `20px` rounded corners, diagonal Indigo-Violet gradient (`#4338CA` → `#6366F1` → `#7C3AED`), ambient glow (`0 8px 18px rgba(79, 70, 229, 0.28)`), glowing cyan-to-gold progress fill (`#38BDF8` → `#FACC15`), interactive 8-stage circular dots, and a translucent dark footer strip (`rgba(0,0,0,0.18)`, `12px` radius).
  - **Quick Action Squircle Tiles:** `48×48` softly rounded squares (`14px` radius) with pastel tinted backgrounds (`#EEF2FF`, `#F0F9FF`, `#F5F3FF`, `#FFFBEB`, `#FDF2F8`) and colored leading icons.
  - **Modal Bottom Sheets (`CalendarSyncSheet` / Stage Modals):** Pure white sheet with `24px` rounded top corners and a centered Slate-300 (`#CBD5E1`) drag handle.

- **Navigation:**
  - **AppBar:** Flat Crisp White (`#FFFFFF`), `0` elevation, left-aligned title (`#0F172A`), Deep Graphite (`#334155`) icons. Dashboard variant pairs a `40×40` circular Indigo-50 avatar (with an `11px` Emerald online dot) and a 2-line Bahasa Indonesia time greeting on the left with Notification Bell (red unread counter badge) and Profile actions on the right.
  - **Bottom Navigation Bar:** Fixed white bar (`#FFFFFF`), elevation `8`, Scholarly Indigo (`#4F46E5`) selected items, Silver Slate (`#94A3B8`) unselected items, `11px` labels.

- **Inputs & Forms (`AppTextField`):**
  - Pure white fill (`#FFFFFF`), `12px` rounded corners, `16px` horizontal / `14px` vertical padding.
  - Default border `1px solid #E2E8F0`; active focus shifts to `1.5px solid #4F46E5`; validation errors highlight in `1px solid #EF4444`. Placeholders use Silver Slate (`#94A3B8`, `13px`).

- **Domain-Specific Components:**
  - **`StatusBadge`:** Full pill shape (`20px` radius, `4px` vertical / `10px` horizontal padding) combining a `13px` icon and `12px` SemiBold Bahasa Indonesia label (`Disetujui`, `Perlu Revisi`, `Ditolak`, `Diajukan`, `Sedang Direview`, `Terkonfirmasi`, `Draft`).
  - **8-Stage Vertical Timeline Rail:** Vertical connected milestone nodes distinguishing Completed (`#10B981` check), In Progress (`#4F46E5` active pulse), and Locked (`#CBD5E1` lock icon), paired with an Informational Cobalt (`#EFF6FF`) advisor approval banner.
  - **Notice & Conflict Banners:** Soft Ice Blue (`#EFF6FF`, `#BFDBFE` border) for verification notices; Soft Rose (`#FEF2F2`, `#EF4444` border/text) for 409 consultation schedule conflicts.

---

## 5. Layout Principles

### Grid & Structure
- **Mobile-First Single Column with Constrained Web Width:** Auth and focused mobile forms constrain cleanly to `420px–480px` max width; dashboards use fluid single-column vertical scrolling with compact 3-column stat rows (`8px` gap), 5-item quick-action docks, and `2×2` admin stat grids (`childAspectRatio: 2.0`).

### Whitespace Strategy
- Built on a **4px base unit** with a consistent **16px horizontal page margin** (`24px` on Login).
- Major dashboard sections breathe with `20px–24px` vertical spacing, while section headers sit `10px–12px` above their cards, and stacked list items keep `10px–12px` separation.

### Alignment & Visual Balance
- Left-aligned AppBar titles and card content establish a crisp editorial reading line for Bahasa Indonesia labels, while Splash, Empty States (`64×64` icon circle + headline + Primary CTA), and Profile headers use centered vertical symmetry.
- Visual weight is anchored at the top of the Student Dashboard by the gradient Hero Card, followed by calm white hairline-bordered cards below.

### Responsive Behavior & Touch
- Primary buttons (`14px` vertical padding + `14px` text) and `48×48` quick-action squircles maintain comfortable mobile touch targets (`>= 44–48px`), while modal bottom sheets (`24px` top radius) keep secondary actions (like calendar sync and stage notes) ergonomic for thumb reach.

---

## 6. Design System Notes for Stitch Generation

### Language to Use
- Describe screens using **"Calm Academic Precision"**: airy Whisper-Cool Academic Canvas (`#F8FAFC`), crisp white hairline-bordered cards (`#FFFFFF` with `1px solid #E2E8F0`, `16px` rounded corners, near-flat elevation), and clean Bahasa Indonesia academic copy (`Bimbingan Terdekat`, `Pengajuan Topik`, `Roadmap Skripsi`, `WIB`).
- For the ML Analytics suite only, specify **"Deep Slate Dark Mode"** (`#0F172A` background, `#1E293B` cards, `Outfit` headings, `#818CF8` active tabs).

### Color References
- Primary Actions & Active Icons: Scholarly Indigo (`#4F46E5`)
- Hero Card Gradient: Deep Royal Indigo (`#4338CA`) to Electric Academic Violet (`#7C3AED`)
- Canvas & Cards: Whisper-Cool Canvas (`#F8FAFC`) + Crisp White (`#FFFFFF`) + Hairline Slate Border (`#E2E8F0`)
- Semantic Pills: Verified Emerald (`#10B981` / `#ECFDF5`), Cautionary Amber (`#F59E0B` / `#FFFBEB`), Alert Coral Red (`#EF4444` / `#FEF2F2`), Informational Cobalt (`#3B82F6` / `#EFF6FF`)

### Component Prompts
- *"Design a mobile Student Progress Timeline screen in Bahasa Indonesia using the SkripsiFlow light theme (`#F8FAFC` canvas, `#FFFFFF` `16px`-radius cards with `1px solid #E2E8F0` borders). Place a soft Ice Blue (`#EFF6FF`) advisor verification notice at the top, followed by a cumulative thesis progress gauge card, two compact ML prediction cards, and an 8-stage vertical timeline rail with Emerald (`#10B981`) check nodes, Scholarly Indigo (`#4F46E5`) active node, and Slate-300 (`#CBD5E1`) locked nodes."*
- *"Design a dark-mode ML Analytics screen (`#0F172A` background, `#1E293B` elevated cards) using `Outfit` bold headers and a 4-tab scrollable bar (`Prediksi Waktu`, `Risiko`, `Evaluasi Topik`, `Kategori Topik`) with a Luminous Periwinkle (`#818CF8`) indicator, interactive parameter sliders, and a Cobalt (`#3B82F6`) prediction summary card."*

### Incremental Iteration
- Generate Light Mode academic screens one flow at a time against `.stitch/DESIGN.md` tokens, verifying that regular cards avoid heavy drop shadows and every status uses a `20px` pill badge (`*Light` tint + semantic foreground). Keep Dark Slate (`#0F172A`) strictly isolated to `/analytics` screens.
