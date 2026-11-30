# SafarLine — Passenger Mobile App

A cross-platform **Flutter** passenger mobile application (`bus_app`) for the **SafarLine Bus Management System**. Built with **Clean Architecture**, **Riverpod**, **Dio**, and **GoRouter**, it provides end-to-end intercity bus booking across Pakistan — from bilingual route discovery (English LTR / Urdu RTL) and interactive multi-deck seat maps with women-safety seating rules to hosted Stripe checkout, QR boarding passes, PDF export, and automated cancellation refund estimation.

---

## Table of Contents

- [Key Capabilities](#key-capabilities)
- [Tech Stack & Dependencies](#tech-stack--dependencies)
- [Architecture & Project Structure](#architecture--project-structure)
- [Core Layer Infrastructure](#core-layer-infrastructure)
- [Detailed Module Breakdown (Modules 1–8)](#detailed-module-breakdown-modules-18)
- [Screen & Route Map](#screen--route-map)
- [Backend API Integration](#backend-api-integration)
- [Getting Started & Configuration](#getting-started--configuration)
- [Deep Linking & Platform Setup](#deep-linking--platform-setup)
- [Testing & Verification](#testing--verification)

---

## Key Capabilities

- **Clean Architecture & Feature Modularity:** Strict separation of `domain` (entities, repository contracts, use cases), `data` (remote/local datasources, defensive JSON models, repository implementations), and `presentation` (Riverpod notifiers, screens, widgets).
- **Guest Browse + Seat-Hold Login Gate:** Unauthenticated passengers can browse popular corridors, search trips, inspect routes/terminals, and explore live coach seat maps; authentication is enforced seamlessly at `Hold Seats` with full seat-selection preservation and automatic return-to restoration.
- **Women-Safety Seating Logic:** Supports `MALE`, `FEMALE`, and `OTHER` traveler segmentation, ladies-only seats (`isLadiesOnly`), dynamic female-adjacent restriction enforcement (`femaleAdjacentRestricted`), and server-synced 400/409 seat-guard recovery.
- **Persistent Booking Wizard:** Caches selected trip segment, seat selection, gender assignments, and active 10-minute server lock tokens in `SharedPreferences` to survive login redirects, app backgrounding, and active-lock resumption from Home.
- **Server-Synchronized Timers:** Computes skew from HTTP `Date` headers via `ServerClock` so 10-minute seat locks (`< 2 min` warning state) and Stripe checkout expiry countdowns remain accurate regardless of device clock drift.
- **In-App Stripe Checkout & Deep Links:** Launches Stripe Checkout in an embedded `WebView` (`StripeCheckoutWebViewScreen`) with custom `safarline://checkout/return` deep-link interception and 2-second/60-second progressive polling verification.
- **QR Boarding Passes & PDF Export:** Renders `qr_flutter` / `qr_data_uri` passes with maximum screen brightness (`screen_brightness`) when viewing tickets, offline pass caching, cancelled-seat overlays, and authenticated PDF download + native share sheet export.
- **Bilingual & Theme-Adaptive UI:** Full English (`en`, LTR) and Urdu (`ur`, RTL) localization using directional padding/alignment while intentionally preserving physical left-to-right coach seat map orientation, alongside Light, Dark, and System themes.

---

## Tech Stack & Dependencies

Defined in [`pubspec.yaml`](pubspec.yaml) (Dart SDK `^3.12.2`):

| Category | Package | Version | Purpose |
|---|---|---|---|
| **State Management** | `flutter_riverpod` | `^3.5.0` | `Notifier`, `AsyncNotifier`, `StreamProvider`, and scoped dependency injection |
| **Networking** | `dio` | `^5.11.1` | REST HTTP client, interceptor pipeline, and binary PDF downloads |
| **Navigation** | `go_router` | `^18.1.4` | Declarative routing, 4-tab `StatefulShellRoute.indexedStack`, deep links, auth guards |
| **Secure Storage** | `flutter_secure_storage` | `^11.2.0` | Encrypted storage for JWT `access` / `refresh` tokens and serialized user session |
| **Local Persistence** | `shared_preferences` | `^2.5.6` | Locale, theme, onboarding flag, cached config/routes/bookings/tickets, recent locations, wizard lock snapshot |
| **UI & Typography** | `google_fonts` | `^8.2.1` | `Plus Jakarta Sans` UI text theme and tabular `JetBrains Mono` for PNRs, fares, and timers |
| **Localization & Dates** | `flutter_localizations`, `intl` | `^0.20.2` | English (`en`) and Urdu (`ur` RTL) delegates and formatting |
| **Value Equality** | `equatable` | `^3.0.0` | Immutable entity, model, query, and state value comparison |
| **Payments WebView** | `webview_flutter` | `^4.14.1` | Embedded Stripe Checkout page with redirect interception |
| **QR & PDF Export** | `qr_flutter`, `path_provider`, `share_plus` | `^4.1.0`, `^2.1.6`, `^13.3.1` | QR rendering, temp PDF storage, and native share/viewer handoff |
| **Device & Utility** | `connectivity_plus`, `package_info_plus`, `url_launcher`, `screen_brightness` | `^7.3.2`, `^10.2.2`, `^6.3.3`, `^2.1.12` | Online/offline detection, semantic app version check, external calls/email/maps, ticket QR brightness boost |
| **Linting & Testing** | `flutter_lints`, `flutter_test` | `^6.0.0` | Static analysis (`analysis_options.yaml`) and unit/widget regression testing |

---

## Architecture & Project Structure

```text
bus_app/
├── android/                         # Android app config, manifest deep links (safarline://checkout/return), Gradle
├── ios/                             # iOS Runner config & CFBundleURLSchemes (safarline)
├── lib/
│   ├── main.dart                    # Initializes SharedPreferences & ProviderScope bootstrap
│   ├── app.dart                     # SafarLineApp: theme, l10n, router, OfflineBanner, D-01 session-expired listener
│   ├── core/                        # Shared infrastructure, design tokens, networking, router, storage, widgets
│   │   ├── config/                  # AppConfig entity & semantic version / gateway rules
│   │   ├── constants/               # ApiEndpoints (/api/...) & AppConstants (regexes, timeouts, keys, schemes)
│   │   ├── error/                   # Result<T>, AppException, Failure hierarchy & ErrorMessageMapper
│   │   ├── l10n/                    # AppLocalizations + strings_en.dart / strings_ur.dart
│   │   ├── network/                 # DioClient, AuthInterceptor, ApiEnvelopeInterceptor, RetryInterceptor, ServerClock, Connectivity
│   │   ├── router/                  # AppRoutes & AppRouter (GoRouter + redirect + shell branches)
│   │   ├── storage/                 # TokenStorage & PreferencesService
│   │   ├── theme/                   # AppColors, AppTypography, SafarThemeExtension, AppTheme
│   │   ├── utils/                   # CnicMasker, CurrencyFormatter, DateTimeUtils (UTC+5), PhoneNormalizer, Validators
│   │   └── widgets/                 # PrimaryButton, SafarAppBar, SafarBottomNavShell, StatusBadge, OfflineBanner, LockCountdownBanner, AppDialogs, etc.
│   └── features/
│       ├── bootstrap/               # Module 1: Splash, Onboarding, Forced Update / Maintenance
│       ├── auth/                    # Module 2: Login, Register, OTP Verify, Password Reset, Session Management
│       ├── search/                  # Module 3: Home, Location Picker, Trip Search Results, Filters & Sort
│       ├── routes/                  # Module 3: Routes Directory, Route Stops Sheet, Terminal Directory
│       ├── booking_wizard/          # Module 4: Seat Map Selection, 10-min Lock, Passenger Details, Coupons, Create Booking
│       ├── payment/                 # Module 5: Payment Summary, In-App Stripe WebView, Checkout Return Verification & Receipts
│       ├── tickets/                 # Modules 5 & 6: QR Boarding Passes, Offline Ticket Cache, PDF Export, Screen Brightness
│       ├── bookings/                # Module 6: My Bookings Tabs, PNR Lookup, Booking Detail
│       ├── cancellations/           # Module 6: Refund Estimator, Whole-Booking / Per-Seat Cancel, Refund History
│       ├── profile/                 # Module 7: Passenger Profile, Edit Profile, Saved Passengers CRUD
│       └── more/                    # Module 7: More Menu, Settings (EN/UR, Theme), FAQ, Contact Support, Terms & Policies
└── test/                            # 12 unit, repository, widget, and Module 8 QA regression test suites (73 tests)
```

Every feature inside `lib/features/<feature>/` follows the three-layer Clean Architecture layout:
- `domain/` — pure Dart `entities/`, abstract `repositories/`, and `usecases/`
- `data/` — `datasources/` (remote Dio calls + local `SharedPreferences` caches), defensive `models/` (`fromJson`/`toJson`), and `repositories/` implementations returning `Result<T>`
- `presentation/` — Riverpod `providers/`, `screens/`, and reusable feature `widgets/`

---

## Core Layer Infrastructure

### Networking Pipeline (`lib/core/network/`)
All API traffic passes through a single configured `Dio` instance (`dioProvider`) paired with a separate `refreshDio` instance (to avoid interceptor recursion during token refresh):

1. **`AuthInterceptor`:** Injects `Authorization: Bearer <access>` on all protected routes (skipping `ApiEndpoints.publicAuthEndpoints`). On `401 Unauthorized`, executes a single-flight `POST /api/auth/refresh/` shared across concurrent failing requests. If refresh fails, clears stored tokens and triggers `sessionExpiredControllerProvider` (`D-01` blocking dialog redirecting to Login with `returnTo`).
2. **`RetryInterceptor`:** Retries idempotent `GET` requests only (up to `AppConstants.maxGetRetries = 2`) with exponential backoff on transient timeouts/connection errors.
3. **`ApiLoggerInterceptor`:** Structured debug-mode logging of HTTP requests and responses.
4. **`ApiEnvelopeInterceptor`:**
   - Synchronizes `ServerClock` from the HTTP response `Date` header so server-synced timers reflect backend UTC time.
   - Unwraps `{ "success": true, "message": "...", "data": ... }` transparently.
   - Maps `{ "success": false, "error": { "code": ..., "message": ..., "details": ... } }` and HTTP errors into typed `AppException` / `Failure` subclasses, preventing raw HTML/stack leaks on malformed 400/500 responses.

### Storage Separation (`lib/core/storage/`)
- **`TokenStorage` (`FlutterSecureStorage`):** Strictly holds JWT `access` token, `refresh` token, and encrypted user JSON snapshot.
- **`PreferencesService` (`SharedPreferences`):** Stores locale (`en`/`ur`), theme mode (`system`/`light`/`dark`), onboarding status, cached `AppConfig`, recent location queries (max 5), offline popular routes, offline booking list/detail snapshots, offline tickets per PNR, and persistent booking wizard state/lock tokens.

### Design System & Localization (`lib/core/theme/`, `lib/core/l10n/`)
- **Palette (`AppColors`):** Deep Teal primary (`#0E7166` light / `#1FA391` dark), Slate backgrounds (`#F8FAFC` light / `#0B101B` dark), semantic status colors, Emerald open seats (`#10B981`), Indigo selected seats (`#4F46E5`), and Fuchsia ladies-only seats (`#D946EF`).
- **Typography (`AppTypography`):** `Plus Jakarta Sans` across Material 3 headings/body styles paired with `JetBrains Mono` (`FontFeature.tabularFigures()`) for PNR codes, seat labels, PKR fares, timestamps (`UTC+5` Asia/Karachi via `DateTimeUtils`), and live timers.
- **Global Shared Widgets (`lib/core/widgets/`):** `PrimaryButton` (`GC-09`), `SafarAppBar`, `SafarBottomNavShell` (4-tab navigation with 2-second double-back exit guard), `StatusBadge` (`GC-03`), `LockCountdownBanner` (`GC-04`), `OfflineBanner`, `SkeletonLoader`, `ErrorView`, `AppSnackbar`, and global `AppDialogs` (`D-01`–`D-10`).

---

## Detailed Module Breakdown (Modules 1–8)

### Module 1 — Core Infrastructure, Design System & App Bootstrap
- **Purpose:** Initializes environment configuration, themes, localization, networking, storage, routing shell, and app startup gates before entering the main tab experience.
- **How It Works:**
  - `SplashScreen` (`SCR-001`) invokes `BootstrapController` (`InitializeAppUseCase`).
  - Fetches `GET /api/app-config/` with cached/default `AppConfig` fallback (`min_supported_app_version`, `max_seats_per_booking`, `seat_lock_duration_minutes`, `tax_rate_percentage`, `service_fee_fixed`, `cnic_required`, `supported_payment_gateways`, `currency`, `maintenance_mode`).
  - Checks `maintenance_mode` and performs semantic `major.minor.patch` comparison against `package_info_plus` app version (`SCR-003`).
  - Performs a silent token check/refresh (`POST /api/auth/refresh/`) when a refresh token exists, populating `hasInitialSessionProvider` for `AuthSessionNotifier`.
  - Routes cleanly to `OnboardingScreen` (`SCR-002`, 3 swipeable RTL-aware slides on first run), `UpdateRequiredScreen` (`SCR-003`, update store launch or maintenance retry), or `HomeScreen` (`SCR-020`).

### Module 2 — Authentication & Session Management
- **Purpose:** Manages passenger authentication (`PASSENGER` role strictly enforced per `CD-03`), account verification, password recovery, and session return-to flows (`CD-04`).
- **How It Works:**
  - **`AuthSessionNotifier` (`authSessionProvider`):** Hydrates persisted user state from `TokenStorage`, flips between `Guest` and `Customer` state, updates user profile fields in memory (`updateUserSummary`), handles forced session expiration (`forceClearLocalSession`), and exposes `LoginRouteArgs` (`returnTo` + `seatHoldPrompt`).
  - **`LoginScreen` (`SCR-010`):** Authenticates via phone/email + password (`POST /api/auth/login/`). Rejects staff/non-customer accounts (`NON_CUSTOMER_ROLE`), handles 15-minute lockouts on failed attempts, and surfaces `D-02` to jump unverified accounts directly into OTP verification.
  - **`RegisterScreen` (`SCR-011`):** Creates passenger accounts (`role: "PASSENGER"`), normalizes Pakistani mobile numbers (`03XX` -> `+923XX` via `PhoneNormalizer`), validates password complexity (`min 8`, letter + digit) and Terms consent.
  - **`VerifyOtpScreen` (`SCR-012`):** 6-digit OTP box widget (`OtpPinInput`) with auto-advance and clipboard paste, 5-minute validity countdown, `POST /api/auth/resend-otp/` with backend cooldown tracking, and `D-03` leave-verification warning.
  - **`ForgotPasswordRequestScreen` (`SCR-013`) & `ForgotPasswordResetScreen` (`SCR-014`):** Sends reset OTP (`POST /api/auth/password-reset-request/`) and resets password with 60s resend timer (`POST /api/auth/password-reset-confirm/`).
  - **Logout (`D-08`):** Calls `POST /api/auth/logout/` and unconditionally clears local secure tokens regardless of network errors.

### Module 3 — Home, Search, Routes & Terminals
- **Purpose:** Enables trip discovery across Pakistani cities/terminals, filterable trip search, and route/terminal browsing without requiring login (`CD-02`).
- **How It Works:**
  - **`HomeScreen` (`SCR-020`):** Shows brand header with user initials / guest Login button, an `ActiveLockResumeBanner` when authenticated passengers hold an unexpired seat lock (`GET /api/bookings/active-lock/`), `From` ↔ `To` location pickers with instant swap, optional departure date (`0..180` days), optional bus class picker (`BusClassSheet`), popular corridors (`GET /api/search/popular/`) rendered with distance/duration (`PopularRouteCard`), trust highlights, and pull-to-refresh.
  - **`LocationPickerScreen` (`SCR-021`):** Combines recent searches (up to 5 stored locally) and city-grouped terminals (`GET /api/routes/terminals/`) with `300ms` debounced search and city-wide selection support.
  - **`SearchResultsScreen` (`SCR-022`) & `FiltersBottomSheet` (`SCR-023`):** Queries `GET /api/search/trips/` with sorting (`departure_asc`, `departure_desc`, `fare_asc`, `fare_desc`, `duration_asc`), bus-type filters, departure time-of-day windows (Morning/Afternoon/Night), max price slider, infinite scroll pagination, and distinct loading-vs-empty states (`TripCard` displaying `PKR` fares, coach amenities, and remaining/sold-out availability).
  - **`RoutesScreen` (`SCR-060` Routes & `SCR-061` Terminals):** Tabbed directory showing all active routes (`GET /api/routes/`), interactive route stop timeline sheet (`GET /api/routes/{id}/` via `RouteStopsSheet`) with direct `"Search trips"` handoff, and searchable/city-filterable terminal cards opening native maps (`url_launcher`).

### Module 4 — Booking Wizard (Seat Selection, Locking & Passenger Details)
- **Purpose:** Powers Steps 1 and 2 of booking — live coach seat selection with women-safety enforcement, 10-minute server locking, coupon discounts, and booking creation.
- **How It Works:**
  - **`SeatSelectionScreen` (`SCR-030`, Step 1 of 3):**
    - Fetches segment seat map (`GET /api/search/trips/{trip_id}/seat-map/`), refreshes every `30s` in foreground, and supports upper/lower multi-deck switching.
    - **`CoachSeatMap`:** Renders physical cabin layout (`Front Entrance`, `Driver`, aisle spacing supporting `2+2`, `2+1`, and `1+1` sleeper configs) with 5 distinct visual seat states (Available, Selected, Ladies-Only/Female-Adjacent, Booked, Blocked).
    - Enforces `Male` / `Female` / `Other` gender selection rules locally (`isSelectableFor`, pruning incompatible selections with toast notification on gender toggle) and handles server `400` / `409` conflicts gracefully by refreshing the map.
    - Enforces `AppConfig.maxSeatsPerBooking` (`6` default). For guests tapping `Hold Seats`, persists wizard state in `BookingWizardNotifier` and pushes Login (`LoginRouteArgs(seatHoldPrompt: true, returnTo: AppRoutes.seatSelection)`) so seat selections survive sign-in.
    - On `POST /api/bookings/lock-seats/`, stores `lock_token`, `locked_until`, and locked seat prices before pushing Step 2.
  - **`PassengerDetailsScreen` (`SCR-031`, Step 2 of 3):**
    - Displays `LockCountdownBanner` synced with `ServerClock`, warns under `2 min`, handles `D-05` expiration cleanly, and intercepts back press with `D-04` (`POST /api/bookings/unlock-seats/`).
    - Pre-fills primary contact info from authenticated profile, creates per-seat passenger cards (locking gender to `FEMALE` when required by seat rules and validating CNIC/Passport when `AppConfig.cnicRequired` is true).
    - **`SavedPassengerPickerSheet`:** One-tap fills companion details from `GET /api/accounts/saved-passengers/`.
    - Validates promo coupons (`POST /api/promotions/validate-coupon/`), displays itemized fare/discount/tax/service-fee breakdown, and creates the `PENDING` booking via `POST /api/bookings/create/`.

### Module 5 — Payment Checkout, Verification & Ticket Issuance
- **Purpose:** Completes Step 3 — hosted Stripe payment, sandbox testing support, return verification, receipt display, and e-ticket generation.
- **How It Works:**
  - **`PaymentScreen` (`SCR-032`, Step 3 of 3):** Displays copyable PNR chip, trip summary, fare breakdown, `expires_at` countdown, Stripe-only payment method (`CD-01`), `"Pay with Stripe"` (`POST /api/payments/initiate/`), debug-only `"Pay (sandbox)"` (`POST /api/payments/confirm-mock/`), and `D-06` back-navigation dialog (keep pending or cancel via `POST /api/cancellations/cancel-booking/`).
  - **`StripeCheckoutWebViewScreen` (`SCR-033`):** Loads Stripe's `checkout_url` inside an embedded `WebViewController`, tracks loading progress, handles network failures cleanly, and intercepts `safarline://checkout/return?...` redirects to return status/PNR back to the verification flow without leaving the app.
  - **`CheckoutReturnScreen` (`SCR-034`):** Calls `POST /api/payments/verify-stripe-session/` (when `session_id` is present) and polls `GET /api/bookings/{pnr}/` every `2s` up to `60s` (tracking both virtual elapsed time and wall clock) through `Verifying`, `Confirmed`, `Failed` (retry payment), `Still Pending` (manual check / View My Booking), and `Expired` states. Once confirmed, fetches `GET /api/payments/booking/{pnr}/` + `GET /api/payments/receipt/{receipt_number}/` and `GET /api/tickets/booking/{pnr}/`.
  - **`TicketQrCard` & `DevicePdfPassExporter`:** Renders high-contrast boarding passes using `qr_data_uri` with automatic `qr_flutter` generation from `qr_token`, and downloads authenticated PDF bytes (`GET /api/tickets/{ticket_number}/pdf/`) to temp storage for `SharePlus` sharing/viewing.

### Module 6 — My Bookings, PNR Lookup, QR Tickets & Cancellations
- **Purpose:** Full post-booking lifecycle management — history filtering, direct PNR search, boarding pass presentation, seat/booking cancellation, and refund tracking.
- **How It Works:**
  - **`MyBookingsScreen` (`SCR-040`):** Shows guest prompt (`CD-02`) when unauthenticated or tabbed booking lists (`All`, `Upcoming`, `Past`, `Pending`, `Cancelled`) via `GET /api/bookings/` with infinite pagination, pull-to-refresh, offline cached copy banner, and shortcut to PNR Lookup.
  - **`PnrLookupScreen` (`SCR-046`):** Auto-uppercases and validates 6–10 char PNRs (`Validators`), queries `GET /api/bookings/{pnr}/`, and enforces customer ownership (`CD-05`) without leaking non-owned PNR existence.
  - **`BookingDetailScreen` (`SCR-041`):** Presents trip timeline, per-seat status badges, passenger CNIC masking (`CnicMasker`), fare & refund summaries, cached offline fallback, and context-aware action buttons (`Pay now`, `View tickets`, `Download PDF Pass`, `Cancel booking`, `Cancel seats`, `Refund details`, `Search again`).
  - **`TicketsScreen` (`SCR-042`):** Horizontal `PageView` across all seats on a booking with page indicators, offline QR fallback, crimson `"Cancelled"` overlay masking revoked QR codes on cancelled seats, and `QrScreenBrightnessController` boosting brightness to `1.0` while active and restoring on exit.
  - **`CancelBookingScreen` (`SCR-043`) & `CancelSeatsScreen` (`SCR-044`):** Live refund calculation (`POST /api/cancellations/estimate/`) showing policy tier, fare/tax refunded, cancellation fee, non-refundable service fee, and `0%` / `PKR 0` non-refundable warning banner (`TC-23`). Selecting all active seats in `SCR-044` routes through full-booking cancellation cleanly. Executing confirmation in `D-07` triggers `POST /api/cancellations/cancel-booking/` or `/cancel-seats/`.
  - **`RefundHistoryScreen` (`SCR-045`):** Lists refund records, status badges, timestamps, and transaction references via `GET /api/cancellations/refunds/{pnr}/`.

### Module 7 — Profile, Saved Passengers, Settings & Help (`More`)
- **Purpose:** Account management, saved travel companions, instant bilingual/theme customization, and passenger support resources.
- **How It Works:**
  - **`ProfileScreen` (`SCR-050`):** Fetches `GET /api/accounts/profile/`, renders avatar initials, phone/email merged reactively from `AuthSessionState`, gender, DOB, masked CNIC, emergency contact, quick links to Saved Passengers & Settings, and `D-08` Log out.
  - **`EditProfileScreen` (`SCR-051`):** Updates name, gender, DOB, CNIC, and emergency contact via `PATCH /api/accounts/profile/` (with automatic `PUT` fallback on HTTP `405`), pushes changes immediately back to `AuthSessionNotifier.updateUserSummary`, and guards unsaved edits with `D-09` discard confirmation.
  - **`SavedPassengersScreen` (`SCR-052`) & `EditSavedPassengerScreen` (`SCR-053`):** Full CRUD (`GET/POST/PATCH/DELETE /api/accounts/saved-passengers/...`) with offline cached read fallback, swipe-to-delete + menu delete guarded by `D-10`, and `GenderSelectorChips`.
  - **`MoreScreen` (`SCR-070`):** Account summary card for signed-in users, guest Login/Register CTAs, quick navigation to Saved Passengers, Settings, FAQ, Contact Support, Terms & Refund Policy, and app version footer.
  - **`SettingsScreen` (`SCR-054`):** Instant `SegmentedButton` toggles for **Language** (`English` LTR ↔ `اردو` RTL) and **Theme** (`System` / `Light` / `Dark`), persisted in `PreferencesService`, plus app About/version info.
  - **`FaqScreen` (`SCR-071`), `ContactSupportScreen` (`SCR-072`), `TermsPolicyScreen` (`SCR-073`):** Expandable bilingual FAQ accordion, one-tap phone dialer (`+92-51-111-723-270`) and email (`support@safarline.pk`) launchers, and booking terms + live cancellation refund policy tiers (`GET /api/cancellations/policies/`).

### Module 8 — Cross-Cutting Polish, RTL Audit & QA Regression Suite
- **Purpose:** End-to-end hardening across connectivity, navigation, RTL layout correctness, and Section 19 (`TC-01`–`TC-33`) regression coverage.
- **How It Works:**
  - **RTL Seat Map Guard (`TC-28`):** Locks [`CoachSeatMap`](lib/features/booking_wizard/presentation/widgets/coach_seat_map.dart) (cabin front badges + seat columns) inside `Directionality(textDirection: TextDirection.ltr)` so Urdu RTL mirrors text/navigation/forms without inverting physical bus seat columns (`1A < 1B < 1D` and `Front Entrance` left of `Driver`).
  - **Root Exit Guard (`Section 4`):** Configures `SafarBottomNavShell` with `PopScope(canPop: false)` requiring a second back press within `2s` to exit (`SystemNavigator.pop()`).
  - **Reconnect Auto-Refresh (`TC-27`):** `PopularRoutesNotifier`, `ActiveLockNotifier`, `RoutesListNotifier`, and `MyBookingsNotifier` subscribe to `isOnlineProvider` (`false -> true` transitions) to automatically refresh stale lists/holds when connectivity returns.
  - **QA Regression Tests:** Verified via [`test/qa_regression_test.dart`](test/qa_regression_test.dart).

---

## Screen & Route Map

All routes are declared in [`AppRoutes`](lib/core/router/app_routes.dart) and wired in [`AppRouter`](lib/core/router/app_router.dart):

| Screen ID | Screen Class | Route Path | Auth Required |
|---|---|---|---|
| `SCR-001` | `SplashScreen` | `/splash` | No |
| `SCR-002` | `OnboardingScreen` | `/onboarding` | No |
| `SCR-003` | `UpdateRequiredScreen` | `/update-required`, `/maintenance` | No |
| `SCR-010` | `LoginScreen` | `/login` | Guest-only |
| `SCR-011` | `RegisterScreen` | `/register` | Guest-only |
| `SCR-012` | `VerifyOtpScreen` | `/verify-otp` | No |
| `SCR-013` | `ForgotPasswordRequestScreen` | `/forgot-password` | Guest-only |
| `SCR-014` | `ForgotPasswordResetScreen` | `/forgot-password/reset` | Guest-only |
| `SCR-020` | `HomeScreen` | `/` (Tab 1) | No |
| `SCR-021` | `LocationPickerScreen` | `/search/location` | No |
| `SCR-022` / `023` | `SearchResultsScreen` + `FiltersBottomSheet` | `/search/results` | No |
| `SCR-060` / `061` | `RoutesScreen` (Routes & Terminals tabs) | `/routes` (Tab 2) | No |
| `SCR-030` | `SeatSelectionScreen` | `/booking/seats` | Browse Yes / Hold Gated |
| `SCR-031` | `PassengerDetailsScreen` | `/booking/passengers` | Yes |
| `SCR-032` | `PaymentScreen` | `/booking/payment` | Yes |
| `SCR-033` | `StripeCheckoutWebViewScreen` | `/booking/payment/checkout` | Yes |
| `SCR-034` | `CheckoutReturnScreen` | `/checkout/return` (deep link) | Yes |
| `SCR-040` | `MyBookingsScreen` | `/bookings` (Tab 3) | Prompt if Guest |
| `SCR-046` | `PnrLookupScreen` | `/bookings/lookup` | Yes |
| `SCR-041` | `BookingDetailScreen` | `/bookings/:pnr` | Yes |
| `SCR-042` | `TicketsScreen` | `/bookings/:pnr/tickets` | Yes |
| `SCR-043` | `CancelBookingScreen` | `/bookings/:pnr/cancel` | Yes |
| `SCR-044` | `CancelSeatsScreen` | `/bookings/:pnr/cancel-seats` | Yes |
| `SCR-045` | `RefundHistoryScreen` | `/bookings/:pnr/refunds` | Yes |
| `SCR-050` | `ProfileScreen` | `/profile` | Yes |
| `SCR-051` | `EditProfileScreen` | `/profile/edit` | Yes |
| `SCR-052` | `SavedPassengersScreen` | `/saved-passengers` | Yes |
| `SCR-053` | `EditSavedPassengerScreen` | `/saved-passengers/edit` | Yes |
| `SCR-070` | `MoreScreen` | `/more` (Tab 4) | No |
| `SCR-054` | `SettingsScreen` | `/settings` | No |
| `SCR-071` | `FaqScreen` | `/more/faq` | No |
| `SCR-072` | `ContactSupportScreen` | `/more/contact` | No |
| `SCR-073` | `TermsPolicyScreen` | `/more/terms` | No |

---

## Backend API Integration

All backend paths are centralized in [`ApiEndpoints`](lib/core/constants/api_endpoints.dart):

| Domain | Endpoints |
|---|---|
| **Bootstrap** | `GET /api/app-config/` |
| **Auth** | `POST /api/auth/register/`, `POST /api/auth/verify-otp/`, `POST /api/auth/resend-otp/`, `POST /api/auth/login/`, `POST /api/auth/refresh/`, `POST /api/auth/logout/`, `POST /api/auth/password-reset-request/`, `POST /api/auth/password-reset-confirm/` |
| **Profile & Companions** | `GET/PATCH/PUT /api/accounts/profile/`, `POST /api/accounts/delete-account/`, `GET/POST /api/accounts/saved-passengers/`, `PATCH/DELETE /api/accounts/saved-passengers/{id}/` |
| **Routes & Search** | `GET /api/routes/terminals/`, `GET /api/routes/`, `GET /api/routes/{id}/`, `GET /api/search/popular/`, `GET /api/search/trips/`, `GET /api/search/trips/{tripId}/seat-map/` |
| **Seat Locks & Bookings** | `GET /api/bookings/`, `GET /api/bookings/{pnr}/`, `GET /api/bookings/active-lock/`, `POST /api/bookings/lock-seats/`, `POST /api/bookings/unlock-seats/`, `POST /api/bookings/create/` |
| **Promotions** | `POST /api/promotions/validate-coupon/` |
| **Payments & Tickets** | `POST /api/payments/initiate/`, `POST /api/payments/verify-stripe-session/`, `POST /api/payments/confirm-mock/`, `GET /api/payments/booking/{pnr}/`, `GET /api/payments/receipt/{receiptNumber}/`, `GET /api/tickets/booking/{pnr}/`, `GET /api/tickets/{ticketNumber}/pdf/` |
| **Cancellations** | `GET /api/cancellations/policies/`, `POST /api/cancellations/estimate/`, `POST /api/cancellations/cancel-booking/`, `POST /api/cancellations/cancel-seats/`, `GET /api/cancellations/refunds/{pnr}/` |

---

## Getting Started & Configuration

### Prerequisites
- Flutter SDK compatible with Dart `^3.12.2`
- Android Studio / Xcode / connected device or emulator
- Running SafarLine Django REST backend server (default local port `8000`)

### Install Dependencies
```bash
flutter pub get
```

### Configure Backend Base URL
By default (`ApiEndpoints.baseUrl`):
- **Android Emulator:** `http://10.0.2.2:8000`
- **iOS Simulator / Desktop / Web:** `http://127.0.0.1:8000`

Override at run or build time using `--dart-define`:
```bash
# Physical device on local Wi-Fi or staging/production API
flutter run --dart-define=BASE_URL=https://api.safarline.pk
```

### Build Release Artifacts
```bash
flutter build apk --release --dart-define=BASE_URL=https://api.safarline.pk
flutter build ios --release --dart-define=BASE_URL=https://api.safarline.pk
```

---

## Deep Linking & Platform Setup

Checkout redirects use the custom URL scheme `safarline://checkout/return` (`AppConstants.checkoutSuccessUrl` / `checkoutCancelUrl`) and are normalized inside `GoRouter.redirect`:

- **Android** ([`AndroidManifest.xml`](android/app/src/main/AndroidManifest.xml)):
  - `flutter_deeplinking_enabled = true`
  - Intent filter for `android:scheme="safarline"`, `android:host="checkout"`, `android:pathPrefix="/return"`
  - `INTERNET` permission and `<queries>` entries for `http`/`https` links
- **iOS** ([`Info.plist`](ios/Runner/Info.plist)):
  - `CFBundleURLTypes` entry registering `CFBundleURLSchemes: ["safarline"]`

---

## Testing & Verification

### Commands
```bash
# Static analysis
dart analyze

# Full automated test suite
flutter test --no-pub -r expanded
```

### Test Suites (`test/`)
- [`test/core/network_interceptors_test.dart`](test/core/network_interceptors_test.dart) — Envelope unwrapping, HTTP `Date` `ServerClock` sync, `409 ConflictException`, malformed HTML safety
- [`test/core/utils_test.dart`](test/core/utils_test.dart) — PKR currency formatting, `+92` phone normalization, CNIC masking, `Asia/Karachi` UTC+5 conversions, MM:SS timers, field validators, `AppConfig` semantic version comparison, `ApiEndpoints`
- [`test/features/bootstrap/bootstrap_repository_test.dart`](test/features/bootstrap/bootstrap_repository_test.dart) — Bootstrap config loading, cached fallback, forced update & maintenance routing
- [`test/features/auth/auth_repository_test.dart`](test/features/auth/auth_repository_test.dart) — Dual token payload parsing, customer-only role guard (`CD-03`), unverified login block, logout cleanup, OTP resend cooldown, session restoration
- [`test/features/auth/auth_screens_test.dart`](test/features/auth/auth_screens_test.dart) — Login seat-hold banner, `D-02` unverified modal, registration, OTP verification & password reset flows
- [`test/features/search/search_and_routes_test.dart`](test/features/search/search_and_routes_test.dart) — Home validation, Location Picker debounce/recents, paginated Search Results, Filters & Sort, Routes & Terminals
- [`test/features/booking_wizard/booking_wizard_test.dart`](test/features/booking_wizard/booking_wizard_test.dart) — Women-safety gender guards, guest Login Gate selection persistence, seat locking, saved companion picker, promo code validation, booking creation
- [`test/features/payment/payment_and_tickets_test.dart`](test/features/payment/payment_and_tickets_test.dart) — Stripe-only `SCR-032`, in-app WebView checkout `SCR-033`, `SCR-034` confirmation polling & unpaid retry, `D-06` cancel dialog, QR tickets & PDF pass export
- [`test/features/bookings/module6_bookings_cancellations_test.dart`](test/features/bookings/module6_bookings_cancellations_test.dart) — `MyBookings` tabs, `PnrLookup` ownership, `BookingDetail`, `Tickets` QR pager + brightness boost + cancelled mask, `CancelBooking`, `CancelSeats`, `RefundHistory`
- [`test/features/profile/module7_profile_more_test.dart`](test/features/profile/module7_profile_more_test.dart) — Guest `MoreScreen` visibility, `SettingsScreen` instant Urdu RTL & Theme switching, `Profile` / `EditProfile` / `SavedPassengers` CRUD & discard/delete dialogs
- [`test/widget_test.dart`](test/widget_test.dart) — End-to-end Splash error recovery, Onboarding -> Home transition, Urdu RTL layout checks
- [`test/qa_regression_test.dart`](test/qa_regression_test.dart) — Cross-cutting QA checks (`TC-28` RTL coach map physical LTR geometry, Section 4 root double-back exit, `TC-27` offline-to-online auto-refresh, `TC-23` `<6h` non-refundable warning)

**Latest Verified Run:** `dart analyze` (`No issues found!`) and `flutter test --no-pub -r expanded` (`73 / 73` tests passing).
