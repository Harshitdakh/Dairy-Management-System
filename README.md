<div align="center">

# 🥛 MilkHub — Smart Dairy Distribution & Khata Management

**End-to-end daily milk delivery, route sequencing, inventory reconciliation, and automated monthly Khata billing for Dairy Owners, Delivery Partners, and Customers.**

[![Download APK](https://img.shields.io/badge/Download-Android%20APK%20(v1.0.0)-FF5C00?style=for-the-badge&logo=android&logoColor=white)](https://github.com/Harshitdakh/Dairy-Management-System/releases/latest/download/MilkHub-v1.0.0.apk)
[![Flutter](https://img.shields.io/badge/Flutter-3.41.4-02569B?style=for-the-badge&logo=flutter&logoColor=white)](https://flutter.dev)
[![Supabase](https://img.shields.io/badge/Supabase-PostgreSQL%20%2B%20RLS-3ECF8E?style=for-the-badge&logo=supabase&logoColor=white)](https://supabase.com)
[![Riverpod](https://img.shields.io/badge/State-Riverpod-00B4AB?style=for-the-badge)](https://riverpod.dev)

</div>

---

## 📲 Direct Android APK Installation

1. Tap **[Download MilkHub-v1.0.0.apk](https://github.com/Harshitdakh/Dairy-Management-System/releases/latest/download/MilkHub-v1.0.0.apk)** on your Android phone (or visit the [Releases](https://github.com/Harshitdakh/Dairy-Management-System/releases) page).
2. Open the downloaded `.apk` file.
3. If prompted, allow **Install from Unknown Sources** for your browser/file manager and tap **Install**.

---

## ✨ Key Features by Role

### 🛡️ Admin / Dairy Owner
- **Depot Dashboard:** Live KPIs for active customers, today's delivered liters (Cow/Buffalo split), pending vacation pauses, and today's revenue.
- **Route & Stop Sequencing:** Create delivery routes (`morning`, `evening`, `both`), assign delivery partners, and order customer stops.
- **User Provisioning:** Provision new Sellers and Customers securely via the `admin-provision-user` Supabase Edge Function.
- **Financial Ledger & Khata:** Real-time Cash vs. UPI collections audit, rider sales breakdown, and Dairy UPI QR Hub configuration.

### 🚚 Seller / Delivery Partner
- **Live Stock & Shift Launcher:** Track assigned milk vs. delivered vs. remaining stock (Liters & mL) and launch Morning/Evening runs.
- **Ordered Route Stop List:** 1-tap **Mark Delivered** or **Skip**, quick quantity adjustments (`-0.5L` to `+1L`), and screen wakelock during runs.
- **Offline-Resilient Queue:** Automatically queues deliveries locally when mobile connectivity drops and syncs when back online.
- **Spot Sales & Pause Approvals:** Record ad-hoc milk sales and approve/reject customer vacation pauses.

### 🏠 Customer
- **Daily Milk Plan & Quick Actions:** View today's scheduled delivery, assigned milkman (Call / WhatsApp), and bilingual **English / हिन्दी** UI.
- **Self-Service Controls:** Change recurring daily quantity, request one-time **Extra Milk** (via server-authoritative RPC), or schedule **Vacation Pauses**.
- **Digital Khata & UPI Payments:** View monthly consumption history, `fl_chart` analytics, and pay pending bills via dynamic **UPI QR** or UPI app intents.

---

## 📸 App Screenshots

<p align="center">
  <img src="docs/screenshots/login.png" width="180" alt="Login Screen" />
  <img src="docs/screenshots/admin_dashboard.png" width="180" alt="Admin Dashboard" />
  <img src="docs/screenshots/admin_ledger.png" width="180" alt="Admin Financial Ledger" />
</p>
<p align="center">
  <img src="docs/screenshots/seller_dashboard.png" width="180" alt="Seller Dashboard" />
  <img src="docs/screenshots/seller_route.png" width="180" alt="Seller Route Customers" />
  <img src="docs/screenshots/customer_dashboard.png" width="180" alt="Customer Dashboard" />
</p>

---

## 🛠️ Tech Stack & Architecture

| Layer | Technology |
|---|---|
| **Frontend** | Flutter 3.41.4, Dart 3.11.1, Material 3, `google_fonts` (WorkSans) |
| **State Management** | `flutter_riverpod` (`FutureProvider`, `StreamProvider`, `StateNotifier`) |
| **Navigation** | `go_router` with role-based `ShellRoute` & auth redirect guard |
| **Backend & Auth** | Supabase (PostgreSQL 15+, Row Level Security, GoTrue Email & Phone OTP, Deno Edge Functions) |
| **Payments & Sharing** | `qr_flutter`, `url_launcher` (`upi://pay`, `wa.me`, `tel:`) |
| **Localization** | `flutter_localizations` + ARB (`en`, `hi`) |
| **Testing** | 33 test files (Unit, E2E, Adversarial) with in-memory repository fakes |

---

## 🚀 Running Locally

```bash
# 1. Install dependencies
flutter pub get

# 2. Configure environment (.env is gitignored)
# Create a .env file with:
# SUPABASE_URL=https://<your-project>.supabase.co
# SUPABASE_ANON_KEY=<your-anon-key>

# 3. Run on connected Android device
flutter run

# 4. Run automated tests
flutter test
```

---

## 📂 Project Structure

```text
lib/
├── config/          # AppTheme (Material 3, dairy domain colors)
├── core/            # Shared utilities & parsers
├── features/
│   ├── admin/       # AdminShell, Dashboard, Routes, Sellers/Customers CRUD, Ledger
│   ├── auth/        # Splash, Onboarding, Login (OTP & Email), Signup
│   ├── common/      # Calendar, Collections Hub, Reports, Notifications, Settings
│   ├── customer/    # CustomerShell, Home, History, Analytics, Modals
│   ├── payment/     # UPI QR Dialog, Doorstep Cash, Fake Payment Gateway
│   └── seller/      # SellerShell, Home, Route Customers, Record Sale, Analytics
├── l10n/            # English & Hindi ARB localizations
├── models/          # Strongly typed data models
├── providers/       # Riverpod providers & session cache invalidation
├── routes/          # GoRouter configuration
├── services/        # Supabase repositories, OfflineDeliveryQueueService, UPI & WhatsApp
└── widgets/         # Reusable UI components
supabase/
├── functions/       # admin-provision-user Deno Edge Function
└── migrations/      # PostgreSQL schema, triggers, and RLS policies
```
