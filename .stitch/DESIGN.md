---
name: "SkripsiFlow UII — Modern Editorial Bento"
projectId: "4893683194760922950"
description: >-
  Modern Editorial Bento — Minimalist Indonesian academic thesis mentoring SaaS
  for Universitas Islam Indonesia (UII), combining Deep Editorial Teal, Crisp
  Zinc light surfaces, Indigo AI/ML highlights, and responsive Desktop Web Left
  Sidebar + Bento Grid across every screen including AI Progress & ML Analytics.
colors:
  primary: "#0F766E"
  on-primary: "#FFFFFF"
  primary-dark: "#115E59"
  primary-light: "#F0FDFA"
  accent: "#4F46E5"
  on-accent: "#FFFFFF"
  accent-light: "#EEF2FF"
  background: "#FAFAFA"
  on-background: "#18181B"
  surface: "#FFFFFF"
  surface-container: "#FFFFFF"
  surface-container-low: "#FAFAFA"
  surface-variant: "#F4F4F5"
  on-surface: "#18181B"
  on-surface-variant: "#52525B"
  outline: "#E4E4E7"
  outline-variant: "#D4D4D8"
  slate-900: "#18181B"
  slate-800: "#27272A"
  slate-700: "#3F3F46"
  slate-600: "#52525B"
  slate-500: "#71717A"
  slate-400: "#A1A1AA"
  slate-300: "#D4D4D8"
  slate-200: "#E4E4E7"
  slate-100: "#F4F4F5"
  slate-50: "#FAFAFA"
  white: "#FFFFFF"
  success: "#10B981"
  success-light: "#ECFDF5"
  warning: "#D97706"
  warning-light: "#FFFBEB"
  danger: "#EF4444"
  danger-light: "#FEF2F2"
  info: "#0284C7"
  info-light: "#F0F9FF"
  dark-surface: "#0F172A"
  dark-surface-container: "#1E293B"
  dark-on-surface: "#FFFFFF"
  dark-on-surface-variant: "#94A3B8"
  dark-indicator: "#818CF8"
typography:
  display-lg:
    fontFamily: "Space Grotesk"
    fontSize: "28px"
    fontWeight: "700"
    lineHeight: "34px"
    letterSpacing: "-0.6px"
  page-title:
    fontFamily: "Space Grotesk"
    fontSize: "22px"
    fontWeight: "700"
    lineHeight: "28px"
    letterSpacing: "-0.4px"
  analytics-title:
    fontFamily: "Space Grotesk"
    fontSize: "22px"
    fontWeight: "700"
    lineHeight: "28px"
    letterSpacing: "-0.3px"
  title-lg:
    fontFamily: "Space Grotesk"
    fontSize: "20px"
    fontWeight: "600"
    lineHeight: "26px"
    letterSpacing: "-0.2px"
  appbar-title:
    fontFamily: "Space Grotesk"
    fontSize: "18px"
    fontWeight: "700"
    lineHeight: "24px"
    letterSpacing: "-0.2px"
  title-md:
    fontFamily: "Plus Jakarta Sans"
    fontSize: "16px"
    fontWeight: "700"
    lineHeight: "22px"
    letterSpacing: "-0.1px"
  body-lg:
    fontFamily: "Plus Jakarta Sans"
    fontSize: "14px"
    fontWeight: "500"
    lineHeight: "20px"
    letterSpacing: "0px"
  label-lg:
    fontFamily: "Plus Jakarta Sans"
    fontSize: "14px"
    fontWeight: "600"
    lineHeight: "20px"
    letterSpacing: "0px"
  body-md:
    fontFamily: "Plus Jakarta Sans"
    fontSize: "13px"
    fontWeight: "400"
    lineHeight: "19px"
    letterSpacing: "0px"
  caption:
    fontFamily: "Plus Jakarta Sans"
    fontSize: "12px"
    fontWeight: "500"
    lineHeight: "16px"
    letterSpacing: "0px"
  micro:
    fontFamily: "Plus Jakarta Sans"
    fontSize: "10.5px"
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
  2xl: "24px"
  page-margin: "16px"
  desktop-gutter: "20px"
  sidebar-width: "260px"
---

# Design System: SkripsiFlow UII — Modern Editorial Bento
**Project ID:** projects/4893683194760922950

## 1. Visual Theme & Atmosphere

**SkripsiFlow UII** uses a **"Modern Editorial Bento"** visual language built specifically for students, advisors, and academic admins of **Universitas Islam Indonesia (UII)**.
- **Editorial Crispness:** High-contrast Zinc-900 (`#18181B`) typography paired with `Space Grotesk` display headings and `Plus Jakarta Sans` UI copy sits on calm `#FAFAFA` canvases and pure `#FFFFFF` Bento cards bounded by crisp `1px solid #E4E4E7` hairline borders.
- **Balanced Brand Energy:** Deep Editorial Teal (`#0F766E` → `#115E59`) anchors primary actions, active sidebar navigation, and hero thesis progress cards, while Electric Indigo (`#4F46E5`) highlights Machine Learning & AI features (`AI Topic Insights`, `AI Progress Analytics`).
- **Responsive Multi-Platform Architecture:**
  - **Mobile (390px):** Stacked asymmetric Bento cards, generous whitespace, and a clean bottom navigation dock.
  - **Desktop Web (1440px):** Persistent **260px Left Sidebar** (SkripsiFlow UII brand header, role-based navigation links, active Teal indicator pill, and bottom user account chip) paired with a structured multi-column **Bento Grid** workspace (`max-width: 1200px` content area).
- **Unified Light ML Analytics Suite:** AI Progress & ML Analytics on both Mobile and Desktop Web shares the exact same `#FAFAFA` Zinc canvas, `#FFFFFF` bordered Bento cards, `#0F766E` Teal metrics, and `#4F46E5` / `#EEF2FF` Indigo AI/ML highlight tokens so the entire app stays cohesive under one theme.

---

## 2. Color Palette & Design Tokens

| Token | Hex | Usage |
| :--- | :--- | :--- |
| `primary` | `#0F766E` | Deep Editorial Teal — Primary CTAs, active sidebar pills, milestone indicators |
| `primaryDark` | `#115E59` | Deep Teal — Gradient anchor & hover/pressed states |
| `primaryLight` | `#F0FDFA` | Soft Teal Tint — Active sidebar background, subtle status highlights |
| `accent` | `#4F46E5` | Indigo 600 — AI/ML insights, topic matching, advisory badges |
| `accentLight` | `#EEF2FF` | Soft Indigo Tint — AI insight callout panels & badges |
| `background` | `#FAFAFA` | Crisp off-white page canvas |
| `surface` | `#FFFFFF` | Bento card surfaces, Top/AppBar, Desktop Left Sidebar |
| `surfaceVariant` | `#F4F4F5` | Secondary containers, input fills, quick-role selector |
| `onSurface` | `#18181B` | Primary editorial headings & strong labels |
| `onSurfaceVariant` | `#52525B` | Body text, descriptions, metadata |
| `outline` | `#E4E4E7` | `1px` Bento card borders, sidebar divider, input outlines |
| `success` | `#10B981` | `APPROVED`, `COMPLETED`, `CONFIRMED`, verified KTM badges |
| `warning` | `#D97706` | `REVISION`, `PENDING`, borderline review warnings |
| `danger` | `#EF4444` | `REJECTED`, `HIGH RISK`, unread bell badge, destructive actions |
| `info` | `#0284C7` | `SUBMITTED`, `REQUESTED`, informational notices |

---

## 3. Navigation Shell (Mobile + Desktop Web)

### Desktop Web (`>= 900px`)
- **Fixed Left Sidebar (`260px` width, `#FFFFFF` background, `1px right border #E4E4E7`):**
  - Top Brand Block: SkripsiFlow UII mark + `"Universitas Islam Indonesia"` caption.
  - Role-Scoped Navigation List (`Dashboard`, `Topik Skripsi`, `Jadwal Konsultasi`, `Roadmap & AI`, `ML Analytics` for Student; `Dashboard`, `Mahasiswa Bimbingan`, `Review Topik`, `Konsultasi`, `ML Analytics` for Lecturer; `Overview`, `Verifikasi & Pengguna`, `Rekap Topik`, `Laju Kelulusan` for Admin).
  - Active item uses `#F0FDFA` fill + `#0F766E` bold label and leading icon.
  - Bottom Account Strip: User initials avatar, Name, NIM/NIDN, Profile & Logout shortcuts.
- **Top Utility Bar (`64px` height):** Page breadcrumb/title + Search or role indicator + Live Notification Bell with unread dot + Quick Action CTA button.
- **Main Content Area (`#FAFAFA`):** Structured **Bento Grid** (`gap: 20px`) separating Hero Progress, Metrics, Quick Actions, Upcoming Schedule, Checklist To-Dos, and AI Insights.

### Mobile (`< 900px`)
- Clean single-column Bento feed (`padding: 16px`, `gap: 14px`) with compact 2-column Bento sub-grids (Stats & AI dual metrics) and bottom navigation bar.

---

## 4. Core Component Rules (Bento Editorial)
- **Bento Cards:** `16px–20px` radius, `1px solid #E4E4E7`, flat elevation with subtle ambient border hover, generous `16px–20px` internal padding.
- **Status Pills:** `9999px` radius, tinted background (`*Light`), `12px SemiBold` semantic text + leading icon.
- **Data Highlights:** Large bold numbers (`Space Grotesk 24px–28px`) paired with concise uppercase/caption labels (`Plus Jakarta Sans 11px–12px`).
- **Academic Context:** Bahasa Indonesia UI copy exclusively tailored for **Universitas Islam Indonesia (UII)** — faculty/prodi selectors, KTM/Kartu Dosen verification, and 8-stage thesis roadmap.
