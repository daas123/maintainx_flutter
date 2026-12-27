# MaintainX Flutter App (`maintain_x`) — Repo Memory

> **Auto-Update & Cross-Machine Sync Rule:** Before starting work on any machine (Cloud Shell or Home), run `git pull origin main` and read `## 6. Cross-Machine Handoff` + `## 5. Changelog`. Whenever screens, navigation, state (`AppStateProvider`), network services, models, tests, or any code changes are pushed to `main`, update `## 5. Changelog` and `## 6. Cross-Machine Handoff` in this `GEMINI.md` in the same push so both Cloud Shell and your local machine at home stay 100% in sync.

## 1. Tech Stack & Configuration
- **SDK / Packages:** Flutter (`sdk: ^3.9.2`), `provider`, `go_router`, `dio`, `shared_preferences`, `fl_chart`, `google_fonts`, `image_picker`.
- **API Base URL (`lib/core/network/api_service.dart`):** Defaults to `https://maintainx-nodejs.onrender.com/api`; override locally via `--dart-define=API_URL=http://localhost:<PORT>/api`.
- **Network Services (`lib/core/network/`):** `api_service.dart`, `api_endpoints.dart`, `auth_service.dart`, `bill_service.dart`, `committee_service.dart`, `dashboard_service.dart`, `expense_service.dart`, `help_service.dart`, `notice_service.dart`, `payment_service.dart`, `rule_service.dart`.
- **State & Models:** Central `AppStateProvider` (`lib/core/providers/app_state_provider.dart`), models in `lib/models/` (`user_flat.dart`, `committee_member.dart`, `society_event.dart`).

## 2. Navigation & Portal Architecture (`lib/core/router/app_router.dart`)
Two strictly separated shells:
- **Resident Shell (`MainLayout`, `lib/shared/widgets/main_layout.dart`):**
  - Tabs: `/dashboard` (`DashboardScreen`), `/billing` (`BillingScreen`), `/expenses` (`ExpensesScreen`), `/profile` (`ProfileScreen`).
  - Supporting resident routes: `/rules`, `/notices`, `/notice/:title`, `/committee`, `/events`, `/ticket`, `/tickets-history`, `/payment`, `/notifications`, `/flat/:id`, `/bill-detail`, `/expense/:title`.
  - Auth/onboarding routes: `/login`, `/otp`, `/help`, `/verification`, `/search-society`, `/join-flat`.
- **Admin Portal Shell (`AdminLayout`, `lib/features/admin/presentation/widgets/admin_layout.dart`):**
  - Tabs: `/admin/dashboard` (`AdminDashboardScreen`), `/admin/billing` (`AdminBillingScreen`), `/admin/expenses` (`AdminExpensesScreen`), `/admin/controls` (`AdminControlsScreen`: `Approvals`, `Accounts`, `Committee`, `Notices`, `Rules` tabs).

## 3. Critical Invariants & Recent Changes
- **Strict Resident vs Admin View Isolation:**
  - Resident screens (`ExpensesScreen`, `BillingScreen`, `RulesScreen`, `NoticesScreen`) are **strictly read-only** for society management: no `Add Expense`, no `Generate Monthly Bills`, no `Add Rule`/delete, no `+` create notice.
  - `MainLayout` enforces `setAdminMode(false)` on entry, and `AdminDashboardScreen` calls `setAdminMode(false)` before `context.go('/profile')` on avatar/header taps so admin mode never leaks into Resident View.
  - `AdminLayout` syncs `setAdminMode(true)` when `isUserAdmin == true`.
  - Admins switch between portals via Dashboard's `Admin Portal` chip, Profile's Role Switcher (`hasActiveBuildingAdminAccess` — strictly scoped to the currently selected building), `CommitteeScreen`'s `Manage` button, or `AdminDashboardScreen`'s `Resident View` chip.
- **Senior-Friendly Admin Billing (`AdminBillingScreen`):**
  - Displays a 2-card summary (`Pending Dues` vs `Collected`), optional wing breakdown (if >1 wing), month filter chips (when >1 month), and labeled `View` / `Remind` / `Logs` pill buttons.
  - **Generate Bills dialog** reads `AppStateProvider.adminBillingMeta` (`/admin/bills`): shows **only eligible months** (registration month up to current month), locks already-generated months with **`Already Generated`**, auto-selects the latest ungenerated month, collapses the 5-item statutory split under `View Standard Bill Split (Optional)`, and displays `lastBillActionMessage` from backend.
- **Auth Flow (`LoginScreen` -> `OtpScreen`):**
  - Mobile + 4-digit OTP (`0000` authenticates any 10-digit number via `/auth/otp-login`; non-`0000` fails). Users without an approved flat route to `/verification` -> `/search-society` -> `/join-flat`.

## 4. Verification Commands (`test/`)
Run tests (note: `flutter` binary may require running outside sandbox if not in sandbox PATH):
```bash
flutter test test/admin_features_test.dart test/full_interactive_ui_audit_test.dart test/resident_view_isolation_test.dart test/auth_flow_test.dart test/recurring_events_ui_test.dart
```
- `test/resident_view_isolation_test.dart` — verifies Resident View never renders `Add Expense`, `Generate Monthly Bills`, `Add Rule`, or create-notice `+`, and `AdminDashboardScreen` avatar tap clears `isAdminMode`.
- `test/admin_features_test.dart` — Admin Billing simplified dialog, registration-month bounds, duplicate-month lock, status change audit logs, onboarding, flat accounts, Admin Controls.
- `test/full_interactive_ui_audit_test.dart`, `test/auth_flow_test.dart`, `test/recurring_events_ui_test.dart`, `test/models_test.dart`, `test/statutory_bill_screen_test.dart`.

## 5. Changelog (Recent)
- **2026-12-27:** Added Tenant occupancy dual-name support (`tenantName` alongside `ownerName`) in `AuthService.updateFlatOwnerDetails`, `AppStateProvider.updateAdminFlatOwnerDetails`, `FlatAccountsBottomSheet.showEditOwnerDialog` (selecting `Tenant` reveals **Owner & Tenant Details** with `Owner Name` + `Tenant Name`), and `AdminControlsScreen` Accounts tab cards; updated `test/flat_owner_approval_test.dart`.
- **2026-12-27:** Restricted Admin Portal building switching (`AdminAppBarTitle.allowSwitch`) strictly to Home (`AdminDashboardScreen`) and Controls (`AdminControlsScreen`), keeping Billing (`AdminBillingScreen`) and Accounts (`AdminExpensesScreen`) AppBars read-only with active building name. Cleaned up Resident `DashboardScreen` (`Flat <flatNo>` inside `FittedBox` + building name subtitle, no `ADMIN ⚡` badge) and Admin `AdminDashboardScreen` top AppBar (`<buildingName>` on line 1 without `ADMIN ⚡` tag, and granted access role `Chairman` / `Secretary` / `Treasurer` / `Committee Member` / `Admin` on line 2 without flat number or `Building Administrator Console`). Scoped all portal/admin visibility strictly to the currently selected building (`AppStateProvider.hasActiveBuildingAdminAccess` + syncing `_isUserAdmin`/`_isAdminMode` in `fetchFlats()`, `switchActiveFlat()`, and `setFlatsForTest()`), replaced greeting/weather widget on Resident `DashboardScreen` with an active building card, and simplified `ProfileScreen` top card to display only the active building name and conditional portal switch.
- **2026-12-13:** Aligned Resident Billing tab (`BillingScreen`, `BillingSummaryCard`, `PendingBillCard`, `PaidBillCard`) typography, weights, borders, and spacing with the rest of the app (`AppTheme`, `DashboardScreen`, `ExpensesScreen`), and updated `LoginScreen` (single `Send OTP` button, tap-outside/drag keyboard dismissal, removed Quick Test Numbers).
- **2026-12-13:** Aligned Resident Billing tab (`BillingScreen`, `BillingSummaryCard`, `PendingBillCard`, `PaidBillCard`) typography, weights, borders, and spacing with the rest of the app (`AppTheme`, `DashboardScreen`, `ExpensesScreen`), and updated iOS bundle identifier to `com.maintain.maintainx` (`project.pbxproj`, `Info.plist`).
- **2026-12-09:** Redesigned & refactored resident billing (`BillingScreen`, `BillingSummaryCard`, `PendingBillCard`, `PaidBillCard`, `BillingFormatters`, `BillDetailScreen`, `PaymentScreen`, `DashboardScreen`) for senior-friendly readability: split **Total Pending** into **Previous Pending (Overdue)** vs **Current Month**, added **All / Pending / Old Bills** filter bar, per-bill **Pay** buttons, accurate unpaid bill status stamps (`PAYMENT PENDING` / `OVERDUE — UNPAID`), and fixed `AppStateProvider.fetchBills()` crash on `/bills/my` integer `month` / decimal string fields + merged `/payments/my` (`limit: 100`) and `PAID` bills so 2023–2026 history renders completely. Added `test/billing_screen_test.dart` and updated `test/models_test.dart`.
- **2026-12-08:** Wrapped `SwitchListTile` / `ListTile` cards in dedicated `Material` widgets (`AdminExpensesScreen`, `SearchSocietyScreen`) to fix Flutter 3.50+ `ListTile` inside `DecoratedBox` assertions, and updated `test/full_interactive_ui_audit_test.dart` to scroll `SwitchListTile` and close button into view on phone viewport.
- **2026-12-05:** Isolated Resident View from all admin creation/billing controls (`ExpensesScreen`, `BillingScreen`, `RulesScreen`, `NoticesScreen`, `MainLayout`, `AdminDashboardScreen` avatar tap); simplified `AdminBillingScreen` & `Generate Bills` dialog for elderly Secretary/Chairman with registration-month bounds and already-generated month locking; added `resident_view_isolation_test.dart`.

## 6. Cross-Machine Handoff (Cloud Shell <-> Home Local Machine)
- **Last Session:** `2026-12-27` from **Home Local Machine**
- **Live iPhone / Web Preview:** `https://daas123.github.io/maintainx_flutter/` (auto-deployed via `.github/workflows/web-preview.yml` on push to `main`)
- **Backend API:** `https://maintainx-nodejs.onrender.com/api`
- **What Happened:**
  - Added Owner Name + Tenant Name section when Tenant occupancy is selected in `FlatAccountsBottomSheet.showEditOwnerDialog` (`AuthService`, `AppStateProvider`, `AdminControlsScreen`).
  - Restricted Admin building switcher to `AdminDashboardScreen` and `AdminControlsScreen` (`AdminAppBarTitle.allowSwitch: false` on `AdminBillingScreen` and `AdminExpensesScreen`).
  - Cleaned up Resident `DashboardScreen` (`Flat <flatNo>` + building name) and Admin `AdminDashboardScreen` (`<buildingName>` + `Chairman` / `Secretary` / `Treasurer` / `Admin` role label without `ADMIN ⚡` badge or flat number) top AppBars.
  - Scoped Admin Portal / Resident View switchers and `_isUserAdmin` strictly to the currently selected building (`hasActiveBuildingAdminAccess` across `AppStateProvider`, `DashboardScreen`, `ProfileScreen`, `CommitteeScreen`, and `AdminLayout`).
  - Replaced `DashboardScreen` greeting/weather widget with an active building card and simplified `ProfileScreen` top card to show only `activeFlat.buildingName` + conditional portal switch.
  - Verified with `flutter analyze` and `flutter test` across `admin_discrepancy_fixes_test.dart`, `resident_view_isolation_test.dart`, `admin_features_test.dart`, `flat_owner_approval_test.dart`, `full_interactive_ui_audit_test.dart`, `billing_screen_test.dart`, and `auth_flow_test.dart`.
- **Next / Open Items:**
  - Verify `Flutter Web Preview Deploy` CI passes and test live `al meena apt` (`S-701`) billing view on web preview.
  - Run a final native iOS/Android build check before app-store release.
