---
name: "贺州学院 — Campus Portal & Timetable Design System"
description: "A calm, warm-paper mobile design system for Hezhou University students, anchored by academic crimson and soft tonal course tiles."
---

## Overview

贺州学院校园平台 is a mobile-first campus portal and timetable system. It pairs a warm paper surface (`#FAF9F5`) with Hezhou University's academic crimson (`#93000B` / `#B91C1C`) and warm amber accents to evoke the clarity of a well-printed academic planner. The visual style is **Minimalist & Editorial**: generous whitespace, flat tonal course tiles with subtle 1px inner borders, crisp tabular timestamps, and progressive disclosure.

## Colors

The palette anchors on a warm paper ground (`#FAF9F5`) in light mode and a warm obsidian charcoal (`#121412`) in dark mode, reducing glare during early-morning and late-night schedule checks. Academic crimson (`#93000B` / `#B91C1C` in light mode; `#FFB4AB` / `#B91C1C` in dark mode) echoes the Hezhou University emblem for primary actions, active tabs, and today's column, while warm amber highlights upcoming classes and exam reminders. Course and service tiles use soft pastel fills in light mode and deep muted tonal fills (`dark-tile-*`) paired with high-contrast tinted ink (`dark-on-tile-*`) in dark mode so each subject stays recognizable without harsh glare.

```yaml
colors:
  accent: "#B91C1C"
  tile-emerald: "#DDF4E8"
  on-tile-emerald: "#003823"
  tile-amber: "#FFEDE5"
  on-tile-amber: "#532200"
  tile-rose: "#FFEDEB"
  on-tile-rose: "#591B1D"
  tile-sage: "#E9F4EA"
  on-tile-sage: "#29332C"
  tile-stone: "#EFEEEA"
  on-tile-stone: "#2F312E"
  dark-tile-emerald: "#152E24"
  dark-on-tile-emerald: "#A8E5C7"
  dark-tile-amber: "#342117"
  dark-on-tile-amber: "#FFD3B8"
  dark-tile-rose: "#361D20"
  dark-on-tile-rose: "#FFC9CD"
  dark-tile-sage: "#1E2B22"
  dark-on-tile-sage: "#C3DEC9"
  dark-tile-stone: "#252624"
  dark-on-tile-stone: "#D8D9D5"
  light:
    primary: "#93000B"
    on-primary: "#FFFFFF"
    primary-container: "#B91C1C"
    on-primary-container: "#FFCDC7"
    secondary: "#9B4500"
    on-secondary: "#FFFFFF"
    secondary-container: "#FD8A42"
    on-secondary-container: "#682C00"
    tertiary: "#00497F"
    on-tertiary: "#FFFFFF"
    tertiary-container: "#0061A6"
    on-tertiary-container: "#C1DBFF"
    error: "#BA1A1A"
    on-error: "#FFFFFF"
    error-container: "#FFDAD6"
    on-error-container: "#93000A"
    background: "#FAF9F5"
    on-background: "#1B1C1A"
    surface: "#FAF9F5"
    surface-dim: "#DBDAD6"
    surface-bright: "#FAF9F5"
    surface-container-lowest: "#FFFFFF"
    surface-container-low: "#F4F4F0"
    surface-container: "#EFEEEA"
    surface-container-high: "#E9E8E4"
    surface-container-highest: "#E3E2DF"
    on-surface: "#1B1C1A"
    surface-variant: "#FFDAD6"
    on-surface-variant: "#5B403D"
    outline: "#8F6F6C"
    outline-variant: "#E4BEB9"
    inverse-surface: "#2F312E"
    inverse-on-surface: "#F2F1ED"
    inverse-primary: "#FFB4AB"
  dark:
    primary: "#FFB4AB"
    on-primary: "#690005"
    primary-container: "#B91C1C"
    on-primary-container: "#FFCDC7"
    secondary: "#FFB68E"
    on-secondary: "#532200"
    secondary-container: "#AB4C00"
    on-secondary-container: "#FFE2D5"
    tertiary: "#A0CAFF"
    on-tertiary: "#003259"
    tertiary-container: "#0061A6"
    on-tertiary-container: "#C1DBFF"
    error: "#FFB4AB"
    on-error: "#690005"
    error-container: "#93000A"
    on-error-container: "#FFDAD6"
    background: "#121412"
    on-background: "#E3E2DF"
    surface: "#121412"
    surface-dim: "#121412"
    surface-bright: "#383937"
    surface-container-lowest: "#0D0F0D"
    surface-container-low: "#1B1C1A"
    surface-container: "#1F201E"
    surface-container-high: "#292A28"
    surface-container-highest: "#343533"
    on-surface: "#E3E2DF"
    surface-variant: "#5B403D"
    on-surface-variant: "#E4BEB9"
    outline: "#AB8985"
    outline-variant: "#5B403D"
    inverse-surface: "#E3E2DF"
    inverse-on-surface: "#2F312E"
    inverse-primary: "#B91C1C"
```

## Typography

**Manrope** drives headlines and course titles with crisp geometric clarity. **Commissioner** handles body copy, teacher names, and classroom labels with open counters that stay legible at compact mobile sizes. **Source Code Pro** renders period numbers, class times, and week indices in tabular monospace so columns align cleanly.

```yaml
typography:
  display-lg:
    fontFamily: "Manrope"
    fontSize: 36px
    fontWeight: 700
    lineHeight: 42px
    letterSpacing: -0.5px
  display-lg-mobile:
    fontFamily: "Manrope"
    fontSize: 28px
    fontWeight: 700
    lineHeight: 34px
    letterSpacing: -0.25px
  headline-lg:
    fontFamily: "Manrope"
    fontSize: 24px
    fontWeight: 700
    lineHeight: 30px
    letterSpacing: -0.25px
  headline-md:
    fontFamily: "Manrope"
    fontSize: 18px
    fontWeight: 700
    lineHeight: 24px
    letterSpacing: 0px
  title-md:
    fontFamily: "Manrope"
    fontSize: 15px
    fontWeight: 600
    lineHeight: 20px
    letterSpacing: 0px
  title-sm:
    fontFamily: "Manrope"
    fontSize: 13px
    fontWeight: 600
    lineHeight: 17px
    letterSpacing: 0px
  body-md:
    fontFamily: "Commissioner"
    fontSize: 14px
    fontWeight: 400
    lineHeight: 20px
    letterSpacing: 0px
  body-sm:
    fontFamily: "Commissioner"
    fontSize: 12px
    fontWeight: 400
    lineHeight: 16px
    letterSpacing: 0px
  label-lg:
    fontFamily: "Manrope"
    fontSize: 13px
    fontWeight: 600
    lineHeight: 18px
    letterSpacing: 0.1px
  label-md:
    fontFamily: "Commissioner"
    fontSize: 12px
    fontWeight: 500
    lineHeight: 14px
    letterSpacing: 0.1px
  label-sm:
    fontFamily: "Commissioner"
    fontSize: 12px
    fontWeight: 500
    lineHeight: 13px
    letterSpacing: 0.2px
  mono-sm:
    fontFamily: "Source Code Pro"
    fontSize: 12px
    fontWeight: 500
    lineHeight: 14px
    letterSpacing: 0px
```

## Layout & Spacing

The mobile interface uses a **Fluid Grid** anchored by a 36px left time-axis column and 5 equal-width weekday columns (Mon–Fri, with horizontal scroll or toggle for Sat–Sun). A strict 4px base unit keeps timetable cells, inner tile padding, and navigation bars aligned.

```yaml
spacing:
  gutter-xs: 4px
  gutter-sm: 8px
  gutter-md: 12px
  gutter-lg: 16px
  gutter-xl: 24px
  section: 32px
  page-margin: 16px
```

## Elevation & Depth

Hierarchy relies on **Tonal Layers & Low-Contrast Outlines** rather than drop shadows. The main canvas sits on `surface` (`#FAF9F5`), while sticky headers, bottom navigation, and detail sheets step up to `surface-container-lowest` (`#FFFFFF`) or `surface-container-low` (`#F4F4F0`) separated by `1px` `outline-variant` hairlines. Course tiles use flat pastel fills with a subtle `1px` inner border, reserving shadows solely for the modal bottom sheet backdrop and floating sheet edge.

## Shapes

Softly rounded corners (`12px`) give course tiles a friendly, tactile card feel without wasting vertical space inside 2-period blocks. Week selector pills and status badges use full pill radii (`9999px`), while the bottom detail sheet uses `24px` top corners.

```yaml
rounded:
  sm: 6px
  DEFAULT: 8px
  md: 12px
  lg: 16px
  xl: 24px
  full: 9999px
```

## Motion & Micro-interaction

Motion is crisp and purposeful. Tapping a course tile or switching weeks provides immediate 120ms feedback, while the course detail bottom sheet glides in over 240ms with a decelerating curve. Nothing loops or pulses decoratively.

```yaml
motion:
  state-change:
    duration: 120ms
    delay: 0ms
    timingFunction: ease-out
  sheet-enter:
    duration: 240ms
    delay: 0ms
    timingFunction: cubic-bezier(0.2, 0, 0, 1)
  sheet-exit:
    duration: 160ms
    delay: 0ms
    timingFunction: cubic-bezier(0.3, 0, 1, 1)
```

## Voice & Content Strategy

- **Tone of voice:** Calm, concise, and helpful — like a reliable academic assistant. Avoids slang or decorative fluff.
- **Terminology:** Always use "第X周" for weeks, "第X-Y节" for class periods, "任课教师" for instructor, and "上课地点" for classroom.
- **Time & numbers:** Use 24-hour `HH:MM` format (`08:00–09:35`) with tabular numerals.
- **Empty slots:** Leave free periods as clean negative space on the grid rather than filling them with "无课" placeholders.

## Components

Component implementations live as individual HTML sticker sheet files in
`components/`. Each file contains the canonical, styled HTML components with
`<!-- COMPONENT: name -->` comment markers. Read each file before use.

- **Button** → `@components/button.html` — `button-primary`, `button-icon`, `button-with-icon`
- **Card** → `@components/card.html` — `card-elevated`, `card-action`, `card-interactive`, `card-interactive-2`
- **Chip** → `@components/chip.html` — `chip-action`, `chip-input`, `chip-with-icon`
- **Modal** → `@components/modal.html` — `modal-standard`, `modal-alert`, `modal-drawer`
- **Typography** → `@components/typography.html` — `typography-display`, `typography-body`, `typography-label`
