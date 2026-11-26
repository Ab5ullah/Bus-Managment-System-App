# SafarLine Passenger App — Functional & UI Specification

| | |
|---|---|
| **Document status** | Draft v0.2 — updated with confirmed decisions: Stripe only, login required to book, customers only |
| **Date** | 26 November 2026 |
| **Product** | SafarLine (BUSMS) — Passenger Mobile App |
| **Platform** | Flutter (Android first, iOS), English (LTR) and Urdu (RTL) |
| **Backend** | Django 5 + DRF REST API, JWT auth, standard JSON envelope |
| **Scope** | Passenger journeys: launch, register, verify OTP, log in, search, select seats, hold, pass details, pay, tickets, bookings, cancel/refund, profile, saved passengers, settings, help |
| **Out of scope** | Conductor app, counter-agent app, admin/operator dashboard (Modules 11–13 admin endpoints appear in the Postman collection but are not passenger features). **No staff, agent, conductor, operator or admin accounts or screens exist in this app.** |

---

## Document Conventions

**Source tags** used throughout:

| Tag | Meaning |
|---|---|
| `[BP]` | Stated in the *SafarLine Website Design & Flutter Passenger App Blueprint* |
| `[PM]` | Stated in the Postman collection (Modules 0–13) |
| `[PLAN]` | From the backend implementation plan and earlier agreed decisions (e.g. 5 failed logins → 15-minute lock) |
| `[INF]` | Inferred from the above; behaviour is logical but not explicitly specified |
| `[PROP]` | Proposed UI copy or behaviour written for this spec; not yet approved |

**Placeholders:** `TBD` = to be decided, `Not Specified` = no source defines it, `Needs Confirmation` = sources conflict or the behaviour is inferred.

**Exact text rule:** UI strings that come from a source are quoted verbatim. All other strings are tagged `[PROP]` and are *proposed copy only*. Every user-facing string must be localised (English + Urdu); the app should display its own localised string chosen by the backend error `code`, and use the backend `message` only as a fallback.

**Money & time conventions** `[BP][PLAN]`: currency is PKR, shown as `PKR 2,500` (thousands separators, no decimals unless non-zero paise, tabular figures). Times are stored in UTC and displayed in `Asia/Karachi` (UTC+5). Countdowns use server-provided `locked_until`, not the device clock alone.

---

## 0. Confirmed Decisions & Open Items (Read First)

### 0.1 Confirmed product decisions (v0.2)

| ID | Decision | Effect on this spec |
|---|---|---|
| CD-01 | **Stripe is the only payment method** in v1. No wallets, local gateways or cash in the app. | Payment screen shows a single method, `Pay with Stripe`. `supported_payment_gateways` is only checked to confirm Stripe is enabled. |
| CD-02 | **Guests can browse; login is required before booking.** Guests may use Home, search, results, seat-map viewing, routes, terminals and help. Holding seats and everything after it (booking, payment, tickets, My Bookings, PNR lookup, cancellation, refunds) requires a logged-in customer. | Gate sits at `Hold Seats (10 min)`. Guest booking paths, guest PNR lookup and guest cancellation are removed. |
| CD-03 | **Customers only.** The app serves customers who book tickets. There are no staff or admin users. | Non-customer roles are rejected at login. Registration always creates a customer. Staff screens are out of scope. |
| CD-04 | **Login gate point** = tapping `Hold Seats (10 min)` after selecting seats `[PROP]`. | After login/registration the user returns to the seat map with their selection restored. Needs Confirmation if you would rather gate earlier (for example at `Select Seats`). |
| CD-05 | **Backend implications** (changes needed in the API) | Require authentication on lock-seats, unlock-seats, active-lock, validate-coupon, create booking, initiate/verify payment, booking detail, tickets, receipts, estimate, cancel and refunds. Enforce **ownership** (a PNR alone grants no access). Force role to customer on registration regardless of the `role` field. Seat locks belong to the user, not an anonymous session. Several `[PM]` requests currently show no Authorization header. |

### 0.2 Open items & source discrepancies

These must be resolved before build. Each is referenced later as `O-xx`.

| ID | Topic | What the sources say | Decision needed |
|---|---|---|---|
| O-01 | **Payment gateway** | `[BP]`/`[PM]` use Stripe; the earlier Pakistan plan listed local gateways. | **Resolved (CD-01): Stripe only for v1.** Confirm your Stripe account can be opened and settle for a Pakistan-based business; if not, this decision must be revisited. |
| O-02 | **Payment initiate payload** | `[BP]`: `pnr, payment_method, success_url, cancel_url`. `[PM]`: `pnr, method, gateway_name, checkout_mode, return_url`. | Confirm field names. |
| O-03 | **Checkout mode** | `[BP]`: hosted `checkout_url` opened in browser. `[PM]`: `checkout_mode: "payment_intent"` returning `client_secret` + `publishable_key` for a native payment sheet. | Which mode does the app use? This spec describes **Variant A (hosted URL)** as default and **Variant B (native sheet)** as alternative. |
| O-04 | **Login response shape** | `[BP]`: `{access, refresh, user}`. `[PM]`: `data.tokens.access`, `data.tokens.refresh`, `data.user`. | Confirm. Spec follows `[PM]`. |
| O-05 | **Seat-map field names** | `[BP]`: `id, fare, is_available, occupied_gender, female_adjacent_restricted, allowed_genders`. `[PM]`: `seat_id, price, status`, no gender fields. | Confirm final DTO. Spec follows `[BP]`. |
| O-06 | **Lock response** | `[BP]`: `lock_token, locked_until, expires_in_seconds, locked_seats[]`. `[PM]`: `lock_token, locked_until, seat_ids`. | Confirm. Spec follows `[BP]`. |
| O-07 | **Guest booking** | `[PM]` shows lock/create/cancel without an Authorization header. | **Resolved (CD-02): login required before booking.** Backend must now require auth on those endpoints (CD-05). |
| O-08 | **Cancel/estimate without auth** | `[PM]` shows `estimate`, `cancel-booking`, `cancel-seats` with no auth header. | **Resolved (CD-02/CD-03): login and ownership required.** A PNR alone must never allow viewing or cancelling a booking. |
| O-09 | **Resend OTP** | No endpoint exists for resending a registration OTP. | Add endpoint, or define workaround. Spec shows a "Resend code" control marked disabled until confirmed. |
| O-10 | **Onboarding** | Not in `[BP]`. | Include a first-run onboarding? Spec lists it as optional SCR-002. |
| O-11 | **Password rules** | Only sample `StrongPass123!` is given. | Define min length/complexity. Spec proposes min 8 chars, 1 letter, 1 digit `[PROP]`. |
| O-12 | **API versioning** | Plan says `/api/v1/`; `[PM]` uses `/api/`. | Confirm base path. |
| O-13 | **Idempotency-Key header** | Planned for booking/payment retries; not in `[PM]`. | Confirm header name and endpoints. |
| O-14 | **Ticket QR format** | `[BP]`: `qr_code_base64`. `[PM]`: `qr_token` + `qr_data_uri`. | Confirm. Spec renders `qr_data_uri` and falls back to generating from `qr_token`. |
| O-15 | **Profile update verb** | `[BP]`: `PUT`. `[PM]`: `PATCH`. | Confirm. Spec uses `PATCH`. |
| O-16 | **Phone/email on profile** | `[PM]` profile response omits phone and email. | Take them from the login `user` object or add to profile API. |
| O-17 | **Account deletion** | No endpoint. App stores generally require in-app account deletion when in-app account creation exists. | Add endpoint, or decide policy. Check current store guidelines before submission. |
| O-18 | **Push notifications** | Not in scope of original requirements; mobile adjustments proposed FCM. | In v1 or later? Spec excludes push; SMS/email only. |
| O-19 | **Staff accounts in passenger app** | Login accepts any role. | **Resolved (CD-03): customers only.** Non-customer roles are rejected at login; registration forces the customer role. |
| O-20 | **Deep link scheme** | `[BP]` mentions `/checkout/return` deep link only. | Define scheme/host, e.g. `safarline://` and/or HTTPS App Links. |
| O-21 | **Wallet payment return** | Local wallets may use redirect or OTP flows. | **Not applicable (CD-01):** Stripe only. |
| O-22 | **Trip tax/service fee display** | Tax 5% and service fee PKR 50 appear in `[PM]` app-config. | Confirm these are final and whether both are shown as separate lines. |

---

## 1. Application Overview

### 1.1 What the app does
SafarLine Passenger is a mobile app for booking intercity bus seats in Pakistan. A passenger searches trips between two cities or terminals, picks seats on an interactive coach map, holds them for 10 minutes, enters passenger details, pays online, and receives QR e-tickets. Afterwards the passenger can view tickets, download a PDF boarding pass, and cancel (fully or per seat) with a refund estimate based on time left before departure.

### 1.2 Primary goals
1. Let a new user register, verify their phone, and log in within a couple of minutes.
2. Let any user find a trip and book seats without double-booking.
3. Enforce women-safety seating rules visibly and consistently (ladies-only and female-adjacent seats).
4. Make payment status unambiguous: the server (webhook) is the source of truth, never the app's "success" screen.
5. Give clear refund transparency before the user cancels.
6. Work well on slow mobile data, in English and Urdu.

### 1.3 Target users
Pakistani intercity travellers, mostly on Android phones with variable connectivity; some travel in groups (up to 6 seats per booking) and some are women who need gender-aware seating. Many users prefer cash or wallets, but v1 supports online card payment through Stripe only.

### 1.4 User roles in this app

| Role | Description |
|---|---|
| **Guest** | Not logged in. Can browse Home, search, results, seat maps, routes, terminals and help. **Must log in or register before holding seats or booking** (CD-02). |
| **Customer (verified)** | Registered with verified OTP and logged in. Full access: booking, payment, tickets, My Bookings, cancellation, saved passengers, profile. |
| **Customer (unverified)** | Registered but OTP not yet verified. Cannot log in; is redirected to OTP verification. |
| **Staff / admin** | **No such accounts or screens in this app** (CD-03). Their credentials are rejected at login. |

### 1.4.1 Core features
Search with filters/sort · segment-aware seat map · gender-aware seat rules · 10-minute seat hold with countdown · per-seat passenger details · saved passengers · promo codes · online payment · QR e-tickets and PDF pass · booking history and PNR lookup · tiered refund estimate · full and partial cancellation · profile · English/Urdu · light/dark theme.

### 1.5 Key workflows
Register → Verify OTP → Log in → Search → Select seats → Hold → Passenger details → Pay → Confirmation + tickets → (later) My Bookings → Cancel/refund.

### 1.6 Major sections
1. **Home / Search** 2. **Routes & Terminals** 3. **My Bookings** (account) 4. **More / Help**. Auth, booking wizard, and ticket screens are flows launched from these.

### 1.7 How users move through the app
The app opens on Home for everyone (after Splash). Booking is a linear 3-step wizard (Seats → Passenger Details → Payment) that ends on the Confirmation screen. Browsing and searching are open to everyone. Holding seats, booking and all account features require login; a guest who tries them is sent to the Login screen with a return-to destination and comes back to where they were.

---

## 2. Complete Screen Inventory

| ID | Screen | Purpose | Reached from | Can navigate to | Access |
|---|---|---|---|---|---|
| SCR-001 | Splash | Load config, check session | App launch | SCR-002, SCR-003, SCR-020 | All |
| SCR-002 | Onboarding (optional, O-10) | Introduce app | SCR-001 (first run) | SCR-020 | All |
| SCR-003 | Update Required / Maintenance | Block outdated app | SCR-001, any API `426`-type response `[INF]` | Store link | All |
| SCR-010 | Login | Authenticate | SCR-020 prompts, SCR-040 guest, SCR-011, SCR-014, session expiry | SCR-020 (or return-to), SCR-011, SCR-013, SCR-012 | Guest |
| SCR-011 | Register | Create account | SCR-010 | SCR-012, SCR-010 | Guest |
| SCR-012 | Verify OTP | Verify phone | SCR-011, SCR-010 (unverified) | SCR-010 | Guest |
| SCR-013 | Forgot Password — Request | Send reset code | SCR-010 | SCR-014 | Guest |
| SCR-014 | Forgot Password — Reset | Confirm OTP + new password | SCR-013 | SCR-010 | Guest |
| SCR-020 | Home / Search | Search form, popular routes, resume hold | Bottom nav, Splash | SCR-021, SCR-022, SCR-030 (resume) | All |
| SCR-021 | Location Picker | Choose origin/destination | SCR-020 | SCR-020 | All |
| SCR-022 | Search Results | List trips, filter, sort | SCR-020, SCR-060 | SCR-023, SCR-030 | All |
| SCR-023 | Filters & Sort (bottom sheet) | Refine results | SCR-022 | SCR-022 | All |
| SCR-030 | Seat Selection (Step 1) | Choose seats, gender, hold | SCR-022 | SCR-031, SCR-022 | All can view; login required to hold seats |
| SCR-031 | Passenger Details (Step 2) | Contact, passengers, coupon, create booking | SCR-030 | SCR-032, SCR-030 | Customer (logged in) |
| SCR-032 | Payment (Step 3) | Review and pay | SCR-031, SCR-041 (Pay now) | SCR-033, SCR-034 | Customer |
| SCR-033 | Payment Gateway View | Hosted checkout / native sheet | SCR-032 | SCR-034 | Customer |
| SCR-034 | Checkout Return / Confirmation | Verify payment, show tickets/receipt | SCR-033, deep link | SCR-041, SCR-020 | Customer |
| SCR-040 | My Bookings | Booking list + PNR lookup | Bottom nav | SCR-041, SCR-046, SCR-010 | Guest (login prompt), Customer |
| SCR-041 | Booking Detail | Full booking info and actions | SCR-040, SCR-046, SCR-034 | SCR-042, SCR-043, SCR-044, SCR-045, SCR-032 | Customer (owner) |
| SCR-042 | Tickets (QR) | Show QR boarding passes | SCR-041, SCR-034 | PDF viewer | Customer (owner) |
| SCR-043 | Cancel Booking | Estimate and cancel whole booking | SCR-041 | SCR-041 | Customer (owner) |
| SCR-044 | Cancel Seats | Select seats, estimate, cancel | SCR-041 | SCR-041 | Customer (owner) |
| SCR-045 | Refund History | Refund audit records | SCR-041 | SCR-041 | Customer (owner) |
| SCR-046 | PNR Lookup | Find booking by PNR | SCR-040 | SCR-041 | Customer |
| SCR-050 | Profile | View account | SCR-070 | SCR-051, SCR-052, SCR-054 | Passenger |
| SCR-051 | Edit Profile | Update profile | SCR-050 | SCR-050 | Passenger |
| SCR-052 | Saved Passengers | List companions | SCR-050 | SCR-053 | Passenger |
| SCR-053 | Add / Edit Saved Passenger | CRUD companion | SCR-052 | SCR-052 | Passenger |
| SCR-054 | Settings | Language, theme, logout | SCR-050, SCR-070 | SCR-010 | All (logout: Passenger) |
| SCR-060 | Routes | Browse corridors | Bottom nav | SCR-022, route sheet | All |
| SCR-061 | Terminals | Terminal directory | SCR-060 (tab) | — | All |
| SCR-070 | More / Help menu | Entry to help, profile, settings | Bottom nav | SCR-050, SCR-054, SCR-071–073, SCR-010 | All |
| SCR-071 | FAQ | Static Q&A | SCR-070 | — | All |
| SCR-072 | Contact Support | Contact details | SCR-070 | External apps | All |
| SCR-073 | Terms & Refund Policy | Terms and live refund tiers | SCR-070, SCR-043 | — | All |

**Per-screen states** (initial, loading, empty, error, success, permission, offline) are specified inside each screen in Section 3 and summarised in the matrix in Section 17. Global offline and error behaviour is defined once in Section 10.

---

## 3. Detailed Screen-by-Screen Documentation

### 3.0 Global UI Components (referenced by many screens)

| ID | Component | Description |
|---|---|---|
| GC-01 | **Standard App Bar** | Back arrow (start side; mirrors in RTL), screen title, optional action icons. Back arrow returns to previous screen unless stated. |
| GC-02 | **Bottom Navigation** `[BP]` | Four tabs: `Home`, `Routes`, `My Bookings`, `More` `[PROP]` labels. Visible on SCR-020, SCR-060, SCR-040, SCR-070 only; hidden in the booking wizard and auth screens. Active tab uses primary teal `#0E7166` (dark: `#1FA391`). |
| GC-03 | **Status Badge** `[BP]` | Pill with status text. `CONFIRMED/COMPLETED/ACTIVE/SUCCESS/BOARDED` = emerald `#178C61`; `ISSUED/SCHEDULED` = blue `#1D5BD6`; `PENDING/INITIATED/BOARDING/PARTIALLY_CANCELLED` = amber `#DC7A05`; `CANCELLED/FAILED/EXPIRED/NO_SHOW` = crimson `#DC1840`; `REFUNDED/RETIRED` = slate `#64748B`. |
| GC-04 | **Lock Countdown Banner** | Shows `MM:SS` in JetBrains Mono. Neutral until 120 s remain, then amber/crimson. Text: `Seats held for you` + time `[PROP]`. Recomputed from `locked_until` on every tick and on app resume. |
| GC-05 | **Snackbar** | Bottom message, 4 s, optional action. Used for success/info/errors that don't block the screen. |
| GC-06 | **Offline Banner** | Persistent top banner: `No internet connection. Check your connection and try again.` `[PROP]` |
| GC-07 | **Error View** | Centered icon, message, and `Try again` button; used when a screen's main data cannot load. |
| GC-08 | **Skeleton Loader** | Muted grey shimmer blocks matching the final layout (cards, list rows, seat grid). |
| GC-09 | **Primary Button** | Filled teal, 8 px radius, full width. Disabled = muted fill. While loading, label is replaced by a spinner and the button is non-interactive. |

---

### SCR-001 Splash

**Purpose:** Load remote config and decide the first destination. **Access:** All. **Reached from:** App launch. **Leads to:** SCR-002 (first run, if enabled), SCR-003, SCR-020.

**Header:** none (full-screen). **Content:** SafarLine logo (teal on `background`), app name `SafarLine`, small spinner at the bottom.

**Behaviour:**
1. Read tokens from secure storage and the stored language/theme.
2. `GET /api/app-config/` `[PM]` (no auth). Use `min_supported_app_version`, `max_seats_per_booking`, `seat_lock_duration_minutes`, `tax_rate_percentage`, `service_fee_fixed`, `cnic_required`, `supported_payment_gateways`, `currency`.
3. If current app version < `min_supported_app_version` → SCR-003.
4. If a refresh token exists, try `POST /api/auth/refresh/` silently. On failure clear tokens and continue as Guest (no error shown).
5. Navigate to SCR-002 on first install (if O-10 approved), else SCR-020.

**Buttons / interactive elements:** none.

| State | What the user sees |
|---|---|
| Default / Loading | Logo + spinner, max ~3 s target |
| Error (config fails) | Use cached last-known config if present and continue; if none, show GC-07 with `Try again` `[PROP]` |
| Offline | Same as error; cached config used, GC-06 banner on Home |
| Permission | n/a |

---

### SCR-002 Onboarding *(optional — Needs Confirmation, O-10)*

**Purpose:** Introduce value in 3 swipeable slides `[PROP]`. **Reached from:** SCR-001 (first run only). **Leads to:** SCR-020.

**Content `[PROP]`:** Slide 1 `Find your bus` / `Search routes across Pakistan in seconds.` Slide 2 `Pick your seat` / `Choose seats on the coach map, with ladies-only seating clearly marked.` Slide 3 `Travel with your QR ticket` / `Get your boarding pass on your phone.` Page dots.

| Button | Action | Result | Destination |
|---|---|---|---|
| `Next` (slides 1–2) | Advance slide | Shows next slide | Next slide |
| `Skip` (top, end side) | Mark onboarding seen | Leaves onboarding | SCR-020 |
| `Get started` (slide 3) | Mark onboarding seen | Leaves onboarding | SCR-020 |

Swipe left/right changes slides (swipe direction mirrors in RTL). States: static, no loading/error.

---

### SCR-003 Update Required / Maintenance

**Purpose:** Block use of an unsupported version. **Content `[PROP]`:** Icon, title `Update required`, body `Please update SafarLine to continue.` Maintenance variant: `We'll be back shortly` / `SafarLine is undergoing maintenance. Please try again later.`

| Button | Action | Result | Destination |
|---|---|---|---|
| `Update now` | Open Play Store / App Store listing | External store | Store |
| `Try again` (maintenance only) | Re-run config check | If OK → Home | SCR-020 |

Back button exits the app. No dismiss. States: static.

---

### SCR-010 Login

**Purpose:** Authenticate with phone or email and password. **Access:** Guest. **Reached from:** SCR-040 (guest), SCR-030 (guest taps `Hold Seats (10 min)`), session expiry, SCR-014, SCR-012, SCR-011. **Leads to:** return-to screen or SCR-020; SCR-011; SCR-013; SCR-012.

**Header:** App bar with back arrow (closes to previous screen) and title `Log in` `[PROP]`.

**Content:** Logo; heading `Welcome back` `[PROP]`; subtitle `Log in to manage your bookings.` `[PROP]`. When opened from the seat screen, an info banner shows `Log in to hold your seats and continue booking.` `[PROP]`; the registration path (SCR-011 → SCR-012 → SCR-010) keeps the same return-to.

**Form (see Section 5.1):** `Phone or email` field, `Password` field with show/hide eye icon.

| Button / link | Type | Enabled when | Action | Success | Failure | Loading | Destination |
|---|---|---|---|---|---|---|---|
| `Log in` | Primary | Both fields non-empty | `POST /api/auth/login/` `{identifier, password}` `[PM]` | Store `access`+`refresh` in secure storage; keep `user`; snackbar `Login successful.` (suppress if redirecting) | See error table | Spinner, fields disabled | Return-to screen, else SCR-020 |
| `Forgot password?` | Text link | Always | Open reset flow | — | — | — | SCR-013 |
| `Create account` | Text link | Always | Open registration | — | — | — | SCR-011 |
| Eye icon | Icon | Always | Toggle password visibility | Text revealed/masked | — | — | Same screen |
| Back arrow | Icon | Always | Dismiss | Returns | — | — | Previous screen |

**Error handling:**

| Condition | UI response |
|---|---|
| Wrong identifier/password | Banner above form: `Incorrect phone/email or password.` `[PROP]` |
| Account locked (5 failed attempts → 15 min lock `[PLAN]`) | Banner: `Too many failed attempts. Try again in 15 minutes.` `[PROP]` |
| Account not verified | Dialog D-02 → on `Verify now`, go to SCR-012 with purpose `REGISTRATION` |
| Role ≠ customer (CD-03) | Tokens discarded; banner `This account can't be used in the SafarLine app.` `[PROP]` |
| Rate limited (429) | Banner `Too many requests. Please wait a moment and try again.` `[PROP]` |
| Network / server | GC-06 / `Something went wrong on our side. Please try again.` `[PROP]` |

| State | What the user sees |
|---|---|
| Default | Empty form, `Log in` disabled |
| Loading | Button spinner; inputs read-only |
| Empty | n/a |
| Error | Inline banner, password field cleared |
| Success | Navigates away |
| Permission | n/a (already logged-in users never see this screen; they are sent to Home) |
| Offline | GC-06 shown; `Log in` tap shows `No internet connection…` snackbar |

---

### SCR-011 Register

**Purpose:** Create a passenger account. **Access:** Guest. **Reached from:** SCR-010. **Leads to:** SCR-012.

**Header:** back arrow, title `Create account` `[PROP]`. **Content:** heading `Join SafarLine` `[PROP]`, subtitle `Create an account to book and manage your trips.` `[PROP]`.

**Form (Section 5.2):** `Full name`, `Phone number`, `Email (optional)`, `Gender` (segmented `Male` / `Female` / `Other`), `Password`, `Confirm password`, checkbox `I agree to the Terms & Privacy Policy` `[INF]`.

| Button / link | Enabled when | Action | Success | Failure | Destination |
|---|---|---|---|---|---|
| `Create account` | All required fields valid and terms accepted | `POST /api/auth/register/` `{phone, email?, password, full_name, gender, role:"PASSENGER"}` `[PM]` (role is fixed, never user-selectable) | Snackbar `Registration successful. Please verify your OTP.` `[PM]` | Field-level errors from `error.details`; duplicate → `This phone number is already registered.` / `This email is already registered.` `[PROP]` | SCR-012 (identifier = phone, purpose `REGISTRATION`) |
| `Log in` link | Always | Back to login | — | — | SCR-010 |
| `Terms & Privacy Policy` link | Always | Open terms | — | — | SCR-073 |
| Eye icons | Always | Toggle visibility of each password field | — | — | — |

Notes: if the response contains `otp_debug` (dev only) it must never be displayed in production builds. Phone is normalised to `+92XXXXXXXXXX` before sending `[PLAN]`.

| State | What the user sees |
|---|---|
| Default | Empty form, button disabled |
| Loading | Button spinner, form locked |
| Error | Red helper text under each invalid field; top banner for non-field errors |
| Success | Moves to SCR-012 |
| Offline | Submit blocked with snackbar |

---

### SCR-012 Verify OTP

**Purpose:** Confirm the 6-digit code sent by SMS/email. **Access:** Guest. **Reached from:** SCR-011, SCR-010 (unverified). **Leads to:** SCR-010.

**Header:** back arrow (confirm dialog D-03 if the user tries to leave), title `Verify your number` `[PROP]`. **Content:** body `Enter the 6-digit code sent to +92 300 1234567.` `[PROP]` (masked identifier), six single-digit boxes, helper `Code expires in 05:00` `[PROP]` (validity 5 minutes `[PLAN]`).

| Button / control | Enabled when | Action | Success | Failure | Destination |
|---|---|---|---|---|---|
| Six OTP boxes | Always | Numeric keypad; auto-advance; paste of 6 digits fills all; Android SMS autofill if provided `[INF]` | When 6th digit entered, auto-submit | — | — |
| `Verify` | 6 digits entered | `POST /api/auth/verify-otp/` `{identifier, otp_code, purpose:"REGISTRATION"}` `[PM]` | Snackbar `OTP verified successfully. Account is now active.` `[PM]`; navigate to Login with identifier pre-filled (verify returns no tokens `[PM]`) | `Invalid or expired code. Please try again.` `[PROP]`; boxes cleared | SCR-010 |
| `Resend code` | After 60 s timer `[PROP]` | **No endpoint specified (O-09)** — disabled until confirmed | TBD | TBD | — |
| `Change number` | Always | Return to registration with data kept | — | — | SCR-011 |

Attempt limits (OTP attempt throttling `[PLAN]`): after too many wrong codes show `Too many attempts. Please request a new code later.` `[PROP]`.

| State | What the user sees |
|---|---|
| Default | Empty boxes, keyboard open |
| Loading | Boxes disabled, spinner on `Verify` |
| Error | Boxes shake, error text under boxes |
| Expired | Timer shows `Code expired`; `Verify` disabled; resend path per O-09 |
| Offline | Verify blocked with snackbar |

---

### SCR-013 Forgot Password — Request

**Purpose:** Request a reset code. **Reached from:** SCR-010. **Leads to:** SCR-014.

**Header:** back arrow, title `Reset password` `[PROP]`. **Content:** body `Enter your phone number or email and we'll send you a code.` `[PROP]`. **Field:** `Phone or email`.

| Button | Enabled when | Action | Success | Failure | Destination |
|---|---|---|---|---|---|
| `Send code` | Field valid | `POST /api/auth/password-reset-request/` `{identifier}` `[PM]` | Snackbar `Password reset OTP dispatched.` `[PM]` | `We couldn't send a code. Please try again.` `[PROP]` | SCR-014 |

To avoid revealing which accounts exist, the same success message appears for unknown identifiers `[INF]` (Needs Confirmation). States: default, loading (button spinner), error banner, offline snackbar.

---

### SCR-014 Forgot Password — Reset

**Purpose:** Enter code and new password. **Leads to:** SCR-010.

**Header:** back arrow, title `Set new password` `[PROP]`. **Fields:** `Verification code` (6 digits), `New password`, `Confirm new password`.

| Button | Enabled when | Action | Success | Failure | Destination |
|---|---|---|---|---|---|
| `Reset password` | All valid | `POST /api/auth/password-reset-confirm/` `{identifier, otp_code, new_password}` `[PM]` | Snackbar `Password reset successful.` `[PM]` | `Invalid or expired code.` `[PROP]`; weak password → field error | SCR-010 (identifier pre-filled) |
| `Resend code` | After 60 s | Calls SCR-013 request endpoint again | Snackbar `Password reset OTP dispatched.` | Error banner | Same screen |

States: default, loading, error, success (navigates), offline.

---

### SCR-020 Home / Search

**Purpose:** Start a search; surface popular routes and a resumable seat hold. **Access:** All. **Reached from:** Splash, bottom nav `Home`. **Leads to:** SCR-021, SCR-022, SCR-030 (resume), SCR-010.

**Header:** Left: logo `SafarLine`. Right: if logged in, avatar circle with initials → SCR-050; if guest, text button `Log in` → SCR-010.

**Main content (top to bottom):**
1. **Resume-hold banner** (only when an active seat lock exists): `You have seats on hold` / seats list `3A, 3B` / countdown `09:12` / button `Continue booking`. Source: `GET /api/bookings/active-lock/` `[PM]` (logged-in customers only, because holding seats requires login).
2. **Search card:**
   - `From` field (tap → SCR-021), placeholder `Select origin` `[PROP]`.
   - Swap button (↕ icon) exchanges From/To.
   - `To` field, placeholder `Select destination` `[PROP]`.
   - `Date` field with calendar icon; **optional** `[BP]`; placeholder `Any date` `[PROP]`; opens date picker (today onward; past dates disabled).
   - `Bus class` selector (optional): `Any`, `Standard AC`, `Executive`, `Luxury`, `Sleeper` (values `STANDARD_AC, EXECUTIVE, LUXURY, SLEEPER` `[BP]`).
   - Button `Search buses` `[PROP]`.
3. **Popular routes** (`GET /api/search/popular/` `[PM]`): heading `Popular routes` `[PROP]`; horizontal cards `Lahore → Islamabad` + `5 upcoming trips` (from `upcoming_trips`).
4. **Trust highlights** (static, `[BP]` "trust highlights"; copy TBD): e.g. `Verified coaches`, `Secure payments`, `Easy refunds` `[PROP]`.

| Button / element | Action | Result | Destination |
|---|---|---|---|
| `From` / `To` fields | Open picker | Returns selected terminal/city | SCR-021 |
| Swap icon | Swap values | Fields exchange | Same |
| `Date` field | Open date picker | Sets date; `Clear` removes date | Same |
| `Bus class` selector | Open options sheet | Sets class | Same |
| `Search buses` | Validate (both locations set and different) then navigate with params | Results load | SCR-022 |
| Popular route card | Pre-fill From/To (date empty) and search | Results load | SCR-022 |
| `Continue booking` (resume banner) | Restore wizard from lock | Goes to Step 2 with remaining time | SCR-031 |
| Avatar / `Log in` | Account entry | — | SCR-050 / SCR-010 |
| Pull-to-refresh | Reload popular routes and lock status | Lists refresh | Same |

**Validation:** `Please select where you're travelling from.` / `Please select where you're travelling to.` / `Origin and destination can't be the same.` `[PROP]`.

| State | What the user sees |
|---|---|
| Default | Empty search card, popular routes |
| Loading | Skeletons for popular routes |
| Empty | Popular routes section hidden if none |
| Error | Popular section shows `Couldn't load popular routes.` with `Try again`; search still works |
| Offline | GC-06; search button shows snackbar; cached popular routes if available |

---

### SCR-021 Location Picker

**Purpose:** Choose a city or terminal. **Reached from:** SCR-020 (From or To tapped). **Header:** back arrow, search field with placeholder `Search city or terminal` `[PROP]`.

**Content:** Recent searches (local, max 5 `[INF]`), then terminals grouped by city (`GET /api/routes/terminals/?page=&page_size=` `[PM]`): city heading, rows `Kalma Chowk Terminal · LHR-01`. The search endpoint accepts city name, terminal code, terminal name or UUID `[BP]`; the picker returns city name for a city row and terminal code for a terminal row (Needs Confirmation).

| Element | Action | Result |
|---|---|---|
| Search field | Filters list as the user types (debounce 300 ms `[INF]`) | Filtered rows |
| Row tap | Select | Return value to SCR-020; picker closes |
| Back arrow | Close without change | — |

States: loading (skeleton rows), empty (`No locations match "xyz".` `[PROP]`), error (GC-07), offline (cached list if present).

---

### SCR-022 Search Results

**Purpose:** Browse matching trips. **Endpoint:** `GET /api/search/trips/` `[BP]`.

**Header:** back arrow; title `Lahore → Islamabad` (from query); subtitle date `Fri, 28 Nov` or `Any date` `[PROP]`; right icon `Filter` (funnel) opens SCR-023.

**Filter bar (below header):** chips `Sort`, `Bus type`, `Departure`, `Max price` showing current value; active chips filled teal; `Clear all` appears when any filter is active `[PROP]`. Query params: `bus_type`, `departure_window` (`morning` 05:00–11:59, `afternoon` 12:00–17:59, `night` 18:00–04:59), `max_price`, `sort_by` (`departure_asc|departure_desc|price_asc|price_desc|duration_asc`), `page`, `page_size` `[BP]`.

**Result count:** `N trips found` `[PROP]` (from `total_results`).

**Trip card `[BP]`:**
- Left: departure time `09:00` (bold mono), origin city; centre: duration `4h 20m`; arrival time `13:20`, destination city.
- Meta row: coach class badge (`STANDARD_AC`, shown localised e.g. `Standard AC`), bus registration `LEA-6213`, seats: `37 seats left` or `Sold Out`.
- Right: fare `PKR 2,500` (teal, tabular), button `Select Seats`.

| Element | Action | Result | Destination |
|---|---|---|---|
| Trip card / `Select Seats` | Pass `trip_id`, `segment_details.from_stop_id`, `to_stop_id` | Opens seat map | SCR-030 |
| `Select Seats` when `Sold Out` | Disabled; label `Sold Out` | No action | — |
| Filter icon / chips | Open SCR-023 (or chip-specific sheet) | — | SCR-023 |
| `Clear all` | Reset filters | Reloads page 1 | Same |
| Scroll to end | Load next page (`page+1`) | Appends cards, footer spinner | Same |
| Pull-to-refresh | Reload page 1 | Refreshed list | Same |

| State | What the user sees |
|---|---|
| Default | List of trip cards |
| Loading | 4–5 skeleton cards; footer spinner for next pages |
| Empty / No results | Illustration + `No buses found for this route.` / `Try another date or remove some filters.` `[PROP]` + buttons `Clear filters` and `Change search` (→ SCR-020) |
| Error | GC-07: `Couldn't load trips.` + `Try again` |
| Offline | GC-06 + last results if cached, else GC-07 |
| Permission | n/a |

---

### SCR-023 Filters & Sort (bottom sheet)

**Trigger:** funnel icon or any chip. **Title:** `Filters` `[PROP]`. **Controls:**
- `Sort by` radio list: `Earliest departure`, `Latest departure`, `Lowest price`, `Highest price`, `Shortest duration` `[PROP]` ↔ `departure_asc|departure_desc|price_asc|price_desc|duration_asc`.
- `Bus type` multi-style chips: `Standard AC`, `Executive`, `Luxury`, `Sleeper` (API accepts one `bus_type`; multi-select is Needs Confirmation — default single-select).
- `Departure time` chips: `Morning (5 AM – 12 PM)`, `Afternoon (12 – 6 PM)`, `Night (6 PM – 5 AM)` `[PROP]`.
- `Max price` slider with value label `PKR 5,000` (range TBD from data).

| Button | Action | Result |
|---|---|---|
| `Apply` | Close sheet and reload results from page 1 | SCR-022 updated |
| `Reset` | Clear all fields in the sheet | Sheet defaults |
| Drag down / outside tap / back | Dismiss without applying | No change |

---

### SCR-030 Seat Selection (Step 1 of 3)

**Purpose:** Pick seats on the coach map and hold them. **Access:** Everyone can view the seat map and select seats; **login is required to hold seats** (CD-02). **Reached from:** SCR-022 (and resume flows). **Leads to:** SCR-031, back to SCR-022.

**Header:** back arrow, title `Select seats` `[PROP]`, subtitle `Lahore → Islamabad · 09:00` `[PROP]`; step indicator `Step 1 of 3` `[PROP]`.

**Endpoint:** `GET /api/search/trips/{trip_id}/seat-map/?from_stop=&to_stop=` `[BP]`.

**Main content:**
1. **Gender control:** label `Selecting seats for:` `[BP]` with segmented control `Male` | `Female` | `Other`. Default = profile gender if logged in, else `Male` `[PROP]`.
2. **Deck tabs:** `Lower deck` / `Upper deck`, shown only if more than one deck `[BP]`.
3. **Coach cabin container** (16 px radius): top label `Front Entrance` at start and a steering-wheel badge `Driver` at the end `[BP]`; rows ascending by `row`; aisle spacer after column 2 for 2+2 / 2+1 layouts, after column 1 for 2-column sleepers `[BP]`; each seat shows `seat_number` (mono).
4. **Legend:** `Available`, `Selected`, `Female-only`, `Booked`, `Blocked` `[PROP]`.
5. **Sticky bottom bar:** `{n} seat(s) selected` `[PROP]`, seat numbers `1A, 1B`, total fare `PKR 5,000`, and button `Hold Seats (10 min)` `[BP]` (minutes from `seat_lock_duration_minutes`).
6. **Selected seats sheet** (expands from bottom bar): one row per seat with seat number, fare, and a gender dropdown (`Male/Female/Other`); locked to `Female` if the seat is `is_ladies_only` or `female_adjacent_restricted` `[BP]`.

**Seat visual states `[BP]`:**

| State | Appearance | Tappable |
|---|---|---|
| Selected | Indigo fill `#4F46E5`, white text | Yes (tap to deselect) |
| Available | Emerald outline, tint `#ECFDF5` | Yes |
| Female-only / female-adjacent restricted (`is_ladies_only` or `female_adjacent_restricted` or `allowed_genders` excludes `MALE`) | Fuchsia outline/tint | Only when active gender = `Female`; otherwise disabled at 0.7 opacity; tooltip `Female-Only (adjacent to female passenger)` |
| Occupied / Locked (`status` = `BOOKED`/`LOCKED`) | Disabled slate; if `occupied_gender = FEMALE` subtle fuchsia tint and label `F` (`M`/`O` for other genders) | No |
| Blocked (`status = BLOCKED`) | Disabled slate with ban icon | No |

**Rules:** max seats per booking = `max_seats_per_booking` (default 6 `[BP]`); toast on 7th: `You can select up to 6 seats.` `[PROP]`. Changing the gender control re-evaluates which restricted seats are tappable; seats already selected that become invalid are deselected with a snackbar `Some seats were removed because they aren't available for the selected gender.` `[PROP]`.

| Button / element | Action | Result | Destination |
|---|---|---|---|
| Seat tile | Toggle selection (with gender rules) | Updates bar and total | Same |
| Gender segmented control | Set active gender | Re-evaluates seat availability | Same |
| Deck tabs | Switch deck | Shows other deck's seats | Same |
| Per-seat gender dropdown | Change gender for that seat | Re-validates seat | Same |
| `Hold Seats (10 min)` | `POST /api/bookings/lock-seats/` `{trip_id, from_stop, to_stop, seat_ids, seat_genders, lock_duration_minutes}` `[BP]` | Stores `lock_token`, `locked_until`; snackbar `Seats held for 10 minutes.` `[PROP]` | SCR-031 |
| Back arrow | If no lock, leave; if lock exists, dialog D-04 | — | SCR-022 |
| Pull-to-refresh | Re-fetch seat map | Updated statuses | Same |

**Login gate (CD-02, CD-04):** Guests can open the seat map and select seats. Tapping `Hold Seats (10 min)` as a guest opens SCR-010 with the banner `Log in to hold your seats and continue booking.` `[PROP]`. Trip, stops, selected seats and genders are kept in memory. After login (or register → OTP → login) the user returns to SCR-030, the seat map is refreshed, still-available seats are restored, and the user taps `Hold Seats (10 min)` again (auto-hold is Needs Confirmation). Seats taken in the meantime are removed with a snackbar. The lock-seats endpoint itself requires authentication (CD-05).

**Lock errors:**

| Condition | UI |
|---|---|
| Seat taken meanwhile (HTTP 409) | Dialog/snackbar `Sorry, one or more seats were just taken. Please choose other seats.` `[PROP]`; map refreshes; taken seats cleared from selection |
| Adjacent-female guard (HTTP 400, `BUSINESS_LOGIC_ERROR`) | Show backend message, e.g. `Seat 1B cannot be selected for a male passenger because adjacent seat 1A is already booked by a female passenger.` `[PM]` |
| Booking cutoff reached `[PLAN]` | `Online booking for this trip has closed.` `[PROP]` |
| Rate limited (429) | `Too many requests. Please wait a moment.` `[PROP]` |

The seat map also refreshes automatically every 30 s while the screen is in the foreground `[PROP]`.

| State | What the user sees |
|---|---|
| Default | Seat grid, no selection, `Hold Seats` disabled |
| Loading | Skeleton seat grid |
| Empty | If trip has no seats data: GC-07 `Seat map unavailable.` |
| Error | GC-07 with `Try again` |
| Success | Seats locked → SCR-031 |
| Offline | GC-06; hold disabled |

---

### SCR-031 Passenger Details (Step 2 of 3)

**Purpose:** Collect contact and per-seat passenger info, apply a coupon, create the PNR booking. **Reached from:** SCR-030. **Leads to:** SCR-032.

**Header:** back arrow (D-04), title `Passenger details` `[PROP]`, `Step 2 of 3`. Below the header: **Lock Countdown Banner (GC-04)**.

**Sections:**
1. *(Removed in v0.2: guests cannot reach this screen — CD-02.)*
2. **Primary contact:** `Full name`, `Phone number`, `Email (optional)` (Section 5.3). Pre-filled from the customer's profile.
3. **Passenger cards** (one per selected seat, titled `Seat 1A` `[PROP]`): `Full name`, `Gender` (locked to `Female` for female-restricted seats), `Age (optional)`, `CNIC / ID number`; dropdown `Fill from saved passenger` (`GET /api/accounts/saved-passengers/`).
4. **Promo code:** field `Promo code`, button `Apply` (`POST /api/promotions/validate-coupon/` `{code, gross_amount, passenger_phone}` `[BP]`). Success shows `Code EID25 applied` `[PROP]` and a `Remove` link; error shows backend reason or `This promo code isn't valid.` `[PROP]`.
5. **Fare summary:** `Fare` (gross), `Discount`, `Tax (5%)`, `Service fee`, **`Total`** (`projected_net_payable`). All amounts from the server; the client never calculates prices `[PLAN]`.
6. Sticky button `Confirm & Proceed to Payment` `[BP]`.

| Button / element | Action | Result | Destination |
|---|---|---|---|
| `Confirm & Proceed to Payment` | Validate all fields; `POST /api/bookings/create/` `{trip_id, lock_token, from_stop, to_stop, passenger_name, passenger_phone, passenger_email, payment_method, coupon_code, passengers[{seat_id, passenger_name, gender, age, cnic_or_id}]}` `[BP][PM]` | Booking created `PENDING`; show `pnr`, `expires_at` | SCR-032 |
| `Fill from saved passenger` | Open picker of companions | Fills name, gender, age, ID of that card | Same |
| `Apply` / `Remove` (promo) | Validate / clear coupon | Summary updates | Same |
| Back arrow | Dialog D-04 | If confirmed, `POST /api/bookings/unlock-seats/` `{lock_token}` | SCR-030 |

**Errors:** lock expired during entry → dialog D-05 `Your 10-minute seat hold expired` (`[BP]`) → SCR-030 with map refreshed; validation errors shown inline per field; server error `Couldn't create your booking. Please try again.` `[PROP]` (lock stays; user may retry; send same idempotency key if confirmed O-13).

| State | What the user sees |
|---|---|
| Default | Pre-filled contact, empty passenger cards |
| Loading | Button spinner; fields locked; summary shimmer while coupon validates |
| Error | Inline field errors; banner for server errors |
| Success | Navigate to SCR-032 |
| Offline | Submit blocked; countdown keeps running |

---

### SCR-032 Payment (Step 3 of 3)

**Purpose:** Review booking and start payment. **Reached from:** SCR-031, SCR-041 (`Pay now`). **Leads to:** SCR-033, SCR-034.

**Header:** back arrow (leaves booking `PENDING`; dialog D-06), title `Payment` `[PROP]`, `Step 3 of 3`.

**Content:** PNR chip `PK8F3W9X` (mono, copy icon) · trip summary (route, date, time, seats, passenger names) · **fare breakdown** (`Fare`, `Discount`, `Tax`, `Service fee`, `Total payable`, from `total_gross_fare, discount_amount, tax_amount, service_fee, net_amount`) · **payment-time notice** `Complete payment within 09:30` from `expires_at` `[PROP]` · payment method **Stripe** (the only method in v1, CD-01).

| Button | Action | Result | Destination |
|---|---|---|---|
| `Pay with Stripe` `[BP]` | `POST /api/payments/initiate/` (O-02) | Receives `checkout_url, session_id` (Variant A) or `client_secret, publishable_key` (Variant B) | SCR-033 |
| `Pay (sandbox)` — **debug builds only** | `POST /api/payments/confirm-mock/` `[PM]` | Booking confirmed | SCR-034 |
| `Cancel booking` text link | Dialog D-06 → `POST /api/cancellations/cancel-booking/` or let it expire (Needs Confirmation) | Booking cancelled/expired | SCR-020 |
| Copy icon | Copy PNR | Snackbar `PNR copied` `[PROP]` | Same |

**Errors:** initiate fails → `We couldn't start the payment. Please try again.` `[PROP]`; booking expired → dialog `This booking has expired. Please search again.` `[PROP]` → SCR-020.

States: default; loading (button spinner); error banner; offline (button disabled); expired (see above).

---

### SCR-033 Payment Gateway View

**Variant A (hosted Checkout, `[BP]`):** open `checkout_url` in an in-app browser (`url_launcher`/custom tab). Success/cancel URLs are the app's deep link (O-20) e.g. `…/checkout/return?session_id=…`. **Variant B (native sheet, `[PM]`):** present the gateway's payment sheet using `client_secret`. **Wallets / other gateways:** not applicable — Stripe only (CD-01).

| Element | Action | Result | Destination |
|---|---|---|---|
| Browser close / back | User leaves checkout | App treats result as *unknown* and verifies | SCR-034 (verifying) |
| Deep link return | App resumes with return params | Starts verification | SCR-034 |

**Important rule `[BP]`:** returning from the gateway never means success. The app must verify with the server.

---

### SCR-034 Checkout Return / Booking Confirmation

**Purpose:** Verify payment and show the result, tickets and receipt. **Reached from:** SCR-033, deep link, SCR-041.

**Verification sequence `[BP]`:** if `session_id` present → `POST /api/payments/verify-stripe-session/` `{session_id}`; then poll `GET /api/bookings/{pnr}/` every 2 s until `status == "CONFIRMED"`; then fetch tickets `GET /api/tickets/booking/{pnr}/`, payments `GET /api/payments/booking/{pnr}/` and receipt `GET /api/payments/receipt/{receipt_number}/`. Poll timeout `[PROP]`: 60 s.

**Screen states and content:**

| State | Content |
|---|---|
| **Verifying** | Spinner, title `Confirming your payment…`, body `Please don't close the app.` `[PROP]` |
| **Confirmed** | Success icon, title `Booking confirmed`, PNR (mono, copy), trip summary, one QR boarding-pass card per seat (QR, passenger, seat, `ticket_number`, status badge), receipt block (`receipt_number`, `Fare`, `Tax`, `Service fee`, `Total paid`) |
| **Failed / cancelled** | Error icon, `Payment was not completed`, body `You haven't been charged.` `[PROP]` (only show if the server confirms) with `Try again` and `Cancel booking` |
| **Still pending (timeout)** | Amber icon, `We're still confirming your payment`, body `This can take a moment. If you were charged, your booking will confirm automatically.` `[PROP]` with `Check again` and `View my booking` |
| **Expired** | `This booking has expired` with `Search again` |

| Button | Action | Result | Destination |
|---|---|---|---|
| `Download PDF Pass` `[BP]` | `GET /api/tickets/{ticket_number}/pdf/` | PDF opens in viewer / share sheet | PDF viewer |
| `View receipt` | Expand receipt | Receipt details | Same |
| `View booking` | Open detail | — | SCR-041 |
| `Done` | Clear wizard state | — | SCR-020 |
| `Try again` (failed) | Re-initiate payment | — | SCR-032 |
| `Check again` (pending) | Restart polling for 60 s | — | Same |

Back button on Confirmed goes to Home (not into the closed wizard). States on offline: banner and retry polling when connectivity returns.

---

### SCR-040 My Bookings

**Purpose:** List the user's bookings and offer PNR lookup. **Access:** Customer only; guests see a login prompt (CD-02). **Endpoint:** `GET /api/bookings/?page=1&page_size=10` `[BP]`.

**Header:** title `My Bookings` `[PROP]`; right icon search (PNR) → SCR-046 (customers only).

**Content (Passenger):** filter tabs `All`, `Upcoming`, `Past`, `Pending`, `Cancelled` `[BP]`; booking cards: PNR (mono), route `Lahore → Islamabad`, date/time, seats `3A, 3B`, status badge (GC-03), `PKR 2,150`. Infinite scroll by page.

**Content (Guest):** card `Log in to see your bookings` `[PROP]` with `Log in` and `Create account` buttons. There is no guest PNR lookup (CD-02).

| Element | Action | Result | Destination |
|---|---|---|---|
| Tabs | Filter list (client filter or query param — Needs Confirmation) | Reloads | Same |
| Booking card | Open detail | — | SCR-041 |
| Search icon / `Find by PNR` | Open lookup | — | SCR-046 |
| `Log in` / `Create account` (guest) | Auth | — | SCR-010 / SCR-011 |
| Pull-to-refresh | Reload page 1 | — | Same |

| State | What the user sees |
|---|---|
| Loading | Skeleton cards |
| Empty | `No bookings yet.` / `Your trips will appear here once you book.` + `Search buses` → SCR-020 `[PROP]`; per-tab: `No upcoming bookings.` etc. |
| Error | GC-07 |
| Offline | GC-06; cached list if available |
| Permission | Guest state above |

---

### SCR-046 PNR Lookup

**Header:** back arrow, title `Find booking` `[PROP]`. **Field:** `PNR` (8 chars, auto-uppercase), placeholder `e.g. PK8F3W9X` `[PROP]`.

| Button | Action | Result | Destination |
|---|---|---|---|
| `Find booking` | `GET /api/bookings/{pnr}/` `[PM]` | Booking found | SCR-041 |

Errors: not found → `We couldn't find a booking with that PNR.` `[PROP]`; invalid format → `Enter a valid PNR.` `[PROP]`. Login required. The lookup only returns bookings owned by the logged-in customer; any other PNR shows the same not-found message (CD-02, CD-05).

---

### SCR-041 Booking Detail

**Header:** back arrow, title = PNR, share icon (copy PNR) `[INF]`.

**Content:** status badge; trip block (route, departure/arrival date-time, coach class, bus registration); seats table (seat number, passenger name, gender, seat status `ACTIVE` / `CANCELLED`); fare breakdown (`Fare`, `Discount`, `Tax`, `Service fee`, `Total`); payment status; refund summary if any; `Booked on` timestamp.

**Actions by booking status:**

| Status | Buttons shown |
|---|---|
| `PENDING` (not expired) | `Pay now` → SCR-032; `Cancel booking` → SCR-043 |
| `CONFIRMED` | `View tickets` → SCR-042; `Download PDF Pass` ; `Cancel booking` → SCR-043; `Cancel seats` → SCR-044 (only if more than one active seat) |
| `PARTIALLY_CANCELLED` | `View tickets`, `Cancel booking`, `Cancel seats`, `Refund details` → SCR-045 |
| `CANCELLED` / `REFUNDED` | `Refund details` → SCR-045 |
| `EXPIRED` / `FAILED` | `Search again` → SCR-020 |
| `COMPLETED` | `View tickets`, `Download PDF Pass` |

Cancel actions are hidden when departure has passed `[INF]`. States: loading (skeleton), error (GC-07), offline (cached copy with banner), not found (`Booking not found.`).

---

### SCR-042 Tickets (QR)

**Header:** back arrow, title `Your tickets` `[PROP]`. **Content:** horizontal pager (one card per seat) with page dots; each card: QR code (from `qr_data_uri` or generated from `qr_token`, O-14), passenger name, seat number, `ticket_number`, route, departure, status badge (`ISSUED`, `BOARDED`, `CANCELLED`). Brightness is raised to max while the screen is open `[INF]`. Cancelled seats show a crimson `Cancelled` overlay and no QR.

| Button | Action | Result |
|---|---|---|
| `Download PDF Pass` | `GET /api/tickets/{ticket_number}/pdf/` | PDF viewer/share |
| Swipe | Next/previous ticket | — |

Offline: tickets cached after first load so the QR remains viewable offline `[INF]` (Needs Confirmation). States: loading, error (GC-07), empty (`No tickets issued yet.` for non-confirmed).

---

### SCR-043 Cancel Booking

**Header:** back arrow, title `Cancel booking` `[PROP]`.

**Content:** PNR + trip summary; **refund estimate card** (`POST /api/cancellations/estimate/` `{pnr, seat_ids: []}` `[PM]`): `Policy` (`policy_name`, e.g. `Advance Cancellation (>24h)`), `Refund` (`90%`), `Fare refunded`, `Tax refunded`, `Cancellation fee`, `Service fee (non-refundable)`, **`You'll receive`** (`net_refund_amount`). Policy tiers: >24 h → 90%; 6–24 h → 50%; <6 h → 0% `[PLAN]`. Link `View refund policy` → SCR-073. Field `Reason (optional)` (multi-line, max 250 chars `[PROP]`).

| Button | Action | Result | Destination |
|---|---|---|---|
| `Cancel booking` (destructive) | Dialog D-07 → `POST /api/cancellations/cancel-booking/` `{pnr, reason}` | Booking `CANCELLED`; success shows refund number and amount | SCR-041 (updated) |
| `Keep booking` | Close | — | SCR-041 |

If refund is PKR 0: confirmation text warns `This booking is non-refundable. You won't receive any refund.` `[PROP]`.

---

### SCR-044 Cancel Seats

**Content:** checklist of active seats (seat number, passenger, fare); live estimate after each selection (`POST /api/cancellations/estimate/` with `seat_ids`). At least one seat required; if all active seats are chosen the app uses the full-cancel endpoint `[INF]`.

| Button | Action | Result |
|---|---|---|
| `Cancel selected seats` | Dialog D-07 → `POST /api/cancellations/cancel-seats/` `{pnr, seat_ids, reason}` | Status becomes `PARTIALLY_CANCELLED`; seats freed for others |
| `Keep seats` | Close | — |

---

### SCR-045 Refund History

**Endpoint:** `GET /api/cancellations/refunds/{pnr}/` `[PM]`. **Content:** list of refunds: `refund_number` (mono), `net_refund_amount`, status badge (`REQUESTED`, `APPROVED`, `PROCESSED`, `FAILED` `[PLAN]`), date. Info text under `PROCESSED`: `Refunds may take a few days to reach your account.` `[PROP]` (timing TBD). Empty: `No refunds for this booking.` `[PROP]`.

---

### SCR-050 Profile

**Header:** title `Profile` `[PROP]`; right `Edit` icon. **Content:** avatar with initials, `full_name`, phone and email (from login user object, O-16), gender, date of birth, CNIC (masked `35202-*******-1` `[PLAN]`), emergency contact. Rows: `Saved passengers` → SCR-052; `Settings` → SCR-054.

| Button | Action | Destination |
|---|---|---|
| `Edit` | Open form | SCR-051 |
| `Saved passengers` | — | SCR-052 |
| `Settings` | — | SCR-054 |
| `Log out` | Dialog D-08 → `POST /api/auth/logout/` `{refresh}` | Tokens cleared → SCR-020 |

Guest access redirects to SCR-010. Loading: skeleton; error: GC-07.

---

### SCR-051 Edit Profile

**Fields (Section 5.4):** `Full name`, `Gender`, `Date of birth`, `CNIC / ID number`, `Emergency contact`. Phone and email read-only (change flow Not Specified).

| Button | Action | Result |
|---|---|---|
| `Save changes` | `PATCH /api/accounts/profile/` (O-15) | Snackbar `Profile updated successfully.` `[PM]`; back to SCR-050 |
| `Cancel` / back | If unsaved changes → dialog D-09 | Discard or stay |

---

### SCR-052 Saved Passengers

**Endpoint:** `GET /api/accounts/saved-passengers/` `[PM]`. **Content:** rows with name, gender, age, masked ID. Header right: `+` icon (`Add passenger`). Swipe-to-delete (reveals `Delete`) or overflow menu `Edit` / `Delete`. Empty: `No saved passengers yet.` / `Add people you travel with to book faster.` `[PROP]` with `Add passenger`.

| Element | Action | Result |
|---|---|---|
| `Add passenger` | Open form | SCR-053 (create) |
| Row tap / `Edit` | Open form | SCR-053 (edit) |
| `Delete` | Dialog D-10 → `DELETE /api/accounts/saved-passengers/{id}/` | Snackbar `Saved passenger deleted.` `[PM]` |

---

### SCR-053 Add / Edit Saved Passenger

Fields: `Full name`, `Gender`, `Age`, `CNIC / ID number` (Section 5.5). `Save` → `POST` (create) `[PM]` / `PATCH /api/accounts/saved-passengers/{id}/` `[BP]` (edit); success `Passenger saved successfully.` `[PM]`.

---

### SCR-054 Settings

| Row | Options | Default | Effect |
|---|---|---|---|
| `Language` | `English`, `اردو` | Device language if supported, else English `[PROP]` | Switches locale immediately; Urdu uses RTL layout |
| `Theme` | `System`, `Light`, `Dark` | `System` `[PROP]` | Switches theme tokens immediately |
| `Notifications` | Not Specified (O-18) | — | — |
| `About` | App version, build | — | Read-only |
| `Delete account` | Not Specified (O-17) | — | — |
| `Log out` (Passenger) | Dialog D-08 | — | Clears session |

---

### SCR-060 Routes & SCR-061 Terminals

**SCR-060 Routes:** `GET /api/routes/` `[PM]`; tabs `Routes` / `Terminals`. Route cards: `code`, `name` (e.g. `Lahore to Islamabad M2`), distance `375 km`, stops count. Tap opens a sheet with ordered stops (`GET /api/routes/{id}/`) and a button `Search trips` which opens SCR-022 pre-filled (Needs Confirmation). **SCR-061 Terminals:** terminal name, code, city, address; search field; filter by city; optional `Open in Maps` using stored latitude/longitude `[INF]`. States: loading, empty (`No routes available.`), error, offline.

---

### SCR-070 More / Help Menu

Rows: `Profile` (or `Log in` for guests), `Settings`, `FAQ`, `Contact support`, `Terms & Refund Policy`, `About` `[PROP]`.

**SCR-071 FAQ:** expandable question list, content TBD. **SCR-072 Contact Support:** phone, email, support hours — **Not Specified**; buttons `Call` and `Email` open the dialer/mail app. **SCR-073 Terms & Refund Policy:** terms text (TBD) and a live refund-tier table from `GET /api/cancellations/policies/` `[PM]` (`Advance Cancellation (>24h)` 90%, `Standard Cancellation (6-24h)` 50%, `Late Cancellation (<6h)` 0%).

---

## 4. Every Interactive Element — Global Patterns

Per-screen elements are in Section 3. These rules apply app-wide:

| Element type | Behaviour |
|---|---|
| Buttons | Min 48 dp touch target; disabled when invalid or loading; double-tap guarded |
| Text fields | Focus highlight teal; error text in crimson below the field; clear (×) icon on search fields |
| Password fields | Obscured by default; eye icon toggles |
| Dropdown / select | Bottom sheet list on mobile |
| Date picker | Material picker; past dates disabled for travel date; DOB disallows future dates |
| Segmented control | Single select; selected = primary fill |
| Switches | Used only in Settings if added later; none in v1 |
| Tabs | Tap or swipe; selection persisted per session |
| Cards | Whole card tappable where a destination is defined |
| Pull-to-refresh | On Home, Results, Seat Selection, My Bookings, Routes |
| Infinite scroll | Results and My Bookings; footer spinner while loading next page |
| Swipe actions | Saved passenger row: swipe to reveal `Delete` |
| Long-press | Not used in v1 (Not Specified) except PNR text: long-press copies |
| Expand/collapse | FAQ items, receipt block, selected-seats sheet |
| Back button (Android) | Behaves as app-bar back; in wizard it triggers the exit dialog; on root tabs, second press within 2 s exits `[PROP]` |
| Floating action button | None |
| Side drawer | None (bottom nav used) |

---

## 5. Forms and Input Fields

Common rules: inputs trimmed; errors appear on blur and on submit; submit button disabled until all required fields are valid; keyboards matched to type; all messages localised.

### 5.1 Login

| Field | Label / placeholder | Type | Required | Validation | Error message `[PROP]` |
|---|---|---|---|---|---|
| identifier | `Phone or email` / `+923001234567 or name@example.com` | text (email/phone keyboard) | Yes | Valid phone (regex `^[+]?[\d\s-]{10,20}$` `[BP]`) or email | `Enter a valid phone number or email.` |
| password | `Password` | obscured text | Yes | Non-empty | `Enter your password.` |

### 5.2 Register

| Field | Label / placeholder | Required | Rules | Error `[PROP]` |
|---|---|---|---|---|
| full_name | `Full name` | Yes | Min 2 chars | `Enter your full name.` |
| phone | `Phone number` / `03XX XXXXXXX` | Yes | Valid Pakistani mobile; normalised to `+92…`; unique | `Enter a valid mobile number.` |
| email | `Email (optional)` | No | Valid email if filled; unique | `Enter a valid email address.` |
| gender | `Gender` | Yes | `MALE`/`FEMALE`/`OTHER` | `Select your gender.` |
| password | `Password` | Yes | Min 8, ≥1 letter, ≥1 digit (O-11) | `Use at least 8 characters with a letter and a number.` |
| confirm | `Confirm password` | Yes | Equals password (client-only) | `Passwords don't match.` |
| terms | `I agree to the Terms & Privacy Policy` | Yes | Checked | `Please accept the terms to continue.` |

### 5.3 Booking — contact and passengers `[BP]`

| Field | Required | Rules | Error `[PROP]` |
|---|---|---|---|
| Contact `passenger_name` | Yes | Min 2 chars | `Enter the contact name.` |
| Contact `passenger_phone` | Yes | `^[+]?[\d\s-]{10,20}$` | `Enter a valid phone number.` |
| Contact `passenger_email` | No | Valid email | `Enter a valid email address.` |
| Per-seat `passenger_name` | Yes | Min 2 chars | `Enter passenger name.` |
| Per-seat `gender` | Yes | `MALE/FEMALE/OTHER`; forced `FEMALE` on female-restricted seats | `Select gender.` |
| Per-seat `age` | No | Integer 1–120 | `Enter an age between 1 and 120.` |
| Per-seat `cnic_or_id` | Yes (when `cnic_required`) | `^(\d{5}-\d{7}-\d\|\d{13}\|(?=.*\d)[A-Za-z0-9]{6,20})$` — CNIC `35202-1234567-1` / `3520212345671` or passport-style ID of 6–20 alphanumerics with ≥1 digit | `Enter a valid CNIC (13 digits) or ID number.` |
| `Promo code` | No | Uppercased; validated on `Apply` | `This promo code isn't valid.` |

Submit: `Confirm & Proceed to Payment`. Reset: leaving the screen after confirming unlock clears the form.

### 5.4 Edit Profile

`Full name` (min 2), `Gender` (selector), `Date of birth` (picker, not in future), `CNIC / ID number` (same rule as above), `Emergency contact` (phone regex). Submit `Save changes`; cancel `Cancel`.

### 5.5 Saved Passenger

`Full name` (min 2), `Gender`, `Age` (1–120), `CNIC / ID number`. Submit `Save`.

### 5.6 OTP, Reset, PNR, Cancel reason

OTP: 6 numeric digits. Reset: code 6 digits + password rules as 5.2. PNR: 8 uppercase alphanumerics `[INF]` (format Needs Confirmation). Cancel reason: free text, max 250 chars `[PROP]`.

---

## 6. Navigation

### 6.1 Launch and auth routing

```
Splash (SCR-001)
 ├─ app version too old ───────────────► Update Required (SCR-003)
 ├─ first run & onboarding enabled ────► Onboarding (SCR-002) ─► Home
 └─ otherwise ─────────────────────────► Home (SCR-020)   [guest or logged-in]

Guest taps a protected action (Hold Seats, My Bookings, Profile, Saved Passengers)
 └─► Login (SCR-010, with return-to) ─► original destination after success
```

### 6.2 Screen-to-screen map

```
HOME TAB   SCR-020 ─► SCR-021 (pick) ─► SCR-020
           SCR-020 ─► SCR-022 ─► SCR-023 (sheet)
           SCR-022 ─► SCR-030 ─► SCR-031 ─► SCR-032 ─► SCR-033 ─► SCR-034
                                                           └──► SCR-041
ROUTES TAB SCR-060 ⇄ SCR-061 ;  SCR-060 ─► SCR-022
BOOKINGS   SCR-040 ─► SCR-041 ─► SCR-042 | SCR-043 | SCR-044 | SCR-045 | SCR-032
           SCR-040 ─► SCR-046 ─► SCR-041
MORE TAB   SCR-070 ─► SCR-050 ─► SCR-051 | SCR-052 ─► SCR-053
           SCR-070 ─► SCR-054 | SCR-071 | SCR-072 | SCR-073
AUTH       SCR-010 ⇄ SCR-011 ─► SCR-012 ─► SCR-010
           SCR-010 ─► SCR-013 ─► SCR-014 ─► SCR-010
```

### 6.3 Navigation rules

| Topic | Rule |
|---|---|
| Bottom navigation | Four tabs (GC-02), each keeping its own back stack; re-tapping the active tab pops to its root |
| Top navigation | Standard app bar with back arrow (GC-01); no drawer |
| Back from wizard | Triggers D-04 (release seats) from Steps 1–2 once a lock exists; from Step 3 triggers D-06 |
| Modal navigation | Bottom sheets: SCR-023, selected-seats sheet, saved-passenger picker, location picker (full-screen route) |
| Redirects | Logged-in users opening SCR-010/011/013 are redirected to SCR-020 |
| Auth-required screens | Holding seats and the booking wizard (SCR-031–034), SCR-040–046, SCR-050–053. Public: SCR-001–003, SCR-020–023, SCR-030 (view and select only), SCR-060–061, SCR-070–073, SCR-054 language/theme |
| Unauthorized access | Guest → SCR-010 with return-to; session expiry → D-01 then SCR-010; non-customer role → rejected at login (CD-03) |
| Deep links | `…/checkout/return?session_id=…&pnr=…` resumes SCR-034 `[BP]` (scheme/host O-20). Unknown links open Home |
| Wizard state | Selected seats, lock token, `locked_until`, PNR persisted locally so the wizard survives backgrounding/process death |

---

## 7. User Flows

### 7.1 New user registration
1. SCR-020 → `Log in` → SCR-010 → `Create account` → SCR-011.
2. Fill form → `Create account` → `POST /api/auth/register/` → SCR-012.
3. Enter 6-digit code → `POST /api/auth/verify-otp/` → success snackbar → SCR-010 with identifier pre-filled.
4. Enter password → `Log in` → tokens stored → return-to or SCR-020.

### 7.2 Login
SCR-010 → enter identifier and password → `Log in` → success → return-to or SCR-020. Unverified → D-02 → SCR-012. Locked → banner.

### 7.3 Forgot password
SCR-010 → `Forgot password?` → SCR-013 → `Send code` → SCR-014 → code + new password → `Reset password` → SCR-010.

### 7.4 Search and book (main journey)
1. SCR-020: choose From, To, optional date/class → `Search buses`.
2. SCR-022: filter/sort → `Select Seats` on a trip.
3. SCR-030: set gender, tap seats (≤ 6) → `Hold Seats (10 min)` (guests log in first and return here, see 7.4.1) → lock (countdown starts).
4. SCR-031: contact, passenger details, optional promo → `Confirm & Proceed to Payment` → booking `PENDING` with PNR.
5. SCR-032: review → `Pay with …` → SCR-033 gateway.
6. SCR-034: verify payment → `CONFIRMED` → tickets + receipt → `Download PDF Pass` / `Done`.

### 7.4.1 Guest tries to book (login gate)
1. Guest searches and opens SCR-030 (allowed) and selects seats.
2. Guest taps `Hold Seats (10 min)` → SCR-010 with banner `Log in to hold your seats and continue booking.`
3. **Has an account:** logs in → returns to SCR-030 with selection restored → taps `Hold Seats (10 min)`.
4. **No account:** `Create account` → SCR-011 → SCR-012 (OTP) → SCR-010 → returns to SCR-030 as in step 3.
5. If a selected seat was taken meanwhile it is removed with a snackbar and the map is refreshed.

### 7.5 Hold expires during booking
Countdown reaches 00:00 on SCR-031 → D-05 → SCR-030 with a refreshed map; selection cleared.

### 7.6 Resume an interrupted booking
App killed with an active hold → next launch SCR-020 shows the resume banner (`GET /api/bookings/active-lock/` customers only, since holding requires login) → `Continue booking` → SCR-031 with remaining time.

### 7.7 Pay later from Booking Detail
SCR-040 → open a `PENDING` booking → `Pay now` → SCR-032 → as 7.4 step 5–6, until `expires_at`.

### 7.8 View ticket / PDF
SCR-040 → SCR-041 → `View tickets` → SCR-042 → `Download PDF Pass`.

### 7.9 Cancel whole booking
SCR-041 → `Cancel booking` → SCR-043 (estimate) → optional reason → `Cancel booking` → D-07 → API → SCR-041 shows `CANCELLED` + refund number.

### 7.10 Cancel specific seats
SCR-041 → `Cancel seats` → SCR-044 → tick seats (live estimate) → `Cancel selected seats` → D-07 → status `PARTIALLY_CANCELLED`.

### 7.11 Profile and saved passengers
SCR-070 → `Profile` → `Edit` → `Save changes`. SCR-050 → `Saved passengers` → `+` → fill → `Save`; swipe to delete → D-10.

### 7.12 Change language / theme
SCR-054 → `Language` → `اردو` → UI flips to RTL immediately; `Theme` → `Dark`.

### 7.13 Logout
SCR-050/054 → `Log out` → D-08 → `POST /api/auth/logout/` → clear tokens → SCR-020 as guest. Local clearing happens even if the request fails.

### 7.14 Account deletion
**Not Specified (O-17).**

---

## 8. Popups, Modals, Dialogs & Bottom Sheets

All dialogs: back button = dismiss (equivalent to the safe/secondary option) unless stated; outside tap = dismiss except D-01, D-05 which are non-dismissible.

| ID | Trigger | Title | Body `[PROP]` | Buttons → action |
|---|---|---|---|---|
| D-01 | Refresh token fails (401) | `Session expired` | `Your session has expired. Please log in again.` | `Log in` → SCR-010 (return-to kept) |
| D-02 | Login for unverified account | `Verify your account` | `Your account isn't verified yet. Enter the code we sent you.` | `Verify now` → SCR-012; `Cancel` → close |
| D-03 | Back from SCR-012 | `Leave verification?` | `You'll need to verify your number before you can log in.` | `Stay` ; `Leave` → SCR-010 |
| D-04 | Back from SCR-030/031 with lock | `Release your seats?` | `Your held seats will be released for other passengers.` | `Keep seats` ; `Release` → `POST /api/bookings/unlock-seats/` then back; loading spinner on `Release`; on failure snackbar and still leave (lock expires on its own) |
| D-05 | Countdown hits 00:00 | `Your 10-minute seat hold expired` `[BP]` | `Please select your seats again.` | `Select seats again` → SCR-030 |
| D-06 | Back or `Cancel booking` on SCR-032 | `Leave payment?` | `Your booking will stay pending until it expires. You can pay later from My Bookings.` | `Stay` ; `Leave` → SCR-020; `Cancel booking` (secondary) → cancel API |
| D-07 | Confirm cancel (SCR-043/044) | `Cancel booking?` / `Cancel selected seats?` | `This can't be undone. You'll receive PKR 1,890 as a refund.` (amount from estimate; `0` variant: non-refundable warning) | `Keep` ; `Cancel booking` (destructive) → API; spinner; on error inline banner in dialog |
| D-08 | `Log out` | `Log out?` | `You'll need to log in again to see your bookings.` | `Cancel` ; `Log out` |
| D-09 | Leave form with edits | `Discard changes?` | `Your changes won't be saved.` | `Keep editing` ; `Discard` |
| D-10 | Delete saved passenger | `Delete passenger?` | `Remove Sara Khan from saved passengers?` | `Cancel` ; `Delete` → API |

**Bottom sheets:** SCR-023 filters (Apply/Reset), selected-seats sheet, saved-passenger picker (list + `Cancel`), bus-class selector, date picker (Material). Sheets dismiss by drag-down, outside tap or back.

---

## 9. Notifications & Messages

Policy: show localised app strings keyed by error `code`; backend `message` only as fallback. Backend messages below are the exact `[PM]` strings.

### 9.1 Success messages

| Trigger | Text | Source |
|---|---|---|
| Registration | `Registration successful. Please verify your OTP.` | `[PM]` |
| OTP verified | `OTP verified successfully. Account is now active.` | `[PM]` |
| Login | `Login successful.` | `[PM]` |
| Logout | `Logged out successfully.` | `[PM]` |
| Reset code sent | `Password reset OTP dispatched.` | `[PM]` |
| Password reset | `Password reset successful.` | `[PM]` |
| Profile saved | `Profile updated successfully.` | `[PM]` |
| Passenger saved | `Passenger saved successfully.` | `[PM]` |
| Passenger deleted | `Saved passenger deleted.` | `[PM]` |
| Seats held | `Successfully locked 1 seat(s) for 10 minutes.` (UI: `Seats held for 10 minutes.`) | `[PM]` / `[PROP]` |
| Booking created | `Booking created with PNR PK8F3W9X in PENDING state.` (UI: `Booking created.`) | `[PM]` / `[PROP]` |
| Payment confirmed | `Payment successfully captured. Booking confirmed.` (UI: `Booking confirmed`) | `[PM]` / `[PROP]` |
| Booking cancelled | `Booking PK8F3W9X successfully cancelled.` | `[PM]` |
| PNR copied | `PNR copied` | `[PROP]` |

### 9.2 Error / warning / info messages `[PROP]`

| Situation | Text |
|---|---|
| Offline | `No internet connection. Check your connection and try again.` |
| Server error | `Something went wrong on our side. Please try again.` |
| Timeout | `The request took too long. Please try again.` |
| Rate limit | `Too many requests. Please wait a moment and try again.` |
| Wrong credentials | `Incorrect phone/email or password.` |
| Account locked | `Too many failed attempts. Try again in 15 minutes.` |
| Invalid OTP | `Invalid or expired code. Please try again.` |
| Seat taken | `Sorry, one or more seats were just taken. Please choose other seats.` |
| Gender guard | Backend message verbatim, e.g. `Seat 1B cannot be selected for a male passenger because adjacent seat 1A is already booked by a female passenger.` `[PM]` |
| Max seats | `You can select up to 6 seats.` |
| Login to book | `Log in to hold your seats and continue booking.` |
| Hold expiring | `Your seats will be released in 2 minutes.` (warning at 02:00) |
| Hold expired | `Your 10-minute seat hold expired` `[BP]` |
| Booking cutoff | `Online booking for this trip has closed.` |
| Booking expired | `This booking has expired. Please search again.` |
| Payment not completed | `Payment was not completed` |
| Payment pending | `We're still confirming your payment` |
| Update required | `Please update SafarLine to continue.` |

### 9.3 Empty-state messages `[PROP]`
`No buses found for this route.` · `No bookings yet.` · `No upcoming bookings.` · `No saved passengers yet.` · `No refunds for this booking.` · `No routes available.` · `No locations match "…".`

### 9.4 Push / in-app notifications
Not in v1 (O-18). SMS/email are sent by the backend (booking confirmation, receipt, cancellation, departure reminder T-2 h `[PLAN]`); the app does not render them.

---

## 10. Loading, Empty, Error & Edge Cases

### 10.1 Global behaviour

| Situation | What the user sees | Actions available |
|---|---|---|
| Loading | Skeleton (GC-08) matching layout; never a blank screen | Wait; back |
| Empty / no results | Illustration + message + a next step button | Change search, clear filters |
| No internet | GC-06 banner; cached data where available; write actions blocked with snackbar | Retry on reconnect (auto-refresh when connectivity returns) |
| Server error (5xx) | GC-07 or banner `Something went wrong…` | `Try again` |
| Timeout | `The request took too long…` | `Try again` |
| Invalid input | Field-level error text | Fix and resubmit |
| Expired session (401) | Silent refresh once; if it fails → D-01 | `Log in` |
| Account locked / rate limit (429) | Banner with wait message | Wait |
| Duplicate data (phone/email exists) | Field error | Change value or log in |
| Missing data (deleted trip/booking) | `Not found` view | Go back |
| Failed operation | Message + keep entered data | Retry |
| Retry behaviour | Idempotent reads retried automatically up to 2 times with backoff; writes are **never** auto-retried unless an idempotency key is confirmed (O-13) | — |

### 10.2 Booking-specific edge cases

| Case | Behaviour |
|---|---|
| Another user takes a seat before hold | 409 → message, map refresh |
| Hold expires while offline | On reconnect/resume compare `locked_until` to server time → D-05 |
| App backgrounded for >10 min | On resume recompute remaining time; if ≤0 → D-05 |
| Device clock wrong | Use server time offset captured from response `Date` header `[INF]` |
| Payment succeeded after booking expired | Server decides; app shows the server's booking status; refund path is a backend concern (Needs Confirmation) |
| Duplicate tap on pay | Button locked while request is in flight |
| Wallet/redirect returns without result | Treated as unknown → verification on SCR-034 |
| Departure within cutoff | Lock rejected with cutoff message |
| Single remaining active seat | `Cancel seats` hidden; only `Cancel booking` |

---

## 11. Settings & Account Management

| Setting / feature | Location | Default | Options | Effect |
|---|---|---|---|---|
| Profile view/edit | SCR-050/051 | — | Fields in 5.4 | Updates profile |
| Password change (logged in) | **Not Specified** | — | — | Use Forgot password as workaround |
| Security | **Not Specified** | — | — | — |
| Notifications | **Not Specified** (O-18) | — | — | — |
| Language | SCR-054 | Device/English | English, اردو | Locale + RTL |
| Theme | SCR-054 | System | System/Light/Dark | Theme tokens |
| Privacy / permissions | **TBD** | — | — | Camera not needed; notification permission only if push added; storage for PDF via share sheet |
| Connected accounts | **Not Specified** | — | — | — |
| Logout | SCR-050/054/070 | — | — | Clears tokens |
| Account deletion | **Not Specified** (O-17) | — | — | — |

---

## 12. Roles & Permissions

The app has **one user type: the customer** (CD-03). A visitor is either a Guest (not logged in) or a Customer (logged in). An unverified customer cannot log in and is treated as a Guest until the OTP is verified.

| Capability | Guest | Customer (logged in) |
|---|---|---|
| View Home, popular routes, search, results | ✅ | ✅ |
| View routes, terminals, FAQ, contact, terms | ✅ | ✅ |
| View seat map and select seats | ✅ | ✅ |
| **Hold seats** (`Hold Seats (10 min)`) | ❌ → Login (CD-02) | ✅ |
| Passenger details, coupon, create booking | ❌ | ✅ |
| Pay with Stripe | ❌ | ✅ |
| Tickets, PDF pass, receipts | ❌ | ✅ own bookings only |
| My Bookings list, booking detail, PNR lookup | ❌ (login prompt) | ✅ own bookings only |
| Refund estimate, cancel booking/seats, refund history | ❌ | ✅ own bookings only |
| Profile, saved passengers | ❌ | ✅ |
| Language / theme | ✅ | ✅ |
| Log out | n/a | ✅ |
| Staff, agent, conductor, operator or admin features | ❌ none | ❌ none |

**Permission-denied behaviour:** a guest who reaches a protected action is sent to SCR-010 with a return-to; a `401` triggers one token refresh and then D-01; a `403` or an attempt to open someone else's booking shows `We couldn't find a booking with that PNR.` or `You don't have permission to do that.` `[PROP]`. Hidden UI: account rows are replaced by `Log in` for guests. Read-only: ticket and receipt screens.

---

## 13. Data & Dynamic Content

| Content | Type | Depends on | UI effect |
|---|---|---|---|
| Logo, legend labels, trust highlights, FAQ | Static | Locale | Fixed copy |
| Remote config (limits, fees, gateways, currency) | Dynamic (app-config) | Backend | Drives max seats, lock minutes, pay methods, CNIC requirement |
| Popular routes, trips, fares, seats left | Dynamic | Backend, time | Refreshed on pull/refocus |
| Seat statuses, gender flags | Real-time | Other users, user's gender | Seat colours/tap rules change; auto-refresh every 30 s |
| Lock countdown | Calculated | `locked_until`, server offset | Colour change at < 120 s |
| Fare summary (discount, tax, fee, net) | Calculated by server | Coupon, config | Displayed only, never computed on device |
| Dynamic/peak fare `[PM]` | Dynamic | Occupancy rules | Higher fare shown; optional `Peak pricing` tag (Needs Confirmation) |
| Booking status badges | Dynamic | Payment/cancellation | Action buttons change (see SCR-041) |
| Refund estimate | Calculated by server | Hours before departure | SCR-043/044 numbers |
| Profile, saved passengers | User-generated | Auth | Autofill source |
| Tickets/QR | Dynamic | Booking confirmed, not cancelled | QR hidden for cancelled seats |
| Language/theme | User preference | Settings | App-wide rebuild |

---

## 14. API / Backend Interactions

All responses use the envelope `{success, message, data}` or `{success:false, error:{code, message, details}}` `[BP]`. The Dio layer unwraps `data`. Auth = `Authorization: Bearer <access>`; a 401 triggers one `POST /api/auth/refresh/` then a retry of the original request. Note: `[PM]` shows refresh returning `{access, refresh}` without the envelope — handle both.

| User action | Endpoint | Auth | Sends | UI uses | Errors → UI |
|---|---|---|---|---|---|
| App start | `GET /api/app-config/` | No | — | Limits, fees, gateways | Use cache |
| Register | `POST /api/auth/register/` | No | phone, email?, password, full_name, gender, role | `user`, (dev `otp_debug`) | field errors / duplicate |
| Verify OTP | `POST /api/auth/verify-otp/` | No | identifier, otp_code, purpose | message | invalid/expired |
| Login | `POST /api/auth/login/` | No | identifier, password | `tokens`, `user` | wrong creds, locked, unverified |
| Refresh | `POST /api/auth/refresh/` | No | refresh | new tokens | → D-01 |
| Logout | `POST /api/auth/logout/` | Yes | refresh | — | ignored |
| Reset request / confirm | `POST /api/auth/password-reset-request/`, `…-confirm/` | No | identifier (+ otp_code, new_password) | message | invalid code |
| Profile | `GET/PATCH /api/accounts/profile/` | Yes | profile fields | profile | field errors |
| Saved passengers | `GET/POST /api/accounts/saved-passengers/`, `PATCH/DELETE …/{id}/` | Yes | full_name, gender, age, cnic_id_number | list | field errors |
| Terminals / routes | `GET /api/routes/terminals/`, `GET /api/routes/`, `GET /api/routes/{id}/` | No | page, filters | lists | GC-07 |
| Popular routes | `GET /api/search/popular/` | No | — | cards | hide section |
| Search trips | `GET /api/search/trips/` | No | origin, destination, date, bus_type, departure_window, max_price, sort_by, page, page_size | `trips[]`, `total_results` | GC-07 |
| Seat map | `GET /api/search/trips/{id}/seat-map/` | No | from_stop, to_stop | seats | GC-07 |
| Lock seats | `POST /api/bookings/lock-seats/` | Yes | trip_id, from_stop, to_stop, seat_ids, seat_genders, lock_duration_minutes | lock_token, locked_until | 409, 400 guard, 429 |
| Unlock | `POST /api/bookings/unlock-seats/` | Yes | lock_token | released count | ignored |
| Active lock | `GET /api/bookings/active-lock/` | Yes | — | resume banner | none |
| Validate coupon | `POST /api/promotions/validate-coupon/` | Yes | code, gross_amount, passenger_phone | discount, tax, fee, net | invalid code |
| Create booking | `POST /api/bookings/create/` | Yes | see 5.3 | pnr, amounts, expires_at | validation, lock expired |
| Initiate payment | `POST /api/payments/initiate/` | Yes | pnr + method fields (O-02) | checkout_url / client_secret | `We couldn't start the payment…` |
| Verify session | `POST /api/payments/verify-stripe-session/` | Yes | session_id | payment, receipt | continue polling |
| Poll booking | `GET /api/bookings/{pnr}/` | Yes | — | status | timeout state |
| Tickets / PDF | `GET /api/tickets/booking/{pnr}/`, `GET /api/tickets/{no}/pdf/` | Yes | — | tickets, PDF | GC-07 |
| Receipt | `GET /api/payments/booking/{pnr}/`, `GET /api/payments/receipt/{no}/` | Yes | — | receipt | hide block |
| My bookings | `GET /api/bookings/?page=&page_size=` | Yes | — | list | GC-07 |
| Policies | `GET /api/cancellations/policies/` | No | — | tiers | hide table |
| Estimate | `POST /api/cancellations/estimate/` | Yes | pnr, seat_ids | breakdown | `Couldn't calculate your refund.` |
| Cancel booking / seats | `POST /api/cancellations/cancel-booking/`, `…/cancel-seats/` | Yes | pnr, (seat_ids), reason | status, refund | inline error in dialog |
| Refunds | `GET /api/cancellations/refunds/{pnr}/` | Yes | — | refunds | empty state |

Retry: reads auto-retry twice; writes only on user action. Loading and success/failure UI are as defined per screen in Section 3. Per CD-02/CD-03/CD-05 every booking, payment, ticket, receipt, cancellation and account endpoint requires a logged-in customer, and the backend must enforce ownership. Several `[PM]` requests show no Authorization header today and must be changed.

---

## 15. Complete UI Text Inventory

**Legend:** `[BP]/[PM]` = from sources; everything else `[PROP]`.

### 15.1 Titles & navigation
`SafarLine` · `Home` · `Routes` · `My Bookings` · `More` · `Log in` · `Create account` · `Verify your number` · `Reset password` · `Set new password` · `Select seats` · `Passenger details` · `Payment` · `Booking confirmed` · `Your tickets` · `Cancel booking` · `Refund details` · `Find booking` · `Profile` · `Edit profile` · `Saved passengers` · `Settings` · `FAQ` · `Contact support` · `Terms & Refund Policy`

### 15.2 Labels & placeholders
`Phone or email` · `Password` · `Confirm password` · `Full name` · `Phone number` · `Email (optional)` · `Gender` (`Male`, `Female`, `Other`) · `Age (optional)` · `CNIC / ID number` · `Date of birth` · `Emergency contact` · `From` · `To` · `Date` · `Any date` · `Bus class` (`Any`, `Standard AC`, `Executive`, `Luxury`, `Sleeper`) · `Select origin` · `Select destination` · `Search city or terminal` · `Promo code` · `PNR` · `Reason (optional)` · `Selecting seats for:` `[BP]` · `Front Entrance` `[BP]` · `Driver` `[BP]` · `Lower deck` · `Upper deck` · `Fare` · `Discount` · `Tax` · `Service fee` · `Total` · `Total payable` · `Total paid`

### 15.3 Status & seat text
`Available` · `Selected` · `Female-only` · `Booked` · `Blocked` · `Sold Out` `[BP]` · `{n} seats left` `[BP]` · `Female-Only (adjacent to female passenger)` `[BP]` · Booking/ticket statuses: `Confirmed`, `Pending`, `Cancelled`, `Partially cancelled`, `Expired`, `Refunded`, `Completed`, `Issued`, `Boarded`

### 15.4 Buttons
`Log in` · `Create account` · `Forgot password?` · `Verify` · `Resend code` · `Change number` · `Send code` · `Reset password` · `Search buses` · `Select Seats` `[BP]` · `Hold Seats (10 min)` `[BP]` · `Confirm & Proceed to Payment` `[BP]` · `Pay with Stripe` `[BP]` · `Apply` · `Remove` · `Change Seats` `[BP]` · `Download PDF Pass` `[BP]` · `View tickets` · `View booking` · `View receipt` · `Pay now` · `Cancel booking` · `Cancel seats` · `Cancel selected seats` · `Keep booking` · `Keep seats` · `Find booking` · `Save changes` · `Save` · `Add passenger` · `Edit` · `Delete` · `Log out` · `Done` · `Try again` · `Check again` · `Continue booking` · `Update now` · `Next` · `Skip` · `Get started` · `Apply` · `Reset` · `Clear all` · `Search again`

### 15.5 Section headings
`Popular routes` · `Primary contact` · `Passenger {n}` / `Seat 1A` · `Fare summary` · `Selected seats` · `Receipt` · `Refund estimate` · `Refund history`

### 15.6 Dialog, error, success, empty text
See Sections 8, 9 (complete wording).

### 15.7 Tooltips
`Female-Only (adjacent to female passenger)` `[BP]` · CNIC helper `13 digits, e.g. 35202-1234567-1` `[PROP]` · Promo helper `Enter a code to get a discount` `[PROP]`

---

## 16. Button & Action Inventory

| Screen | Element | Visible text/icon | Action | Result | Destination | Conditions |
|---|---|---|---|---|---|---|
| SCR-002 | Button | `Next` | Next slide | Slide changes | Next slide | Slides 1–2 |
| SCR-002 | Text button | `Skip` | End onboarding | Marked seen | SCR-020 | Always |
| SCR-002 | Button | `Get started` | End onboarding | Marked seen | SCR-020 | Last slide |
| SCR-003 | Button | `Update now` | Open store | External | Store | Version too old |
| SCR-010 | Button | `Log in` | Login API | Tokens stored | Return-to/SCR-020 | Fields filled |
| SCR-010 | Link | `Forgot password?` | Navigate | — | SCR-013 | Always |
| SCR-010 | Link | `Create account` | Navigate | — | SCR-011 | Always |
| SCR-010 | Icon | eye | Toggle password | Show/hide | Same | Always |
| SCR-011 | Button | `Create account` | Register API | OTP sent | SCR-012 | Form valid |
| SCR-011 | Link | `Log in` | Navigate | — | SCR-010 | Always |
| SCR-011 | Link | `Terms & Privacy Policy` | Open terms | — | SCR-073 | Always |
| SCR-012 | Button | `Verify` | Verify API | Account active | SCR-010 | 6 digits |
| SCR-012 | Button | `Resend code` | TBD (O-09) | TBD | Same | Disabled until confirmed |
| SCR-012 | Link | `Change number` | Back to form | Data kept | SCR-011 | Always |
| SCR-013 | Button | `Send code` | Reset request API | Code sent | SCR-014 | Valid identifier |
| SCR-014 | Button | `Reset password` | Reset confirm API | Password changed | SCR-010 | Form valid |
| SCR-014 | Link | `Resend code` | Re-request | Snackbar | Same | After 60 s |
| SCR-020 | Field | `From` | Open picker | — | SCR-021 | Always |
| SCR-020 | Field | `To` | Open picker | — | SCR-021 | Always |
| SCR-020 | Icon | swap ↕ | Swap values | Swapped | Same | Always |
| SCR-020 | Field | `Date` | Open date picker | Date set | Same | Always |
| SCR-020 | Selector | `Bus class` | Open options | Class set | Same | Always |
| SCR-020 | Button | `Search buses` | Validate + search | Results | SCR-022 | From ≠ To |
| SCR-020 | Card | Popular route | Prefill + search | Results | SCR-022 | Data loaded |
| SCR-020 | Button | `Continue booking` | Resume | Wizard restored | SCR-031 | Active lock |
| SCR-020 | Avatar/Button | initials / `Log in` | Account | — | SCR-050 / SCR-010 | By login state |
| SCR-021 | Row | Location | Select | Returns value | SCR-020 | — |
| SCR-022 | Button | `Select Seats` | Open seat map | — | SCR-030 | Seats left > 0 |
| SCR-022 | Icon/chips | Filter | Open filters | — | SCR-023 | Always |
| SCR-022 | Button | `Clear all` | Reset filters | Reload | Same | Filters active |
| SCR-022 | Buttons | `Clear filters`, `Change search` | Reset / go back | — | Same / SCR-020 | Empty state |
| SCR-023 | Button | `Apply` | Apply filters | Reload | SCR-022 | — |
| SCR-023 | Button | `Reset` | Clear sheet | Defaults | Same | — |
| SCR-030 | Tile | Seat | Toggle select | Total updates | Same | Per seat rules |
| SCR-030 | Control | `Male | Female | Other` | Set gender | Re-evaluate seats | Same | Always |
| SCR-030 | Tabs | Decks | Switch deck | — | Same | >1 deck |
| SCR-030 | Dropdown | Per-seat gender | Change | Re-validate | Same | Not locked to Female |
| SCR-030 | Button | `Hold Seats (10 min)` | Lock API (guests are sent to login first) | Hold + timer | SCR-031 (guest: SCR-010, then back to SCR-030) | ≥1 seat |
| SCR-030 | Button | `Change Seats` (when holding) | Unlock API | Hold released | Same | Lock exists |
| SCR-031 | Button | `Confirm & Proceed to Payment` | Create booking | PENDING + PNR | SCR-032 | Form valid, lock live |
| SCR-031 | Dropdown | `Fill from saved passenger` | Autofill | Fields set | Same | Logged in |
| SCR-031 | Buttons | `Apply` / `Remove` | Coupon | Summary updates | Same | Code entered |
| SCR-032 | Button | `Pay with Stripe` | Initiate payment | Checkout | SCR-033 | Booking live |
| SCR-032 | Button | `Pay (sandbox)` | Mock confirm | Confirmed | SCR-034 | Debug only |
| SCR-032 | Link | `Cancel booking` | D-06 | Cancel/expire | SCR-020 | PENDING |
| SCR-032 | Icon | copy | Copy PNR | Snackbar | Same | Always |
| SCR-034 | Button | `Download PDF Pass` | PDF API | PDF opens | Viewer | Confirmed |
| SCR-034 | Button | `View receipt` | Expand | Receipt | Same | Confirmed |
| SCR-034 | Button | `View booking` | Open detail | — | SCR-041 | Confirmed/pending |
| SCR-034 | Button | `Done` | Close wizard | — | SCR-020 | Confirmed |
| SCR-034 | Button | `Try again` | Re-initiate | — | SCR-032 | Failed |
| SCR-034 | Button | `Check again` | Re-poll | — | Same | Timeout |
| SCR-040 | Card | Booking | Open | — | SCR-041 | — |
| SCR-040 | Tabs | `All…Cancelled` | Filter | Reload | Same | Passenger |
| SCR-040 | Icon | search | PNR lookup | — | SCR-046 | Always |
| SCR-040 | Buttons | `Log in`, `Create account` | Auth | — | SCR-010/011 | Guest |
| SCR-046 | Button | `Find booking` | Lookup API | — | SCR-041 | Valid PNR |
| SCR-041 | Button | `Pay now` | Open payment | — | SCR-032 | PENDING, not expired |
| SCR-041 | Button | `View tickets` | Open | — | SCR-042 | CONFIRMED etc. |
| SCR-041 | Button | `Download PDF Pass` | PDF | PDF | Viewer | CONFIRMED |
| SCR-041 | Button | `Cancel booking` | Open | — | SCR-043 | Cancellable |
| SCR-041 | Button | `Cancel seats` | Open | — | SCR-044 | >1 active seat |
| SCR-041 | Button | `Refund details` | Open | — | SCR-045 | Has refund |
| SCR-041 | Icon | share/copy | Copy PNR | Snackbar | Same | Always |
| SCR-042 | Swipe/dots | Tickets | Next ticket | — | Same | >1 ticket |
| SCR-043 | Button | `Cancel booking` | D-07 → API | CANCELLED | SCR-041 | Estimate loaded |
| SCR-043 | Button | `Keep booking` | Close | — | SCR-041 | Always |
| SCR-043 | Link | `View refund policy` | Open | — | SCR-073 | Always |
| SCR-044 | Button | `Cancel selected seats` | D-07 → API | Partial cancel | SCR-041 | ≥1 seat |
| SCR-044 | Button | `Keep seats` | Close | — | SCR-041 | Always |
| SCR-050 | Icon | `Edit` | Open | — | SCR-051 | Passenger |
| SCR-050 | Rows | `Saved passengers`, `Settings` | Open | — | SCR-052/054 | Passenger |
| SCR-050 | Button | `Log out` | D-08 → API | Session cleared | SCR-020 | Passenger |
| SCR-051 | Button | `Save changes` | PATCH profile | Saved | SCR-050 | Form valid |
| SCR-052 | Icon/Button | `+` / `Add passenger` | Open form | — | SCR-053 | Passenger |
| SCR-052 | Swipe/menu | `Edit`, `Delete` | Edit / D-10 | — | SCR-053 / Same | Passenger |
| SCR-053 | Button | `Save` | POST/PATCH | Saved | SCR-052 | Form valid |
| SCR-054 | Rows | `Language`, `Theme` | Change | Applied | Same | Always |
| SCR-060 | Card | Route | Open sheet | — | Sheet → SCR-022 | — |
| SCR-060 | Tabs | `Routes`, `Terminals` | Switch | — | SCR-060/061 | — |
| SCR-070 | Rows | Menu items | Navigate | — | SCR-050/054/071–073 | — |
| SCR-072 | Buttons | `Call`, `Email` | Open dialer/mail | — | External | Contact details TBD |
| All | Bottom nav | Tabs | Switch tab | — | Tab root | Root screens |
| All | Android back | system | Back / dialog | — | Previous | — |

---

## 17. Screen State Matrix

| Screen | Default | Loading | Empty | Error | Success | Disabled | Unauthorized |
|---|---|---|---|---|---|---|---|
| SCR-001 | Logo | Spinner | n/a | Cached config / GC-07 | Route | n/a | n/a |
| SCR-010 | Empty form | Button spinner | n/a | Banner | Navigate | Button until valid | Redirect if logged in |
| SCR-011 | Empty form | Button spinner | n/a | Field errors | → OTP | Button until valid | Redirect if logged in |
| SCR-012 | Empty boxes | Boxes locked | n/a | Shake + text | → Login | Verify until 6 digits | n/a |
| SCR-013/014 | Empty form | Spinner | n/a | Banner | Navigate | Until valid | n/a |
| SCR-020 | Search card | Skeletons | Section hidden | Section error | n/a | Search until valid | Public |
| SCR-022 | Cards | Skeleton cards | No buses found | GC-07 | n/a | `Sold Out` button | Public |
| SCR-030 | Seat grid | Skeleton grid | Map unavailable | GC-07 | Lock → Step 2 | Hold until ≥1 seat | View public; hold needs login |
| SCR-031 | Prefilled form | Spinner | n/a | Field/banner | → Payment | Until valid | Redirect to Login |
| SCR-032 | Summary | Button spinner | n/a | Banner | → Gateway | When expired | Redirect to Login |
| SCR-034 | Verifying | Spinner | n/a | Failed / timeout | Confirmed | n/a | Redirect to Login |
| SCR-040 | List | Skeleton | No bookings | GC-07 | n/a | n/a | Guest prompt |
| SCR-041 | Detail | Skeleton | Not found | GC-07 | n/a | Buttons by status | Redirect to Login |
| SCR-042 | QR pager | Spinner | No tickets | GC-07 | n/a | Cancelled overlay | Redirect to Login |
| SCR-043/044 | Estimate | Spinner | n/a | Inline error | Cancelled | Button until estimate | Redirect to Login |
| SCR-050–053 | Data | Skeleton | No saved passengers | GC-07 | Snackbar | Save until valid | Redirect to Login |
| SCR-054 | Settings | n/a | n/a | n/a | Applied | n/a | Account rows hidden for guests |
| SCR-060/061 | Lists | Skeleton | No routes | GC-07 | n/a | n/a | Public |

---

## 18. Complete User Experience

| Topic | Expected behaviour |
|---|---|
| Action succeeds | Snackbar/inline confirmation and immediate navigation to the natural next screen |
| Action fails | Message explains what happened; entered data is kept; retry available |
| Going back | Wizard back triggers release/leave dialogs; elsewhere returns to the previous screen with state preserved |
| Unsaved changes | Forms show D-09 when leaving with edits |
| App closed/reopened | Splash → Home; resume banner if a hold or pending booking exists; tokens restored from secure storage |
| Session expiration | Silent refresh once; otherwise D-01 and return-to after login |
| Network interruption | GC-06; reads show cached data; writes blocked; auto-refresh on reconnect; countdown keeps running |
| Permission changes | Camera not required; notification permission n/a in v1 |
| Data refresh | Pull-to-refresh; seat map auto-refresh 30 s; booking polling during payment verification |
| Confirmations | Required for: releasing seats, leaving payment, cancelling, logging out, deleting a saved passenger, discarding edits |
| Destructive actions | Cancel booking/seats and delete passenger use red destructive buttons and cannot be undone |
| Security | Tokens only in secure storage; CNIC masked on display; no prices computed on device; `otp_debug` never shown |
| Accessibility | Seat state conveyed by label/icon as well as colour; 48 dp targets; screen-reader labels (`Seat 1A, available`) `[PROP]` |
| Localisation | All strings in English/Urdu; RTL mirroring; numerals and times in tabular figures |

---

## 19. QA / Testable Requirements

| ID | Feature | Precondition | Action | Expected | Alternate / error | Edge cases |
|---|---|---|---|---|---|---|
| TC-01 | Registration | Not registered | Submit valid form | OTP screen; success message | Duplicate phone → field error | `03XX` normalised to `+92`; optional email blank |
| TC-02 | Registration validation | — | Submit with weak password / mismatched confirm / no terms | Button disabled or inline errors | — | Name of 1 char rejected |
| TC-03 | OTP verify | Registered | Enter correct 6 digits | Success message → Login | Wrong code → error, boxes cleared | Expired code; paste; many wrong attempts |
| TC-04 | Login | Verified account | Valid credentials | Home, tokens stored | Wrong password → banner | 5 failures → 15-min lock; unverified → D-02; staff role → rejection |
| TC-05 | Forgot password | Verified account | Request → code + new password | Success → Login with new password | Wrong code | Old password no longer works |
| TC-06 | Session | Logged in | Expire access token | Silent refresh, request retried | Refresh fails → D-01 | Logout blacklists refresh token |
| TC-07 | Search | — | From/To/date | Matching trips listed | No results state | From = To blocked; date empty allowed |
| TC-08 | Filters/sort | Results shown | Apply each filter/sort | List reloads page 1 | — | Pagination continues with filters |
| TC-09 | Seat map | Trip selected | Open seat map | Seats with correct states | Error → retry | Segment: seat booked A→B is free for B→C |
| TC-10 | Gender rules | Seat map shown | Male selects female-only / female-adjacent seat | Seat disabled with tooltip | Female can select | Changing gender deselects invalid seats |
| TC-11 | Max seats | — | Select 7th seat | Toast; not selected | — | Value follows config |
| TC-12 | Hold | Logged in, ≥1 seat selected | `Hold Seats` | Timer from `locked_until`; Step 2 | 409 → message and refresh | Two users, one seat → one succeeds |
| TC-13 | Countdown | Hold active | Wait / background app | Colour change < 2:00; D-05 at 0 | — | Wrong device clock; resume after >10 min |
| TC-14 | Passenger details | Hold active | Fill valid data | Submit enabled | Invalid CNIC/phone/age → inline errors | Female-restricted seat locks gender |
| TC-15 | Saved passenger autofill | Logged in with companions | Pick companion | Fields filled | No companions → picker shows an empty message | — |
| TC-16 | Coupon | Details entered | Apply valid / invalid code | Summary updates / error | Remove restores totals | Expired, min amount, per-user limit |
| TC-17 | Create booking | Valid form, live hold | Confirm | PNR, `PENDING`, `expires_at` | Lock expired → D-05 | Server error keeps form |
| TC-18 | Payment success | `PENDING` booking | Complete gateway payment | Verifying → `CONFIRMED`, tickets, receipt | Cancelled → failed state | Return without result; webhook delay → pending state |
| TC-19 | Payment replay | Paid booking | Re-open return link | Same confirmed state, no duplicate | — | — |
| TC-20 | Tickets | Confirmed | Open tickets / PDF | QR per seat; PDF opens | Cancelled seat shows overlay | Offline cached view |
| TC-21 | Booking list | Logged in | Open tab / filters | Correct bookings and statuses | Empty state | Pagination |
| TC-22 | PNR lookup | Logged in | Enter own PNR | Detail opens | Another customer's or unknown PNR → same not-found message | Lowercase input uppercased |
| TC-23 | Cancel booking | Confirmed, >24 h | Estimate then confirm | 90% policy numbers; status `CANCELLED` | <6 h → 0% warning | Service fee non-refundable; seats reopen in search |
| TC-24 | Partial cancel | ≥2 seats | Cancel one | `PARTIALLY_CANCELLED`; remaining ticket valid | All seats → full cancel | Last active seat hides `Cancel seats` |
| TC-25 | Profile | Logged in | Edit and save | Success message | Validation errors | CNIC masked on view; unsaved → D-09 |
| TC-26 | Saved passengers | Logged in | Add/edit/delete | List updates | Delete confirm | — |
| TC-27 | Offline | No network | Perform any write | Blocked with message | Reads from cache | Reconnect auto-refresh |
| TC-28 | Localisation | — | Switch to Urdu | RTL layout, Urdu strings | — | Seat map orientation stays physically consistent (Needs Confirmation) |
| TC-29 | Version gate | Old version | Launch | Update screen | — | Cached config used when offline |
| TC-30 | Security | — | Tamper price in request / replay lock | Server ignores client price; lock bound to the user | Cancel, estimate or view with no token, or on another customer's booking → rejected | Knowing a PNR alone grants no access |
| TC-31 | Login gate | Guest with seats selected | Tap `Hold Seats` | Login opens with banner; after login returns to seat map with selection restored | Register → OTP → login path returns to the seat map too | Selected seat taken meanwhile → removed with snackbar |
| TC-32 | Customers only | Staff or admin credentials | Log in | Rejected with `This account can't be used in the SafarLine app.`; no tokens kept | — | Registration with a tampered `role` still creates a customer |
| TC-33 | Stripe only | `PENDING` booking | Open payment screen | Only Stripe offered, button `Pay with Stripe` | — | Config listing other gateways is ignored |

---

## 20. Document Control & Next Steps

**Completeness note:** every screen, button, dialog, state and message listed in sources has been covered; items without a source are explicitly tagged `[PROP]`, `[INF]`, `TBD`, `Not Specified` or `Needs Confirmation`. No unspecified backend behaviour has been presented as fact.

**Recommended next steps:**
1. Resolve the remaining Section 0.2 items, especially O-03 (hosted checkout vs native Stripe sheet), O-09 (resend OTP) and O-17 (account deletion), and schedule the backend changes in CD-05.
2. Approve or replace all `[PROP]` copy and get Urdu translations.
3. Freeze the API DTOs (O-04, O-05, O-06, O-14) from the OpenAPI schema.
4. Convert Section 19 into automated widget/integration tests and a manual QA checklist.
5. Produce high-fidelity designs per screen ID using the design tokens in the blueprint.
