# Task Management — Flutter Practical Examination

Firebase Task Management application with Firebase Authentication, Cloud
Firestore (real-time), Transactions/Batches, optimistic UI, cursor pagination,
security rules, Google Mobile Ads (Banner / Interstitial / Rewarded) and
Firebase Remote Config driven ad management.

State management: **GetX**, pattern: **MVC** (Models + Repositories → data
layer, Controllers → presentation logic, Views → UI). No business logic lives
in the widgets.

---

## 1. How to run

```bash
flutter pub get
flutter run          # Android / iOS device or emulator
flutter test         # 10 unit tests (validators, debounce, models)
flutter analyze      # 0 issues
```

Android: `google-services.json` is already in `android/app/`, the
`com.google.gms.google-services` Gradle plugin is applied, and the AdMob **test**
App ID is declared in `AndroidManifest.xml`.

iOS: `GoogleService-Info.plist` is in `ios/Runner/`, the bundle id
(`com.example.taskmanagement`) matches the plist, `GADApplicationIdentifier`
(test App ID) is in `Info.plist` and `ios/Podfile` targets iOS 13.
> iOS requires Xcode (App Store) + CocoaPods on the machine; then
> `cd ios && pod install && cd .. && flutter run`.

### Firebase console checklist (one time)

1. **Authentication → Sign-in method → Email/Password : Enable**.
2. **Firestore Database → Create database** (production mode).
3. Deploy the rules and indexes shipped in this repo:
   ```bash
   npm i -g firebase-tools
   firebase login
   firebase use <your-project-id>
   firebase deploy --only firestore:rules,firestore:indexes
   ```
   (`firestore.rules`, `firestore.indexes.json`, `firebase.json`)
4. **Remote Config** → create the parameters from section 14 (all have safe
   local defaults, so the app works even before this step).
5. To test the **admin** role: open `users/{uid}` of your test account in the
   console and set `role` to `admin` (a client can never promote itself —
   the rules forbid it).

---

## 2. Project structure (MVC + GetX)

```
lib/
├── main.dart                      # bootstrap: Firebase + services, then runApp
├── app/
│   ├── app.dart                   # GetMaterialApp, lifecycle (Remote Config refresh on resume)
│   ├── app_pages.dart             # GetPage routes
│   ├── firebase_error_view.dart   # shown if Firebase cannot initialise (no infinite loader)
│   └── bindings/
│       ├── initial_binding.dart   # repositories + AuthController (permanent)
│       └── page_bindings.dart     # per-route controllers
├── core/
│   ├── constants/                 # page size, debounce, RC keys/defaults, ad test ids
│   ├── enums/                     # TaskStatus, TaskPriority, UserRole
│   ├── theme/, utils/             # theme, validators, debouncer, error mapping, exceptions
│   └── widgets/                   # LoadingView, EmptyView, ErrorView, banners, fields
├── data/                          # = MODEL layer
│   ├── models/                    # UserModel, TaskModel, TaskSummaryModel
│   └── repositories/              # AuthRepository, UserRepository, TaskRepository
├── services/                      # RemoteConfigService, AdService,
│                                  # AdFrequencyController, ConnectivityService
└── presentation/                  # = CONTROLLER + VIEW layer
    ├── controllers/               # Auth, Splash, TaskList, TaskForm, TaskDetail
    └── views/                     # splash, auth, task (list/form/detail + widgets)
```

---

## 3. Firebase Authentication (req. 1)

* Email/Password **register**, **login**, **logout** —
  `data/repositories/auth_repository.dart`.
* **Persistent session**: `FirebaseAuth` restores the session from disk;
  `AuthController` reads `currentUser` in `onInit` and listens to
  `authStateChanges`, which also drives navigation (sign-out from anywhere
  returns to login, sign-in goes to the task list).
* **Form validation**: `core/utils/validators.dart` (name, email format,
  password ≥ 6, confirm match, title/description limits).
* **Error handling**: `ErrorMessages.fromFirebaseAuth` maps every meaningful
  Firebase error code to a human message (`invalid-credential`,
  `email-already-in-use`, `too-many-requests`, `network-request-failed`, ...).
* Registration creates `users/{userId}` with **name, email, role, createdAt**
  (`role` is always `member` on the client).

| roles | capabilities |
|---|---|
| `member` | read / update / delete **only their own** tasks, create own tasks |
| `admin` | read all tasks, create, update/delete **any** task |

Member isolation is enforced on **three** layers: the Firestore query always adds
`where('createdBy', isEqualTo: uid)` for members (never for admins), the read rule
`isSignedIn() && (isAdmin() || resource.data.createdBy == uid())` makes any other
list/read fail, and the per-user summary document (`task_summaries/{uid}`) only
counts that member's tasks. Admins read the shared `task_summaries/global`
aggregate instead.

---

## 4. Task Management (req. 2)

Create / edit / delete / view details / change status / change priority / set
due date. Fields: `title, description, status, priority, dueDate, createdBy,
createdAt, updatedAt` (+ `version`, the concurrency token — see §7).

* Status: `TODO`, `IN_PROGRESS`, `COMPLETED`
* Priority: `LOW`, `MEDIUM`, `HIGH`, `URGENT`

Edit sends **only the changed fields** (field-level update).

---

## 5. Real-time Firestore updates (req. 3)

`TaskListController` owns **exactly one** `StreamSubscription` for the task
query and one for the summary document.

* UI updates automatically — no manual refresh (pull-to-refresh exists, but is
  optional).
* The collection is **never reloaded** after an update: the snapshots listener
  re-emits only the current window (≤ `20 × pagesLoaded` documents) and the
  list is rebuilt from that snapshot.
* **No duplicate listeners**: every query change cancels the previous
  subscription *before* creating a new one, and a generation counter discards
  late events from a cancelled stream.
* **Disposal**: `onClose()` cancels both subscriptions and disposes the
  debouncer + controllers. When the route is popped, GetX disposes the
  controller.
* **Listener errors**: `onError` shows a retryable error state and keeps the
  already-streamed (cached) data instead of blanking the screen.
* **Scope changes**: an `ever(auth.profile, ...)` worker re-subscribes when the
  signed-in uid or role changes, so a member's scoped stream/summary is swapped
  for the admin (global) stream (and back) without leaking data between users.

---

## 6. Optimistic UI for status changes (req. 4)

`TaskListController.changeStatus()` / `TaskDetailController.changeStatus()`:

1. the task (and the summary counters) are updated **in memory first** — the UI
   changes instantly;
2. the Firestore write runs asynchronously (transaction);
3. **on success** the updated state is kept (the local `version` is bumped so a
   second quick change by the same user is not mistaken for a conflict; the
   realtime snapshot confirms it);
4. **on failure** the previous task + summary values are restored and an error
   snack bar explains why — the UI can never keep a state the server rejected.
   Deletion is implemented the same way (remove → rollback on failure).

---

## 7. Firestore transaction & task summary (req. 5)

Two summary documents are kept in sync per write:

* `task_summaries/{uid}` — the **per-user** aggregate each member sees;
* `task_summaries/global` — the aggregate admins see.

This keeps the "one tiny document read instead of counting 10 000 documents"
optimisation while still isolating members. Document fields: `total, pending,
inProgress, completed, updatedAt`.

| operation | mechanism |
|---|---|
| create task | `WriteBatch`: task doc + increments on `{uid}` **and** `global` committed atomically |
| change status | `runTransaction`: read task (version check) + counter moves on both summaries in one atomic write |
| delete task | `WriteBatch`: delete + decrement on both summaries |

* Counters use `FieldValue.increment`, so simultaneous updates are applied by
  the server and cannot be lost (no read-modify-write race).
* Transaction failures surface as a retryable error; nothing is half-applied.
* Extra reads are avoided: the transaction reads only the one task document
  (the summary is not read — increments don't need it).
* Summary values arrive through their own realtime listener (scoped to `{uid}`
  for members, `global` for admins), and are updated optimistically too.

---

## 8. Concurrent update / conflict handling (req. 6) — **strategy**

**Chosen strategy: optimistic concurrency with a `version` token inside a
Firestore transaction** (plus `updatedAt` for display, plus field-level
updates).

1. Every document carries an integer `version` (starts at 1).
2. The client that opens a task remembers its `version`.
3. Updates go through `runTransaction`: the transaction **re-reads** the
   document and compares `version` with the expected value.
   * equal → write `version + 1`, `updatedAt = serverTimestamp()` and only the
     changed fields;
   * different → `StaleDataException`, nothing is written; the screen shows
     *“updated by someone else, your change was not applied”* and the realtime
     listener already delivers the newer document.
4. The rule engine enforces the same contract server-side
   (`request.resource.data.version == resource.data.version + 1`,
   `createdBy` immutable), so even a tampered client cannot overwrite newer
   data with a stale copy.

Why `version` and not only `updatedAt`? `updatedAt` has millisecond resolution
and is written by the server clock; two writers in the same millisecond or a
rounding difference would look “equal”. The monotonic integer is an exact,
cheap token, and because Firestore retries a transaction on contention, the
check always runs against the latest committed value.
Field-level updates additionally guarantee that editing the title can never
silently overwrite a concurrent description change (the version check would
reject it anyway, but only the changed keys are written, which also cuts write
cost).

---

## 9. Search & filtering (req. 7)

* **Status** filter: All / TODO / IN_PROGRESS / COMPLETED
* **Priority** filter: All / LOW / MEDIUM / HIGH / URGENT
* **Title search**: server-side **prefix range query**
  (`title >= term` and `title < term + '\uf8ff'`).
* All of it is combined into **one** Firestore query
  (`where status == x`, `where priority == y`, `orderBy`, `limit`) so multiple
  filters work together and no client-side scanning of the whole collection is
  needed. Composite indexes ship in `firestore.indexes.json`.
* Changing a filter cancels the pending debounce and issues a single query
  (never one per filter still queued).

---

## 10. Debounced search (req. 8) — **why**

`core/utils/debouncer.dart`, **400 ms** (spec: 300–500 ms), owned by
`TaskListController`.

Every keystroke would otherwise create a new Firestore listener/query — with a
typing speed of ~5 chars/second that is dozens of billed reads and dozens of
listeners per second, plus a flickering UI. The debouncer:

* restarts a 400 ms timer on each keystroke, so **only the pause after typing**
  triggers a query;
* `cancel()` is called when the search is cleared or the screen closes;
* `flush()` is used when a filter chip is tapped: the pending text is applied
  immediately and the query runs once (no double query).

Debounce is also the reason the app stays cheap: the number of queries equals
the number of *pauses*, not the number of characters.

---

## 11. Pagination (req. 9) — **cursor vs offset**

First load: **20** tasks. Loading the next page is triggered ~320 px before the
end of the scroll.

* Cursor pagination: `limit(20)` + `startAfterDocument(lastDocument)` — never
  `offset()`.
* The cursor is the last document of the current window; the extra page is
  fetched with a one-shot `get()` (loading spinner + error handling), after
  which the live window is widened (`limit = 20 × pagesLoaded`) so the newly
  loaded tasks are real-time too.
* Duplicate requests are prevented by `isLoadingMore`, `hasMore` and a
  `pageError` guard; errors show a **Retry** button and never spin forever; the
  end of the collection shows “End of list”.

**Why cursor-based pagination reduces reads:** with `offset(n)` Firestore still
reads and bills all *skipped* documents — page 500 would read 10 000 documents
to return 20. `startAfterDocument` makes the server jump straight to the
position, so requesting page *k* costs 20 document reads regardless of *k*.
Offset pagination is also unstable: inserting a document shifts every page,
which duplicates or skips rows. The cursor is stable and O(page size).

---

## 12. Firestore Security Rules (req. 10)

`firestore.rules` (deploy with `firebase deploy --only firestore:rules`):

| requirement | enforcement |
|---|---|
| no access without auth | `allow read: if isSignedIn();` everywhere; default deny at the end |
| member: read **own** tasks only | `match /tasks` read: `isSignedIn() && (isAdmin() \|\| resource.data.createdBy == uid())` |
| member: create own task | `request.resource.data.createdBy == uid()` + `version == 1` + field validation |
| member: update/delete own only | `canManage(task) = isAdmin() \|\| task.createdBy == uid()` |
| admin: any task | role read from `users/{uid}.role` **on the server**, via `get()` |
| summary scope | `canWriteSummary(id) = id == 'global' \|\| id == uid() \|\| isAdmin()`; read only own or admin |
| cannot change `createdBy` | `request.resource.data.createdBy == resource.data.createdBy` on update |
| cannot bypass roles | role is stored in Firestore, not in the app; client code changes have no effect |
| no self-promotion to admin | user create must have `role == 'member'`; own profile update cannot change `role`/`email`; only an admin can change roles |
| no stale overwrite | `version == resource.data.version + 1` (forces transactions) |
| summary integrity | only the 4 counters + `updatedAt` may change, each by at most ±1, never negative |
| unauthenticated | `match /{document=**} { allow read, write: if false; }` |

The Flutter layer hides/disables buttons for foreign tasks, but that is only
UX — all restrictions are enforced by the rules.

---

## 13. Firebase read optimisation (req. 11)

Implemented: server-side query filtering, `limit()` + cursor pagination, single
real-time listener per query, listener cancellation before re-subscription,
listener disposal, no full-collection reloads, summary counters (1 doc instead
of a collection scan), field-level updates, debounced search, no duplicate
queries, and the session-wide cache of loaded pages.

**If the app had 1 000 active users, how I would reduce reads and cost:**

1. **Push, don't poll** — every client already uses snapshots, so unchanged
   data is not re-read on a timer. Scale-out is a matter of bounding each
   query's window (done: 20 docs, cursor pagination).
2. **Denormalise aggregates** — the summary counters replace N reads per
   client with 1 listener read; for per-user counters I would add
   `task_summaries/{uid}` documents and let Cloud Functions maintain them.
3. **Server-side pagination everywhere** — users only load what they scroll;
   no dashboard ever downloads the full collection.
4. **Shrink listener windows** — the listener limit grows only as far as the
   user actually scrolled; on screen exit everything is cancelled.
5. **Cache + offline persistence** — Firestore's local cache answers repeated
   reads and queued writes don't cost extra reads; I would also cache the
   Remote Config values and the user profile in memory (already done) and store
   “last synced” timestamps for rarely changing data.
6. **Field masks / lean documents** — never read documents that aren't shown
   (e.g. keep large descriptions out of list queries in a bigger system).
7. **Fan-out on write** — for team boards, write per-team materialised views
   (or use a back-end/Cloud Function that fans out) so each client listens to a
   small, targeted query instead of a global one.
8. **Rules read cost** — `isAdmin()` performs one `users` read per write; I
   would move the role into a **custom auth claim** (`request.auth.token.role`)
   to remove that read entirely at scale.
9. **Cloud Functions instead of client increments** for counters once clients
   are untrusted or the fan-out grows (and Cloud Functions can use cheaper
   batched/Firestore triggers).
10. **Soft limits/backoff** — rate-limit search queries per user, keep lists
    bounded, and use `minimumFetchInterval` (1 h) for Remote Config so config
    fetches are negligible.

---

## 14. Offline handling (req. 12) — **Firestore offline persistence**

* Firestore's offline persistence is **enabled by default on mobile**: every
  document the app has seen is cached in a local SQLite database, and pending
  writes are queued in memory/disk.
* While offline the snapshots listener serves the **cache**, so the task list
  and summary keep working and the app does not crash.
* `ConnectivityService` (`connectivity_plus`) drives an **offline banner**
  (“changes will sync when you reconnect”), and the app explains instead of
  failing silently.
* Writes performed offline are applied locally (that is also why the optimistic
  update and the realtime snapshot agree), then **synchronised automatically**
  when the connection returns.
* Writes that genuinely fail (rules/permission/internal) trigger the optimistic
  rollback plus an error message; the UI never stays inconsistent.
* Remote Config failures fall back to the bundled defaults, and ads simply stay
  off — nothing blocks the core app.

---

## 15. Loading / empty / error states (req. 13)

Reusable widgets: `LoadingView`, `EmptyView`, `ErrorView` (with retry),
`ErrorBanner`, `OfflineBanner`. Covered cases: auth errors, Firestore errors,
permission denied, network errors, invalid/unknown data (models default safely
instead of throwing), failed create/update/delete, failed pagination, Remote
Config fetch failure, ad load/show failure, and the bootstrap failure screen.
No screen can stay on an infinite loader: every async path ends in a content,
empty or error state (`finally` blocks clear all loading flags; the splash uses
a bounded delay; the banner/pagination loaders always terminate).

---

## 16. AdMob (req. 14–18)

All units are Google’s **official test IDs** (`core/constants/app_constants.dart`),
and ads are **optional**: every call is guarded and independent of the task
flows.

* **Banner** (task list): the **single** `BannerAd` instance is created, loaded,
  retried and released by `AdService` — never by a widget, so rebuilds cannot
  create duplicates. If loading fails the banner is simply absent (no layout
  gap) and a retry is scheduled; it is hidden when disabled remotely or when
  the reward is active, and disposed on service teardown.
* **Interstitial**: shown **after every successful task creation**, and only if
  it is already loaded — `task creation never waits for or depends on an ad`.
  It is preloaded after every dismissal/failure, guarded against duplicate
  instances (`_interstitialLoading`, ownership hand-over before `show()`).
  If it could **not** be presented yet (still loading), the attempt is
  remembered as *pending* and the very next creation retries it, so the ad is
  never silently dropped.
* **Frequency** (`AdFrequencyController`, a permanent `GetxService`
  outside the widget tree so rebuilds/navigation cannot reset it): each
  completed creation registers one operation, and an interstitial is
  *attempted* every `interstitial_frequency` operations. It is set to `1`
  (Remote Config) so **the ad is shown after each successful creation**;
  setting it to `0` disables interstitials. Logic is separated from the UI. The
  counter is reset on sign-out so counts never leak between accounts.
* **Rewarded**: entry point in the task list app bar (“Watch a rewarded ad” →
  unlocks an **ad-free session**). The reward is granted **only** inside
  Google’s official `onUserEarnedReward` callback (`AdService.grantAdFreeSession`),
  never on open, and never when the user closes the ad early (the callback is
  not invoked). Loads are retried, the instance is single-use and re-preloaded
  after dismissal, and `ad_load_timeout` bounds how long the app waits for an
  in-flight load before reporting “not available”.

---

## 17. Remote Config ad management (req. 19)

`services/remote_config_service.dart` — the **only** place ad decisions come
from; no widget or controller hardcodes ad behaviour.

| parameter | type | default | purpose |
|---|---|---|---|
| `ads_enabled` | Boolean | `true` | master switch for all ads |
| `banner_enabled` | Boolean | `true` | banner ads |
| `interstitial_enabled` | Boolean | `true` | interstitial ads |
| `rewarded_enabled` | Boolean | `true` | rewarded ads |
| `interstitial_frequency` | Integer | `1` | operations between interstitials (`1` = every creation, `0` = never) |
| `ad_load_timeout` | Integer | `5` | seconds the ad layer waits for a load |

* `setDefaults` runs **before** the fetch, so a failed/unavailable fetch still
  leaves the app fully functional with local defaults (`lastFetchFailed` is
  tracked, never thrown).
* `fetchAndActivate()` once at startup (non-blocking) and again on app resume;
  `minimumFetchInterval` is 0 in debug (instant testing) and 1 h in release.
* Getters always fall back to the defaults if the SDK throws.
* Changing a value in the console (e.g. `ads_enabled = false`,
  `interstitial_frequency = 5`) changes the app's behaviour **without a new
  release**.

---

## 18. Verification performed

* `flutter analyze` → **0 issues**
* `flutter test` → **10/10 passing** (validators, debounce timing, model
  parsing, summary maths)
* `flutter build apk --debug` → success
* `flutter build apk --release` → success (56.3 MB, tree-shaken)
* iOS: project configured (bundle id, `GoogleService-Info.plist`, AdMob app id,
  `Podfile` for iOS 13). The local machine has only Command Line Tools, so the
  iOS binary must be built on a machine with Xcode:
  `cd ios && pod install && cd .. && flutter run`.
