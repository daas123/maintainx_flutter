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
  - Admins switch between portals via Dashboard's `Admin Portal` chip, Profile's Role Switcher (`isUserAdmin`), `CommitteeScreen`'s `Manage` button, or `AdminDashboardScreen`'s `Resident View` chip.
- **Senior-Friendly Admin Billing (`AdminBillingScreen`):**
  - Displays a 2-card summary (`Pending Dues` vs `Collected`), optional wing breakdown (if >1 wing), month filter chips (when >1 month), and labeled `View` / `Remind` / `Logs` pill buttons.
  - **Generate Bills dialog** reads `AppStateProvider.adminBillingMeta` (`/admin/bills`): shows completed months from registration up to `maxBillableMonth/Year` (`currentMonth - 1`, e.g. in Dec up to Nov; Dec unlocks in Jan), locks already-generated months with **`Already Generated`**, locks skipped future-order months with **`Waiting Order`** so bills generate strictly chronologically (`Nov -> Dec -> Jan`), auto-selects `nextBillableMonth/Year` as **`Ready`**, collapses the 5-item statutory split under `View Standard Bill Split (Optional)`, and displays `lastBillActionMessage` from backend.
- **Auth Flow (`LoginScreen` -> `OtpScreen`):**
  - Mobile + 4-digit OTP (`0000` authenticates any 10-digit number via `/auth/otp-login`; non-`0000` fails). Users without an approved flat route to `/verification` -> `/search-society` -> `/join-flat`.

## 4. Verification Commands (`test/`)
Run tests (note: `flutter` binary may require running outside sandbox if not in sandbox PATH):
```bash
flutter test test/admin_features_test.dart test/full_interactive_ui_audit_test.dart test/resident_view_isolation_test.dart test/auth_flow_test.dart test/recurring_events_ui_test.dart
```
- `test/resident_view_isolation_test.dart` — verifies Resident View never renders `Add Expense`, `Generate Monthly Bills`, `Add Rule`, or create-notice `+`, and `AdminDashboardScreen` avatar tap clears `isAdminMode`.
- `test/admin_features_test.dart` — Admin Billing simplified dialog, registration-month bounds, duplicate-month lock, status change audit logs, onboarding, flat accounts, Admin Controls.
- `test/full_interactive_ui_audit_test.dart`, `test/auth_flow_test.dart`, `test/recurring_events_ui_test.dart`, `test/models_test.dart`, `test/statutory_bill_screen_test.dart`, `test/billing_screen_test.dart`, `test/flat_owner_approval_test.dart`, `test/admin_discrepancy_fixes_test.dart`.

## 5. Changelog (Recent)
- **2026-12-18 (Admin Building Header & Multi-Building Admin Flow):** Updated `UserFlat` (`societyId`, `role`, `committeeRole`, `isBuildingAdmin`) and `AppStateProvider` (`adminBuildingFlats`, `hasAnyAdminAccess`, `adminActiveFlat`, `switchToAdminBuilding`) to support one phone number administering multiple buildings cleanly. Added `admin_building_switcher.dart` (`AdminAppBarTitle`, `showAdminBuildingSwitcherSheet`) so `AdminDashboardScreen`, `AdminBillingScreen`, `AdminExpensesScreen`, and `AdminControlsScreen` all display the active Building Name in the top navigation bar and allow 1-tap switching across Admin buildings; updated `DashboardScreen` and `ProfileScreen` to surface `Building Admin` badges and `Admin Console` actions regardless of which flat is currently active. Added widget tests in `test/admin_discrepancy_fixes_test.dart`.
- **2026-12-15 (Ordered Arrears Billing & Strict Unbilled Expense Locking):** Updated `AdminExpensesScreen` to allow Building Admin `Edit` strictly on current-month unbilled expenses (`isEditable == true`), locking billed/closed expenses (`Billed`/`Locked` badge -> Super Admin only). Updated `AdminBillingScreen` Generate Bills dialog to cap selectable months at `maxBillableMonth/Year` (latest completed month, e.g. Nov during Dec; Dec unlocks in Jan) and enforce sequential ordered generation (`Nov -> Dec -> Jan`) with `Waiting Order` locks. Updated `test/admin_features_test.dart` and `test/admin_discrepancy_fixes_test.dart`.
- **2026-12-15 (Expense Editability):** Updated `AdminExpensesScreen` and `ExpenseService.updateExpense` so Building Admins always see an `Edit` button on recorded expenses (including periods with generated maintenance bills), can edit category/amount/description/month/year/recurring schedule inline with loading/error handling before sheet dismissal, and preserve active filters after saving or deleting; added `AutoDisposeScope` for safe modal controller disposal. Updated `test/admin_discrepancy_fixes_test.dart`.
- **2026-12-15:** Rectified Building Admin discrepancies across Flutter Admin portal (`AppStateProvider`, `AdminDashboardScreen`, `AdminBillingScreen`, `AdminExpensesScreen`, `AdminControlsScreen`, `AdminLayout`, `FlatAccountsBottomSheet`, `ProfileScreen`, `NoticesScreen`, and network services): fixed `deleteIncome(String id)` UUID TypeError, removed fake `_initializeDefaultAdminFlats` restoration when authenticated, cleared/re-synced admin state on `logout()` & `switchActiveFlat()`, merged backend `statusHistory` into `allBillStatusLogs`, awaited & rolled back failed mutations (`manualRegisterFlat`, `unlinkAccountFromFlat`, `updateFlatMaxAccounts`, `updateBillStatus`, `updateAdminFlatOwnerDetails`, notices/rules CRUD), switched `FlatAccountsBottomSheet._showAddAccountDialog` to `addAccountToFlat`, prevented lowering `maxAccounts` below active count, added Edit Notice / Edit Rule / Edit Income & Expense `isRecurring`/`LIFT` support, guarded `AdminLayout` against revoked admin status, fixed `DropdownButton` empty period crash, fixed `AdminDashboardScreen` deep links (`?tab=0|3|4`) + `didUpdateWidget` on `AdminControlsScreen`, eliminated `BuildContext` shadowing/controller leaks across modals, and wrapped narrow-phone `Row`s to prevent overflows. Added `test/admin_discrepancy_fixes_test.dart`.
- **2026-12-14:** Implemented Flat Owner approval flow & Building Admin flat owner editing: added `approvalTarget`, `isPrimaryOwner`, `pendingMemberRequestsCount`, `ownerPhone`, `ownerName` to `UserFlat`, added Flat Owner member approval/removal APIs + state in `AuthService`/`AppStateProvider`, created `FlatMembersBottomSheet` wired to `DashboardScreen` banner and `ProfileScreen` (`Manage` / `Owner Review` vs `Admin Review`), updated `VerificationScreen`/`JoinFlatScreen` approval target copy, updated `AdminControlsScreen` + `FlatAccountsBottomSheet` with `Edit Owner & Phone` (`PATCH /admin/flats/:id/owner`) and `Awaiting Flat Owner Approval` guardrails. Added `test/flat_owner_approval_test.dart`.
- **2026-12-09:** Redesigned & refactored resident billing (`BillingScreen`, `BillingSummaryCard`, `PendingBillCard`, `PaidBillCard`, `BillingFormatters`, `BillDetailScreen`, `PaymentScreen`, `DashboardScreen`) for senior-friendly readability: split **Total Pending** into **Previous Pending (Overdue)** vs **Current Month**, added **All / Pending / Old Bills** filter bar, per-bill **Pay** buttons, accurate unpaid bill status stamps (`PAYMENT PENDING` / `OVERDUE — UNPAID`), and fixed `AppStateProvider.fetchBills()` crash on `/bills/my` integer `month` / decimal string fields + merged `/payments/my` (`limit: 100`) and `PAID` bills so 2023–2026 history renders completely. Added `test/billing_screen_test.dart` and updated `test/models_test.dart`.
- **2026-12-08:** Wrapped `SwitchListTile` / `ListTile` cards in dedicated `Material` widgets (`AdminExpensesScreen`, `SearchSocietyScreen`) to fix Flutter 3.50+ `ListTile` inside `DecoratedBox` assertions, and updated `test/full_interactive_ui_audit_test.dart` to scroll `SwitchListTile` and close button into view on phone viewport.
- **2026-12-05:** Isolated Resident View from all admin creation/billing controls (`ExpensesScreen`, `BillingScreen`, `RulesScreen`, `NoticesScreen`, `MainLayout`, `AdminDashboardScreen` avatar tap); simplified `AdminBillingScreen` & `Generate Bills` dialog for elderly Secretary/Chairman with registration-month bounds and already-generated month locking; added `resident_view_isolation_test.dart`.

## 6. Cross-Machine Handoff (Cloud Shell <-> Home Local Machine)
- **Last Session:** `2026-12-18` from **Cloud Shell**
- **Live iPhone / Web Preview:** `https://daas123.github.io/maintainx_flutter/` (auto-deployed via `.github/workflows/web-preview.yml` on push to `main`)
- **Backend API:** `https://maintainx-nodejs.onrender.com/api`
- **What Happened:**
  - Surfaced active Building Name across all Admin Portal AppBars (`AdminDashboardScreen`, `AdminBillingScreen`, `AdminExpensesScreen`, `AdminControlsScreen`), added multi-building Admin Switcher sheet (`admin_building_switcher.dart`), and added `Building Admin` badges + `Admin Console` switcher actions in `ProfileScreen`.
- **Next / Open Items:**
  - Confirm `Flutter Web Preview Deploy` CI passes `flutter analyze`, `flutter test`, and GitHub Pages deploy cleanly.
  - Run a final native iOS/Android build check before app-store release.
