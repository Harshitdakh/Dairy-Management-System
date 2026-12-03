---
name: Neo-Logistics Dairy Engine
colors:
  surface: '#f9f9ff'
  surface-dim: '#d3daea'
  surface-bright: '#f9f9ff'
  surface-container-lowest: '#ffffff'
  surface-container-low: '#f0f3ff'
  surface-container: '#e7eefe'
  surface-container-high: '#e2e8f8'
  surface-container-highest: '#dce2f3'
  on-surface: '#151c27'
  on-surface-variant: '#5b4137'
  inverse-surface: '#2a313d'
  inverse-on-surface: '#ebf1ff'
  outline: '#8f7065'
  outline-variant: '#e4beb1'
  surface-tint: '#a73a00'
  primary: '#a73a00'
  on-primary: '#ffffff'
  primary-container: '#ff5c00'
  on-primary-container: '#521800'
  inverse-primary: '#ffb59a'
  secondary: '#5d5e62'
  on-secondary: '#ffffff'
  secondary-container: '#dfdfe3'
  on-secondary-container: '#616266'
  tertiary: '#00687a'
  on-tertiary: '#ffffff'
  tertiary-container: '#00a0bb'
  on-tertiary-container: '#003039'
  error: '#ba1a1a'
  on-error: '#ffffff'
  error-container: '#ffdad6'
  on-error-container: '#93000a'
  primary-fixed: '#ffdbce'
  primary-fixed-dim: '#ffb59a'
  on-primary-fixed: '#370e00'
  on-primary-fixed-variant: '#802a00'
  secondary-fixed: '#e2e2e6'
  secondary-fixed-dim: '#c6c6ca'
  on-secondary-fixed: '#1a1c1f'
  on-secondary-fixed-variant: '#45474a'
  tertiary-fixed: '#acedff'
  tertiary-fixed-dim: '#4cd7f6'
  on-tertiary-fixed: '#001f26'
  on-tertiary-fixed-variant: '#004e5c'
  background: '#f9f9ff'
  on-background: '#151c27'
  surface-variant: '#dce2f3'
  canvas-bg: '#F8F9FA'
  surface-white: '#FFFFFF'
  surface-dark: '#121417'
  surface-dark-elevated: '#1C1F24'
  primary-dark: '#E04F00'
  primary-light: '#FFF1EB'
  cow-amber: '#D97706'
  cow-amber-tint: '#FEF3C7'
  buffalo-cyan: '#06B6D4'
  buffalo-cyan-tint: '#CFFAFE'
  delivered-mint: '#10B981'
  delivered-mint-tint: '#ECFDF5'
  pause-coral: '#EF4444'
  pause-coral-tint: '#FEE2E2'
  border-subtle: '#F0F1F4'
  border-dark: '#2A2E35'
  text-primary: '#111827'
  text-secondary: '#6B7280'
  text-muted: '#9CA3AF'
  text-inverse: '#F9FAFB'
typography:
  display:
    fontFamily: Work Sans
    fontSize: 28px
    fontWeight: '800'
    lineHeight: 34px
    letterSpacing: -0.5px
  headline-lg:
    fontFamily: Work Sans
    fontSize: 22px
    fontWeight: '700'
    lineHeight: 28px
    letterSpacing: -0.3px
  headline-md:
    fontFamily: Work Sans
    fontSize: 18px
    fontWeight: '700'
    lineHeight: 24px
    letterSpacing: -0.2px
  title-sm:
    fontFamily: Work Sans
    fontSize: 15px
    fontWeight: '600'
    lineHeight: 20px
  body-lg:
    fontFamily: Work Sans
    fontSize: 16px
    fontWeight: '500'
    lineHeight: 24px
  body-md:
    fontFamily: Work Sans
    fontSize: 14px
    fontWeight: '400'
    lineHeight: 20px
  body-sm:
    fontFamily: Work Sans
    fontSize: 13px
    fontWeight: '400'
    lineHeight: 18px
  label-lg:
    fontFamily: Work Sans
    fontSize: 14px
    fontWeight: '600'
    lineHeight: 18px
  label-md:
    fontFamily: Work Sans
    fontSize: 12px
    fontWeight: '600'
    lineHeight: 16px
    letterSpacing: 0.2px
  label-sm:
    fontFamily: Work Sans
    fontSize: 11px
    fontWeight: '700'
    lineHeight: 14px
    letterSpacing: 0.5px
rounded:
  sm: 0.25rem
  DEFAULT: 0.5rem
  md: 0.75rem
  lg: 1rem
  xl: 1.5rem
  full: 9999px
spacing:
  gutter: 1rem
  gutter-compact: 0.75rem
  margin: 1.25rem
  margin-mobile: 1rem
  space-xs: 0.25rem
  space-sm: 0.5rem
  space-md: 1rem
  space-lg: 1.25rem
  space-xl: 1.5rem
  space-2xl: 2rem
---

## Brand & Style
This design system defines a tactile, hyper-efficient, modern logistics experience tailored for micro-subscription dairy supply networks. It balances morning utility with tactile warmth, catering simultaneously to consumers managing recurring fresh deliveries, delivery agents executing pre-dawn doorstep delivery runs, and hub administrators orchestrating routes.

The design movement combines **Modern Neo-Logistics** with **Soft Bento Geometry**:
- **Tactile Clarity**: Elevated squircle cards on a muted ivory background remove visual noise and glare during early morning lighting conditions.
- **High-Contrast Anchors**: High-density touchpoints—such as the floating navigation pill, barcode triggers, and live delivery drawer sheets—leverage deep pitch charcoal to ground user focus and anchor vital thumb-zone actions.
- **Micro-Delight & Semantic Precision**: High-energy tangerine orange triggers provide distinct focal points for creation and confirmation, while specialized dairy semantic tones (Cow Amber vs. Buffalo Cyan) eliminate SKU confusion at a glance.

## Colors
The palette balances airy morning tones with purposeful charcoal hardware accents:

- **Primary (`#FF5C00`)**: Tangerine orange drives core conversions—the center quick-action FAB, active tracking nodes, and primary call/confirm buttons.
- **Secondary (`#121417`)**: Pure pitch charcoal serves as an anchoring layer for floating docks, QR scan triggers, and contextual bottom sheets. Pure black (`#000000`) is never used.
- **Canvas & Surface (`#F8F9FA` & `#FFFFFF`)**: The canvas is a soft warm ivory, preventing sterile digital fatigue and allowing white squircle bento modules to stand out with soft diffused elevation.
- **Dairy Semantic Signatures**:
  - **Cow Milk (`#D97706` / `#FEF3C7`)**: Warm amber for cow milk subscriptions, badges, and bottle counters.
  - **Buffalo Milk (`#06B6D4` / `#CFFAFE`)**: Crisp cyan denoting richer buffalo milk variants.
  - **Status Tokens**: Delivered mint (`#10B981`), Pause alert coral (`#EF4444`), and In-Transit orange (`#FF5C00`).

## Typography
`Work Sans` powers the typographic system. Its clean geometric architecture ensures rapid legibility across varying outdoor mobile conditions:

- **Metrics & Identification**: Order numbers (e.g., `ID: H314315796`), volume metrics (`1.5L`), and pricing utilize tabular styling or semi-bold weight (`title-sm` or `headline-md`) for rapid scanning.
- **Section Headers**: Primary headings balance boldness (`headline-md`) with inline navigation links ("See All") set in `label-md` with muted color.
- **Status Tags**: Badges are constrained to `label-sm` with tight uppercase tracking to ensure clear, compact tags on dense cards.

## Layout & Spacing
The layout adheres to a modular **Fluid Bento Grid** structured primarily for handheld single-thumb operation:

- **Mobile Rhythm**: Standard 16px (`1rem`) lateral margins ensure content breathes while maximizing display area for card modules. Vertical stacking utilizes 12px to 16px gaps.
- **Bento Modules**: Action tiles and tracking summaries form symmetrical 2-column or full-width spans. Bento items sit inside balanced internal card padding (`1.25rem`).
- **Safe Clearance**: Persistent bottom floating navigation requires a bottom safe padding of at least 96px (`6rem`) on all scrollable screens to prevent the floating dock from obscuring content.

## Elevation & Depth
Depth is constructed through optical contrast and soft diffused ambient shadows:

- **Canvas to Card**: Pure white surface cards sit upon `#F8F9FA` utilizing an ambient shadow of `0 10px 30px rgba(0, 0, 0, 0.035)` paired with a subtle structural boundary (`1px solid #F0F1F4`).
- **Floating Controls**: The deep charcoal floating navigation pill and bottom sheets project high-elevation floating shadows (`0 16px 40px rgba(0, 0, 0, 0.28)`), visibly separating physical UI layers from background views.
- **Dark Surface Layering**: In the route tracking bottom sheet (`#121417`), secondary card containers and avatar wells step forward using `#1C1F24` paired with fine dark outlines (`1px solid #2A2E35`).

## Shapes
The shape system revolves around soft modern squircles:

- **Standard Bento Cards & Stepper Modules**: 20px–24px corner radii define primary data containers, creating a smooth visual frame.
- **Input Fields & Search Row**: 24px corner radius matching full circular ergonomics.
- **Floating Navigation Dock**: 36px border radius (full capsule contour).
- **Interactive Badges & Pills**: Capsule rounded (`9999px`) for volume tags, shift indicators, and status badges.
- **Action Buttons & Avatar Wells**: 14px–16px rounded squircles or fully circular pills for calling and quick messaging actions.

## Components

### Buttons
- **Primary Action Button**: High-energy `#FF5C00` fill, pure white text, 14px radius, 48px height. Active states trigger a slight scale drop (`0.98`).
- **Hardware Dark Button**: Deep charcoal `#121417` container with crisp white iconography (e.g., circular header QR/Barcode scanner button).
- **Dock FAB**: Elevated center circular orange button (`52px` diameter) with white plus symbol, projecting a tinted glow (`0 8px 20px rgba(255, 92, 0, 0.35)`).
- **Communication Actions**: Circular action discs (44px) in split colors—Tangerine `#FF5C00` for phone calls, White/Charcoal for chat or navigation triggers.

### Chips & Semantic Tags
- **Cow Milk Tag**: `#FEF3C7` container with `#D97706` typography.
- **Buffalo Milk Tag**: `#CFFAFE` container with `#06B6D4` typography.
- **Delivered Status**: `#ECFDF5` container with `#10B981` typography and dot indicator.
- **Delivery Time Chip**: Pill-shaped translucent chip (`rgba(0,0,0,0.04)`) with clock icon and tabular arrival time.

### Stepper & Milestone Card
- Squircle white card housing an active delivery order with a 4-step horizontal milestone stepper:
  - Nodes: Circular discs (24px) connected by 2px dotted connector lines.
  - Active/Completed nodes feature primary orange background or checkmark fills.
  - Pending nodes use neutral muted borders (`#E5E7EB`).
  - Active step features an anchored dynamic badge (e.g., "15m Away").

### Floating Navigation Dock
- Capsule dock suspended 16px above the home indicator, sized at 68px height in `#121417`.
- Features 4 symmetric icon-label pairings in `#9CA3AF` (active state transforms to `#FFFFFF` with amber/orange dot indicator), divided by the raised center primary FAB.

### Live Route Bottom Sheet
- Half-screen expandable drawer anchored to the bottom edge with 32px top squircle corners.
- Dark backdrop `#121417` featuring a subtle top drag pill (`36px x 4px`, `#2A2E35`).
- Internal 2x3 spec grid (Route, Address, Customer, Bill Amount, Liters, Milk Type) styled with `#9CA3AF` labels and `#F9FAFB` bold values.
- Sticky confirmation bar with +/- 0.5L increment steppers for fast delivery adjustments.

### Input & Search Fields
- 48px height, filled with pure white on off-white canvas, surrounded by a 1px `#F0F1F4` border.
- Leading search lens glyph in `#9CA3AF`, trailing clear or voice mic trigger.