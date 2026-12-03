---
name: MilkHub Modern Logistics
colors:
  primary: "#FF5C00"
  primary-dark: "#E04F00"
  primary-light: "#FFF1EB"
  background: "#F8F9FA"
  surface: "#FFFFFF"
  surface-dark: "#121417"
  surface-dark-elevated: "#1C1F24"
  on-surface: "#111827"
  on-surface-dark: "#F9FAFB"
  text-secondary: "#6B7280"
  text-muted: "#9CA3AF"
  border: "#F0F1F4"
  border-dark: "#2A2E35"
  cow-milk: "#D97706"
  cow-milk-bg: "#FEF3C7"
  buffalo-milk: "#06B6D4"
  buffalo-milk-bg: "#CFFAFE"
  success: "#10B981"
  success-bg: "#ECFDF5"
  warning: "#F59E0B"
  warning-bg: "#FEF3C7"
  error: "#EF4444"
  error-bg: "#FEE2E2"
typography:
  fontFamily: "Work Sans, sans-serif"
  display:
    fontSize: "28px"
    fontWeight: 800
    lineHeight: "1.2"
  heading-lg:
    fontSize: "22px"
    fontWeight: 700
    lineHeight: "1.25"
  heading-md:
    fontSize: "18px"
    fontWeight: 700
    lineHeight: "1.3"
  body-lg:
    fontSize: "16px"
    fontWeight: 500
    lineHeight: "1.4"
  body-md:
    fontSize: "14px"
    fontWeight: 400
    lineHeight: "1.45"
  caption:
    fontSize: "12px"
    fontWeight: 500
    lineHeight: "1.3"
spacing:
  xs: "4px"
  sm: "8px"
  md: "16px"
  lg: "20px"
  xl: "24px"
  xxl: "32px"
rounded:
  sm: "8px"
  md: "14px"
  lg: "20px"
  xl: "24px"
  xxl: "32px"
  full: "9999px"
shadows:
  card: "0 10px 30px rgba(0, 0, 0, 0.035)"
  floating: "0 16px 40px rgba(0, 0, 0, 0.28)"
---

# MilkHub Design System

## 1. Overview
MilkHub is a modern, high-efficiency dairy distribution, morning/evening delivery run tracking, and recurring milk subscription app serving three core user roles: **Customer**, **Seller (Milkman / Delivery Partner)**, and **Admin**.

The visual language follows an ultra-clean **Modern Neo-Logistics & Bento Grid** aesthetic inspired by high-end logistics and fintech mobile apps (Orbix Studio style): warm ivory/off-white canvas, pure white elevated cards with squircle geometry, high-contrast pitch-charcoal floating docks and tracking bottom sheets, punctuated by high-visibility tangerine orange actions and clear dairy semantic tags (Cow Amber / Buffalo Cyan).

---

## 2. Color System & Design Rationale

- **Canvas Background (`#F8F9FA`)**: Warm off-white surface that eliminates eye fatigue during early morning delivery runs while maintaining high card contrast.
- **Surface Pure White (`#FFFFFF`)**: Used for all standard information cards, bento tiles, and modal dialogs.
- **Deep Pitch Charcoal (`#121417` & `#1C1F24`)**: High-contrast anchor color reserved strictly for:
  - The Floating Navigation Dock.
  - The Live Route Tracking bottom sheet.
  - The QR / Barcode Scanner quick-action button in the header.
- **Primary Tangerine Orange (`#FF5C00`)**: Key interactive focal point used for primary call-to-action buttons, active timeline progress steps, the center floating dock `+` action, and phone dialer triggers.
- **Dairy Semantic Tokens**:
  - **Cow Milk (`#D97706` / Tint `#FEF3C7`)**: Distinct amber color cue for cow milk products, tags, and liters.
  - **Buffalo Milk (`#06B6D4` / Tint `#CFFAFE`)**: Distinct cyan color cue for buffalo milk products, tags, and liters.
  - **Delivered (`#10B981` / Tint `#ECFDF5`)**: Mint emerald badge for completed doorstep deliveries.
  - **Paused / Alert (`#EF4444` / Tint `#FEE2E2`)**: Coral alert for vacation pauses ("दूध बंद") and skipped deliveries.

---

## 3. Typography Hierarchy

- **Font Family**: `Work Sans` (or `Plus Jakarta Sans`), mobile-optimized geometric sans.
- **Header Greetings & Titles**: 22–24px, Bold (700/800), tight letter-spacing (-0.5px).
- **Section Headers**: 16–18px, Bold (700), accompanied by trailing "See All" action links.
- **Identifiers & Metrics**: 15–18px, Bold (700) monospace or tabular numerals (`ID: H314315796`, `₹1,450.00`).
- **Secondary Labels**: 13–14px, Medium (500), muted slate `#6B7280`.
- **Badges & Micro-tags**: 11–12px, Semi-Bold (600), uppercase or title case with generous horizontal pill padding.

---

## 4. Key Layout Patterns & Components

### 4.1 Header Bar & Search Row
- **Header**: Top pill address chip ("Route: Sector 4" or "Delivery to: Diriyah 11/2") with pin icon, paired with a right-aligned white squircle notification bell.
- **Search & Scanner**:
  - Full-width rounded white search bar (`BorderRadius.circular(24)`).
  - Adjacent circular deep-charcoal `#121417` button with white QR icon for rapid scanning of customer smart cards or milk bottle crates.

### 4.2 Bento Hero Action Cards
- 2-column horizontal grid of rounded cards (`BorderRadius.circular(22)`):
  - **Card 1**: "Record Delivery / New Sale" with 3D dairy delivery van illustration.
  - **Card 2**: "Track Today's Milk / Active Route" with 3D dairy crate illustration.

### 4.3 Hero Active Tracking Stepper Card
- Squircle white card (`BorderRadius.circular(24)`) featuring:
  - Left circular/rounded thumbnail container with milk icon or item 3D render.
  - Bold Order/Customer ID and product subtitle (e.g., `ID: H314315796` • `1.5L Cow Milk`).
  - Status pill tag in top-right (`In Transit`, `Morning Shift`).
  - **Horizontal Dotted Stepper Timeline**: 4 milestone nodes connected by dotted lines:
    1. Scheduled (Checkmark node)
    2. Out for Delivery (Vehicle node)
    3. Near Doorstep (Clock node with "15m Away" chip)
    4. Delivered (Flag/Doorstep node)
  - Bottom strip: Start time & route name on left, estimated arrival time on right.

### 4.4 Live Route Tracking View (Split Screen)
- **Top 50%**: Minimalist light map showing plotted charcoal delivery route polyline, current vehicle marker (black circular directional arrow), and recipient destination pin (orange pulsing dot).
- **Bottom 50%**: Deep charcoal `#121417` expandable bottom sheet with rounded top corners (`32px`):
  - Subtle drag handle pill.
  - Booking/Customer ID with status badge.
  - Dashed timeline stepper.
  - **2x3 Information Grid**: Route, Address, Customer Name, Due Amount / Bill, Quantity (Liters), Milk Type.
  - **Doorstep Action Bar**: Delivery partner / customer profile avatar + name, large circular Orange `#FF5C00` Call button, and circular WhatsApp / Chat button.
  - Sticky doorstep delivery confirmation button with volume adjustment toggles (+/- 0.5L).

### 4.5 Floating Dark Navigation Dock
- Deep charcoal `#121417` pill navigation bar floating 16px above the screen bottom:
  - Height: 68px, Border-radius: 36px, Soft floating drop shadow.
  - 4 navigation icon buttons (Home, Deliveries/Routes, Stats, Profile).
  - **Elevated Center Action Button**: Circular `#FF5C00` button with pure white `+` icon for primary role actions (Customer: "Pause Milk / Request Extra"; Seller: "One-Tap Delivery").

---

## 5. Role-Specific Screens

1. **Customer Screen**:
   - Daily milk subscription banner (Cow/Buffalo liters, morning/evening delivery times).
   - Vacation pause controller ("Pause Milk / दूध बंद" dialog with date-range picker).
   - Monthly billing widget with instant UPI QR payment gateway trigger.
   - Recent deliveries list with status pills.

2. **Seller (Milkman) Screen**:
   - Shift selector (Morning / Evening) and Route switcher.
   - Pending vacation pause requests card with quick Approve / Reject actions.
   - Route delivery execution list with sequence ordering, wakelock mode, and offline queue auto-sync.
   - One-tap doorstep delivery recording and cash collection recording.

3. **Admin Screen**:
   - High-level KPI Bento tiles (Total active customers, daily liters delivered, pending pauses, total revenue collection).
   - Route dispatch status and seller assignment cards.

---

## 6. Do's and Don'ts

- **DO** use deep charcoal `#121417` for the floating bottom navigation bar and the location tracking bottom sheet to establish high visual contrast.
- **DO** maintain squircle border radii (20px–28px) across all cards and bento items.
- **DO** color-code Cow Milk (`#D97706`) and Buffalo Milk (`#06B6D4`) consistently across all screens.
- **DON'T** use standard Material default elevated buttons or flat blue toolbars.
- **DON'T** clutter the tracking card; rely on the clean horizontal dotted stepper timeline.
- **DON'T** use harsh pure black (`#000000`) backgrounds; stick to `#121417` and `#1C1F24` for dark surfaces.
