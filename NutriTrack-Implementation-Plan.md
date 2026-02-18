# NutriTrack — Implementation Plan

> Detailed task breakdown with dependencies. Every task has a unique ID,
> context for implementation, and a list of task IDs it depends on.
> No orphan tasks — every task connects to the dependency chain.

---

## Legend

- **Depends on:** lists the task IDs that must be completed before starting this task
- **`[None]`** means this is a root task with no prior dependencies
- Tasks are grouped into phases; phases are sequential but independent tasks within a phase can be parallelized

---

## Phase 1 — Project Scaffolding & Infrastructure

> Set up repositories, tooling, CI/CD, and database. Everything else builds on this.

---

### 1.0 Repository & Tooling Setup

- [ ] **1.0.1** — Create monorepo structure with three top-level directories: `ios/`, `api/` (Node.js), and `ai-service/` (Python). Initialize git, add `.gitignore` files for each stack (Xcode, Node, Python). Add a root `README.md` referencing the PRD.
  - Depends on: `[None]`

- [ ] **1.0.2** — Set up GitHub Actions CI pipeline for the Node.js API: install dependencies, run linter (ESLint), run tests (Jest), and fail on errors. Create `.github/workflows/api.yml` that triggers on pushes to `main` and PRs touching `api/**`.
  - Depends on: `1.0.1`

- [ ] **1.0.3** — Set up GitHub Actions CI pipeline for the Python AI microservice: install dependencies, run linter (Ruff/Flake8), run tests (pytest), and fail on errors. Create `.github/workflows/ai-service.yml` that triggers on pushes to `main` and PRs touching `ai-service/**`.
  - Depends on: `1.0.1`

- [ ] **1.0.4** — Set up the Xcode project inside `ios/` using SwiftUI App lifecycle. Configure project with a single `NutriTrack` target, set minimum deployment target to iOS 17, add a `.swiftlint.yml` config. Verify the project builds and runs on simulator.
  - Depends on: `1.0.1`

---

### 1.1 Database Setup

- [ ] **1.1.1** — Provision a managed PostgreSQL instance (e.g., Neon, Supabase, or local Docker for dev). Document the connection string format and store it in an `.env.example` file inside `api/`. Add `dotenv` to the Node project for env var loading.
  - Depends on: `1.0.1`

- [ ] **1.1.2** — Initialize Prisma ORM inside `api/`. Run `npx prisma init`, configure `datasource` in `schema.prisma` to use the PostgreSQL connection string from env. Verify `npx prisma db push` connects successfully.
  - Depends on: `1.1.1`

- [ ] **1.1.3** — Define the `users` table in `schema.prisma`: `id` (UUID, primary key), `email` (unique, nullable for social-only auth), `password_hash` (nullable), `auth_provider` (enum: email, apple, google), `provider_id` (nullable, for social auth), `subscription_status` (enum: free, pro, default free), `created_at`, `updated_at`. Run migration.
  - Depends on: `1.1.2`

- [ ] **1.1.4** — Define the `user_profiles` table: `id`, `user_id` (FK → users, unique, one-to-one), `age` (int), `weight_kg` (decimal), `height_cm` (decimal), `activity_level` (enum: sedentary, lightly_active, moderately_active, very_active), `goal` (enum: lose_weight, build_muscle), `dietary_preferences` (text array, stores tags like "vegetarian", "keto"). Run migration.
  - Depends on: `1.1.3`

- [ ] **1.1.5** — Define the `user_targets` table: `id`, `user_id` (FK → users, unique), `daily_calories` (int), `protein_g` (int), `carbs_g` (int), `fat_g` (int), `is_auto_calculated` (boolean, default true). Run migration.
  - Depends on: `1.1.3`

- [ ] **1.1.6** — Define the `foods` table: `id`, `name` (text), `brand` (text, nullable), `barcode` (text, nullable, indexed), `source` (enum: usda, open_food_facts, community), `calories_per_100g` (decimal), `protein_per_100g` (decimal), `carbs_per_100g` (decimal), `fat_per_100g` (decimal), `serving_sizes` (JSONB — array of `{label, grams}` objects, e.g., `[{"label": "1 cup", "grams": 240}]`), `is_verified` (boolean, default true for USDA/OFF, false for community), `created_at`. Run migration. Add index on `barcode` and GIN index on `name` for text search.
  - Depends on: `1.1.2`

- [ ] **1.1.7** — Define the `meal_logs` table: `id`, `user_id` (FK → users), `food_id` (FK → foods), `meal_slot` (enum: breakfast, lunch, dinner, snack), `serving_size_label` (text), `serving_size_grams` (decimal), `calories` (decimal, computed at log time), `protein_g` (decimal), `carbs_g` (decimal), `fat_g` (decimal), `logged_at` (date, indexed), `created_at`. Add compound index on `(user_id, logged_at)`.
  - Depends on: `1.1.6`, `1.1.3`

- [ ] **1.1.8** — Define the `food_corrections` table: `id`, `food_id` (FK → foods), `user_id` (FK → users), `corrected_calories_per_100g`, `corrected_protein_per_100g`, `corrected_carbs_per_100g`, `corrected_fat_per_100g`, `created_at`. Add unique constraint on `(food_id, user_id)` so each user can only submit one correction per product.
  - Depends on: `1.1.6`, `1.1.3`

- [ ] **1.1.9** — Define the `favorite_foods` table: `id`, `user_id` (FK → users), `food_id` (FK → foods), `created_at`. Add unique constraint on `(user_id, food_id)`.
  - Depends on: `1.1.6`, `1.1.3`

- [ ] **1.1.10** — Define the `custom_meals` table: `id`, `user_id` (FK → users), `name` (text), `created_at`. Define the `custom_meal_items` join table: `id`, `custom_meal_id` (FK → custom_meals), `food_id` (FK → foods), `serving_size_label`, `serving_size_grams`. Run migration.
  - Depends on: `1.1.6`, `1.1.3`

- [ ] **1.1.11** — Define the `coach_sessions` table: `id`, `user_id` (FK → users), `session_date` (date), `tier` (enum: free, pro), `content` (text — the AI-generated or rule-generated debrief), `created_at`. Add unique constraint on `(user_id, session_date)` — one debrief per day. Run migration.
  - Depends on: `1.1.3`

---

### 1.2 Node.js API Server Scaffolding

- [ ] **1.2.1** — Initialize the Node.js project inside `api/`. Run `npm init`, install core dependencies: `express` (or `fastify`), `prisma` client, `dotenv`, `cors`, `helmet`, `morgan` (logging). Create `src/index.ts` entrypoint with TypeScript config (`tsconfig.json`). Set up `ts-node-dev` for hot reload. Verify the server starts and responds to `GET /health` with `{ status: "ok" }`.
  - Depends on: `1.0.1`

- [ ] **1.2.2** — Set up project structure inside `api/src/`: `routes/`, `controllers/`, `services/`, `middleware/`, `utils/`, `types/`. Create a sample route to validate the folder structure works with the Express/Fastify router.
  - Depends on: `1.2.1`

- [ ] **1.2.3** — Create global error handling middleware: catch unhandled errors, return consistent JSON error responses `{ error: string, statusCode: number }`. Add request validation middleware using `zod` — install `zod` and create a `validate()` helper that validates request body/params against a Zod schema.
  - Depends on: `1.2.2`

- [ ] **1.2.4** — Set up Jest for unit/integration testing. Install `jest`, `ts-jest`, `@types/jest`, `supertest`. Create `jest.config.ts`. Write a sample test for the `GET /health` endpoint using `supertest`. Verify tests run via `npm test`.
  - Depends on: `1.2.1`

---

## Phase 2 — Authentication

> Backend auth service + iOS login/signup screens.

---

### 2.0 Backend Auth Service

- [ ] **2.0.1** — Install `bcryptjs` and `jsonwebtoken`. Create `src/services/auth.service.ts` with a `hashPassword(plain)` function (bcrypt, 12 rounds) and a `comparePassword(plain, hash)` function. Write unit tests for both.
  - Depends on: `1.2.2`, `1.1.3`

- [ ] **2.0.2** — Create `generateToken(userId)` and `verifyToken(token)` functions in `auth.service.ts` using `jsonwebtoken`. Token payload: `{ sub: userId, iat, exp }`. Use a `JWT_SECRET` from env. Set expiry to 30 days. Write unit tests.
  - Depends on: `2.0.1`

- [ ] **2.0.3** — Create `POST /api/auth/register` endpoint. Accepts `{ email, password }`. Validate with Zod (email format, password min 8 chars). Hash password, insert into `users` table (auth_provider = "email"), return `{ token, user: { id, email } }`. Return 409 if email already exists. Write integration test.
  - Depends on: `2.0.2`, `1.2.3`

- [ ] **2.0.4** — Create `POST /api/auth/login` endpoint. Accepts `{ email, password }`. Look up user by email, compare password hash, return `{ token, user }` on success. Return 401 on invalid credentials. Write integration test.
  - Depends on: `2.0.3`

- [ ] **2.0.5** — Create `authMiddleware` in `src/middleware/auth.middleware.ts`. Reads `Authorization: Bearer <token>` header, verifies JWT, attaches `req.user = { id }` to the request object. Returns 401 if token is missing/invalid. Write unit test.
  - Depends on: `2.0.2`

- [ ] **2.0.6** — Create `POST /api/auth/apple` endpoint. Accepts `{ identityToken }` from Apple Sign-In. Verify the token using Apple's public keys (`jwks-rsa` library, fetch from `https://appleid.apple.com/auth/keys`). Extract user email and `sub` (Apple user ID). Upsert into `users` table (auth_provider = "apple", provider_id = sub). Return `{ token, user }`. Write integration test with mocked Apple key verification.
  - Depends on: `2.0.5`

- [ ] **2.0.7** — Create `POST /api/auth/google` endpoint. Accepts `{ idToken }` from Google Sign-In. Verify the token using `google-auth-library` (`OAuth2Client.verifyIdToken`). Extract email and Google user ID. Upsert into `users` table (auth_provider = "google", provider_id = Google ID). Return `{ token, user }`. Write integration test with mocked Google token verification.
  - Depends on: `2.0.5`

- [ ] **2.0.8** — Create `GET /api/auth/me` endpoint (protected by `authMiddleware`). Returns the current user's data: `{ id, email, subscription_status, has_profile }` where `has_profile` checks if `user_profiles` row exists. This tells the iOS app whether to show onboarding or dashboard. Write integration test.
  - Depends on: `2.0.5`, `1.1.4`

---

### 2.1 iOS Auth Screens

- [ ] **2.1.1** — Create a `NetworkManager` singleton in the iOS project. Uses `URLSession` with a configurable `baseURL` (from an `AppConfig` struct). Provides methods: `func request<T: Decodable>(endpoint:method:body:) async throws -> T`. Handles JSON encoding/decoding, attaches `Authorization` header from stored token. Create a `TokenStore` using Keychain (via `KeychainAccess` SPM package or raw Security framework) to securely persist the JWT.
  - Depends on: `1.0.4`

- [ ] **2.1.2** — Create an `AuthViewModel` (ObservableObject) with published properties: `isAuthenticated` (bool), `isLoading` (bool), `errorMessage` (string, optional). Methods: `register(email, password)`, `login(email, password)`, `loginWithApple(identityToken)`, `loginWithGoogle(idToken)`. Each method calls the corresponding API endpoint via `NetworkManager`, stores the JWT in `TokenStore` on success, sets `isAuthenticated = true`.
  - Depends on: `2.1.1`, `2.0.3`, `2.0.4`

- [ ] **2.1.3** — Build the `LoginView` screen in SwiftUI. Layout: app logo at top, email `TextField`, password `SecureField`, "Log In" button, "Don't have an account? Sign Up" link. Divider with "or continue with". Apple Sign-In button (using `SignInWithAppleButton` from AuthenticationServices), Google Sign-In button. Show loading spinner when `isLoading`, show error alert when `errorMessage` is set. Connect to `AuthViewModel`.
  - Depends on: `2.1.2`

- [ ] **2.1.4** — Build the `RegisterView` screen in SwiftUI. Layout: email `TextField`, password `SecureField`, confirm password `SecureField`, "Create Account" button. Validate locally that passwords match and are 8+ chars before calling API. Show inline validation errors. "Already have an account? Log In" link. Connect to `AuthViewModel.register()`.
  - Depends on: `2.1.2`

- [ ] **2.1.5** — Implement Apple Sign-In flow on iOS. Use `ASAuthorizationAppleIDProvider` to request `.email` and `.fullName` scopes. On success callback, extract `identityToken` (Data → String), call `AuthViewModel.loginWithApple(identityToken)`. Handle cancellation and error states.
  - Depends on: `2.1.3`, `2.0.6`

- [ ] **2.1.6** — Integrate Google Sign-In SDK via SPM (`GoogleSignIn`). Add `GIDClientID` to `Info.plist`. Create a "Sign in with Google" button. On tap, present Google's sign-in flow. On success, extract `idToken` from `GIDGoogleUser.authentication`, call `AuthViewModel.loginWithGoogle(idToken)`. Handle cancellation and error states.
  - Depends on: `2.1.3`, `2.0.7`

- [ ] **2.1.7** — Create the root `AppView` that checks auth state on launch. On app start, call `GET /api/auth/me`. If token is valid and `has_profile == true`, navigate to `DashboardView`. If token is valid and `has_profile == false`, navigate to `OnboardingFlow`. If token is invalid/missing, show `LoginView`. Use an `@StateObject AuthViewModel` as the environment object.
  - Depends on: `2.1.3`, `2.1.4`, `2.0.8`

---

## Phase 3 — Onboarding & User Profile

> Goal selection, body stats, macro calculation, dietary preferences.

---

### 3.0 Backend User Profile & Targets

- [ ] **3.0.1** — Create `POST /api/users/profile` endpoint (protected). Accepts `{ age, weight_kg, height_cm, activity_level, goal, dietary_preferences }`. Validates with Zod. Inserts into `user_profiles` table linked to `req.user.id`. Returns 409 if profile already exists. Write integration test.
  - Depends on: `2.0.5`, `1.1.4`

- [ ] **3.0.2** — Implement the Mifflin-St Jeor calculation in `src/services/nutrition.service.ts`. Function: `calculateTargets(profile: UserProfile): Targets`. Formula: BMR = `10 * weight_kg + 6.25 * height_cm - 5 * age + s` (s = +5 for male, -161 for female — add `gender` field to profile if not present, or use a unisex average). Multiply by activity factor (sedentary: 1.2, light: 1.375, moderate: 1.55, very: 1.725). For lose_weight: subtract 500 cal. For build_muscle: add 300 cal. Split macros: protein = 2g per kg bodyweight, fat = 25% of cals, carbs = remainder. Write unit tests with known input/output.
  - Depends on: `1.2.2`

- [ ] **3.0.3** — Create `POST /api/users/targets` endpoint (protected). Two modes: (a) auto-calculate — calls `calculateTargets()` with the user's profile, inserts into `user_targets` with `is_auto_calculated = true`; (b) manual override — accepts `{ daily_calories, protein_g, carbs_g, fat_g }`, inserts with `is_auto_calculated = false`. Returns the saved targets. Write integration test for both modes.
  - Depends on: `3.0.1`, `3.0.2`, `1.1.5`

- [ ] **3.0.4** — Create `GET /api/users/profile` endpoint (protected). Returns the user's profile and targets in a single response: `{ profile: {...}, targets: {...} }`. Returns 404 if no profile exists. Write integration test.
  - Depends on: `3.0.1`, `3.0.3`

- [ ] **3.0.5** — Create `PUT /api/users/profile` endpoint (protected). Allows updating profile fields (weight, activity level, goal, dietary preferences). If `is_auto_calculated` is true on their targets, recalculate targets automatically after profile update. Return updated profile + targets. Write integration test.
  - Depends on: `3.0.4`, `3.0.2`

---

### 3.1 iOS Onboarding Flow

- [ ] **3.1.1** — Create an `OnboardingViewModel` (ObservableObject). Published properties: `currentStep` (int, 1-4), `goal` (enum), `age`, `weightKg`, `heightCm`, `activityLevel` (enum), `dietaryPreferences` ([String]), `calculatedTargets` (optional struct), `customTargets` (optional struct). Methods: `nextStep()`, `previousStep()`, `submitProfile()`, `calculateTargets()`, `overrideTargets(calories, protein, carbs, fat)`.
  - Depends on: `2.1.1`

- [ ] **3.1.2** — Build `GoalSelectionView` (onboarding step 1). Two large tappable cards: "Lose Weight" (with a subtle icon, e.g., scale) and "Build Muscle" (with a dumbbell icon). Selected card highlights with accent color. "Next" button at bottom, disabled until a goal is selected. Writes selection to `OnboardingViewModel.goal`.
  - Depends on: `3.1.1`

- [ ] **3.1.3** — Build `BodyStatsView` (onboarding step 2). Form fields: age (number stepper or picker, range 13-100), weight (decimal input with kg label), height (decimal input with cm label), activity level (segmented picker or selectable list: Sedentary, Lightly Active, Moderately Active, Very Active — with one-line descriptions for each). "Next" button disabled until all fields are filled. Validate ranges (e.g., weight 30-300 kg). Writes to ViewModel.
  - Depends on: `3.1.2`

- [ ] **3.1.4** — Build `TargetsReviewView` (onboarding step 3). On appear, call `OnboardingViewModel.calculateTargets()` which hits `POST /api/users/targets` in auto mode. Display: daily calories (large number), protein/carbs/fat in grams (three cards). Each value has an "Edit" button that toggles an inline text field for manual override. "Use These Targets" primary button. "Edit" toggles switch to manual mode. Writes final values to ViewModel.
  - Depends on: `3.1.3`, `3.0.3`

- [ ] **3.1.5** — Build `DietaryPreferencesView` (onboarding step 4). Multi-select chip list: Vegetarian, Vegan, Keto, Gluten-Free. Each chip toggles on/off. "Skip" text button and "Finish" primary button. On tap "Finish", call `OnboardingViewModel.submitProfile()` which sends `POST /api/users/profile` and then navigates to Dashboard. Show loading state during API call.
  - Depends on: `3.1.4`, `3.0.1`

- [ ] **3.1.6** — Wire up `OnboardingFlow` as a container view using a `TabView` with `.tabViewStyle(.page)` or a custom `NavigationStack` with step-based navigation. Show a progress indicator (4 dots or a progress bar) at the top. Disable swipe-back on steps where data hasn't been saved. Connect to `AppView` so it displays after login when `has_profile == false`.
  - Depends on: `3.1.2`, `3.1.3`, `3.1.4`, `3.1.5`, `2.1.7`

---

## Phase 4 — Food Database & Search

> Seed the database, build search and barcode lookup APIs.

---

### 4.0 Food Data Seeding

- [ ] **4.0.1** — Write a seeding script `api/scripts/seed-usda.ts`. Download USDA FoodData Central's "Foundation Foods" and "SR Legacy" datasets (CSV/JSON from their public API). Parse each food item and insert into the `foods` table with `source = "usda"`. Map USDA fields to our schema: `description` → `name`, energy → `calories_per_100g`, protein/carbs/fat → respective fields. Generate default serving sizes from USDA's portion data. Run via `npx ts-node scripts/seed-usda.ts`. Log count of inserted records.
  - Depends on: `1.1.6`

- [ ] **4.0.2** — Write a script `api/scripts/seed-off-sample.ts` that fetches a sample batch (e.g., 10,000 popular products) from the Open Food Facts API (`https://world.openfoodfacts.org/api/v2/search`). Insert into `foods` table with `source = "open_food_facts"`, mapping `product_name` → `name`, `code` → `barcode`, `nutriments` → nutrition fields. Run and verify data is queryable.
  - Depends on: `1.1.6`

---

### 4.1 Food Search API

- [ ] **4.1.1** — Create `GET /api/foods/search?q=<query>&limit=20&offset=0` endpoint (protected). Implement PostgreSQL full-text search using `to_tsvector` and `ts_query` on the `foods.name` column. Alternatively, use Prisma's `contains` with the GIN index. Return results sorted by relevance. Include all nutrition fields and serving sizes in the response. Write integration test with seeded data.
  - Depends on: `4.0.1`, `4.0.2`, `2.0.5`

- [ ] **4.1.2** — Create `GET /api/foods/barcode/:barcode` endpoint (protected). Look up the `foods` table by barcode. If found, return the food item. If not found in local DB, make a live call to Open Food Facts API (`https://world.openfoodfacts.org/api/v0/product/<barcode>.json`), parse the response, insert into `foods` table (source = "open_food_facts"), and return it. If OFF also returns nothing, return 404. Write integration test.
  - Depends on: `1.1.6`, `2.0.5`

- [ ] **4.1.3** — Create `GET /api/foods/:id` endpoint (protected). Returns a single food item by ID, including all nutrition data, serving sizes, and `is_verified` status. Write integration test.
  - Depends on: `1.1.6`, `2.0.5`

---

## Phase 5 — Meal Logging (Backend)

> CRUD for meal logs, daily totals, and recent foods.

---

### 5.0 Meal Log API

- [ ] **5.0.1** — Create `POST /api/meals` endpoint (protected). Accepts `{ food_id, meal_slot, serving_size_label, serving_size_grams, logged_at }`. Calculate actual calories and macros: `(nutrition_per_100g * serving_size_grams) / 100`. Insert into `meal_logs`. Return the created entry with food details included. Validate that `meal_slot` is one of breakfast/lunch/dinner/snack and that `food_id` exists. Write integration test.
  - Depends on: `1.1.7`, `4.1.3`, `2.0.5`

- [ ] **5.0.2** — Create `GET /api/meals?date=YYYY-MM-DD` endpoint (protected). Returns all meal logs for the given date, grouped by meal slot. Include computed daily totals: `{ total_calories, total_protein, total_carbs, total_fat }`. Also include per-slot subtotals. Return food name and brand alongside each entry. Write integration test.
  - Depends on: `5.0.1`

- [ ] **5.0.3** — Create `DELETE /api/meals/:id` endpoint (protected). Deletes a meal log entry. Verify the entry belongs to `req.user.id` before deleting (return 403 if not). Return 204 on success. Write integration test.
  - Depends on: `5.0.1`

- [ ] **5.0.4** — Create `PUT /api/meals/:id` endpoint (protected). Allows updating `serving_size_label`, `serving_size_grams`, and `meal_slot`. Recalculate calories and macros based on new serving size. Verify ownership. Return updated entry. Write integration test.
  - Depends on: `5.0.1`

- [ ] **5.0.5** — Create `GET /api/meals/recent` endpoint (protected). Returns the user's 20 most recently logged unique food IDs, ordered by last logged date descending. Returns full food details for each. This powers the "Recents" section in the food logger. Write integration test.
  - Depends on: `5.0.1`

---

## Phase 6 — Food Logging (iOS)

> Dashboard, barcode scanner, food search UI, and meal logging screens.

---

### 6.0 Dashboard

- [ ] **6.0.1** — Create a `DashboardViewModel` (ObservableObject). Published properties: `dailyTotals` (calories, protein, carbs, fat), `targets` (from user targets), `mealSlots` (dictionary mapping each slot to its logged entries), `isLoading`, `selectedDate` (Date, defaults to today). Method: `loadDay(date)` which calls `GET /api/meals?date=` and `GET /api/users/profile` (for targets). Compute remaining values: `target - consumed`.
  - Depends on: `5.0.2`, `3.0.4`, `2.1.1`

- [ ] **6.0.2** — Build the `CalorieRingView` — a circular progress indicator using SwiftUI's `Circle` with `.trim(from:to:)`. Shows consumed / target calories. Large number in the center (e.g., "1,450 / 2,100"). Color transitions: green when under target, yellow when within 10%, red when over. Accepts `consumed` and `target` as parameters.
  - Depends on: `1.0.4`

- [ ] **6.0.3** — Build the `MacroProgressBar` — a horizontal progress bar component. Parameters: `label` (e.g., "Protein"), `current` (grams), `target` (grams), `color` (Color). Shows: label on the left, "85g / 120g" on the right, filled bar proportional to percentage. Reusable for protein, carbs, and fat.
  - Depends on: `1.0.4`

- [ ] **6.0.4** — Build the `MealSlotCard` — a collapsible card component for each meal slot. Parameters: `slotName` (String), `entries` ([MealLogEntry]), `slotTotal` (calories). Shows slot name and total calories in the header. Expands to show list of logged food items (name, serving, calories). Each item has a swipe-to-delete action. "+" button to add food to this slot.
  - Depends on: `1.0.4`

- [ ] **6.0.5** — Assemble the `DashboardView`. Layout (vertical scroll): `CalorieRingView` at the top, three `MacroProgressBar` views (protein, carbs, fat) below it, then four `MealSlotCard` views (Breakfast, Lunch, Dinner, Snacks). Pull-to-refresh calls `DashboardViewModel.loadDay(today)`. Tab bar at the bottom with: Dashboard, History, Settings icons. Connect to `DashboardViewModel`.
  - Depends on: `6.0.1`, `6.0.2`, `6.0.3`, `6.0.4`

---

### 6.1 Food Search & Logging

- [ ] **6.1.1** — Create a `FoodSearchViewModel` (ObservableObject). Published properties: `searchQuery` (String), `searchResults` ([Food]), `recentFoods` ([Food]), `isSearching` (bool). On `searchQuery` change (debounced 300ms), call `GET /api/foods/search?q=`. On view appear, call `GET /api/meals/recent` to populate recents. Use `Combine` for the debounce.
  - Depends on: `4.1.1`, `5.0.5`, `2.1.1`

- [ ] **6.1.2** — Build the `FoodSearchView`. Layout: search bar at top (SwiftUI `.searchable` modifier or custom `TextField`). Below it: "Recent" section with horizontal scroll of recent food chips. Below that: search results list showing food name, brand (if present), calories per serving, and an "Unverified" badge if `is_verified == false`. Tapping a food item navigates to `ServingSizeView`. "Scan Barcode" button (camera icon) in the navigation bar.
  - Depends on: `6.1.1`

- [ ] **6.1.3** — Build the barcode scanner screen using `AVFoundation`. Create a `BarcodeScannerView` using `UIViewControllerRepresentable` that wraps an `AVCaptureSession` with `AVMetadataObjectOutput` configured for EAN-8, EAN-13, and UPC-A barcode types. On detecting a barcode, call `GET /api/foods/barcode/:barcode`. If found, navigate to `ServingSizeView` with the food item. If not found, show an alert with option to "Add This Product" (navigates to community submission — built in Phase 8).
  - Depends on: `4.1.2`, `2.1.1`

- [ ] **6.1.4** — Build the `ServingSizeView`. Displays: food name, brand, nutrition per 100g. Serving size picker: `Picker` with predefined serving sizes from the food item's `serving_sizes` array, plus a "Custom (grams)" option. When a serving is selected, dynamically compute and display adjusted calories, protein, carbs, fat. Quantity stepper (1x, 2x, 3x...). "Add to [Meal Slot]" button at the bottom. The meal slot is passed in from the `MealSlotCard`'s "+" button.
  - Depends on: `6.1.2`

- [ ] **6.1.5** — Wire the "Add" action in `ServingSizeView`. On tap, call `POST /api/meals` with `food_id`, `meal_slot`, `serving_size_label`, `serving_size_grams`, and `logged_at = today`. On success, dismiss the food search flow and refresh the `DashboardViewModel`. Show a brief success toast/banner.
  - Depends on: `6.1.4`, `5.0.1`, `6.0.1`

- [ ] **6.1.6** — Implement swipe-to-delete on meal entries in `MealSlotCard`. On swipe, show confirmation, then call `DELETE /api/meals/:id`. On success, refresh the dashboard. Show undo toast (optional: delay the actual delete by 3 seconds to allow undo).
  - Depends on: `6.0.4`, `5.0.3`, `6.0.1`

- [ ] **6.1.7** — Implement edit functionality for logged meals. Tapping an existing meal entry in `MealSlotCard` opens `ServingSizeView` in edit mode (pre-filled with current serving size and quantity). On confirm, call `PUT /api/meals/:id`. Refresh dashboard on success.
  - Depends on: `6.1.4`, `5.0.4`, `6.0.1`

---

## Phase 7 — Favorites & Custom Meals

> Save and reuse favorite foods and custom meal combos.

---

### 7.0 Backend Favorites & Custom Meals

- [ ] **7.0.1** — Create `POST /api/favorites` endpoint (protected). Accepts `{ food_id }`. Inserts into `favorite_foods`. Returns 409 if already favorited. Write integration test.
  - Depends on: `1.1.9`, `2.0.5`

- [ ] **7.0.2** — Create `GET /api/favorites` endpoint (protected). Returns all of the user's favorite foods with full food details (name, brand, nutrition, serving sizes). Ordered by most recently added. Write integration test.
  - Depends on: `7.0.1`

- [ ] **7.0.3** — Create `DELETE /api/favorites/:foodId` endpoint (protected). Removes a food from favorites. Verify ownership. Return 204. Write integration test.
  - Depends on: `7.0.1`

- [ ] **7.0.4** — Create `POST /api/custom-meals` endpoint (protected). Accepts `{ name, items: [{ food_id, serving_size_label, serving_size_grams }] }`. Inserts into `custom_meals` and `custom_meal_items`. Returns the created custom meal with computed total nutrition (sum of all items). Write integration test.
  - Depends on: `1.1.10`, `2.0.5`

- [ ] **7.0.5** — Create `GET /api/custom-meals` endpoint (protected). Returns all user's custom meals with their items and per-meal total nutrition. Write integration test.
  - Depends on: `7.0.4`

- [ ] **7.0.6** — Create `DELETE /api/custom-meals/:id` endpoint (protected). Deletes a custom meal and its items (cascade). Verify ownership. Write integration test.
  - Depends on: `7.0.4`

- [ ] **7.0.7** — Create `POST /api/custom-meals/:id/log` endpoint (protected). Accepts `{ meal_slot, logged_at }`. Creates a `meal_logs` entry for every item in the custom meal (batch insert). Returns all created log entries. This is how "log a custom meal" works — it expands into individual food entries. Write integration test.
  - Depends on: `7.0.5`, `5.0.1`

---

### 7.1 iOS Favorites & Custom Meals UI

- [ ] **7.1.1** — Add a heart/star icon button on `ServingSizeView` and on each food search result. Tapping it calls `POST /api/favorites` (or `DELETE` if already favorited). Toggle icon fill state based on whether the food is in the user's favorites list. Pre-fetch the user's favorite food IDs on view appear.
  - Depends on: `7.0.1`, `7.0.2`, `7.0.3`, `6.1.2`

- [ ] **7.1.2** — Add a "Favorites" tab in `FoodSearchView` (alongside Recents and Search Results). Shows a list of favorited foods. Tapping one navigates to `ServingSizeView` for logging. Shows empty state message if no favorites yet.
  - Depends on: `7.1.1`, `6.1.2`

- [ ] **7.1.3** — Build `CreateCustomMealView`. Layout: text field for meal name, list of added food items (each showing name, serving, calories), "Add Food" button that pushes `FoodSearchView` in selection mode (returns selected food + serving size), running total of calories/macros at the bottom. "Save Meal" button calls `POST /api/custom-meals`. Accessible from Settings or from a "Create Custom Meal" option in the food search.
  - Depends on: `7.0.4`, `6.1.4`

- [ ] **7.1.4** — Add a "Custom Meals" tab in `FoodSearchView`. Lists saved custom meals (name, item count, total calories). Tapping a custom meal shows its items and a "Log All" button that calls `POST /api/custom-meals/:id/log`. On success, dismiss and refresh dashboard.
  - Depends on: `7.1.3`, `7.0.7`, `6.0.1`

---

## Phase 8 — Community Food Database

> User submissions, correction flow, and auto-correction engine.

---

### 8.0 Backend Community Foods

- [ ] **8.0.1** — Create `POST /api/foods/community` endpoint (protected). Accepts `{ name, brand, barcode, calories_per_100g, protein_per_100g, carbs_per_100g, fat_per_100g, serving_sizes }`. Inserts into `foods` table with `source = "community"` and `is_verified = false`. Returns the created food item. Validate that barcode doesn't already exist. Write integration test.
  - Depends on: `1.1.6`, `2.0.5`

- [ ] **8.0.2** — Create `POST /api/foods/:id/corrections` endpoint (protected). Accepts `{ corrected_calories_per_100g, corrected_protein_per_100g, corrected_carbs_per_100g, corrected_fat_per_100g }`. Inserts into `food_corrections` table. Returns 409 if user already submitted a correction for this food. Write integration test.
  - Depends on: `1.1.8`, `2.0.5`

- [ ] **8.0.3** — Build the threshold-based auto-correction engine. Create a service function `checkAndApplyCorrections(foodId)` that runs after each correction submission. Logic: (1) count total unique users who have logged or scanned this food (query `meal_logs` for distinct `user_id` where `food_id = X`), (2) count corrections for this food, (3) if corrections / total_scanners >= threshold (configurable, e.g., 0.7), compute the median of all corrected values and update the `foods` table. Mark food as `is_verified = true` after correction. Call this function at the end of `POST /api/foods/:id/corrections`. Write unit tests for the threshold logic with different scenarios.
  - Depends on: `8.0.2`, `5.0.1`

---

### 8.1 iOS Community Submission UI

- [ ] **8.1.1** — Build `SubmitFoodView`. Shown when barcode scan returns no result (linked from the 404 alert in `BarcodeScannerView`). Pre-fills the barcode. Fields: product name, brand (optional), calories per 100g, protein, carbs, fat. Optional: add serving sizes (label + grams, can add multiple). "Submit" button calls `POST /api/foods/community`. On success, navigate to `ServingSizeView` with the newly created food so the user can immediately log it.
  - Depends on: `8.0.1`, `6.1.3`, `6.1.4`

- [ ] **8.1.2** — Add a "Report Incorrect Info" button on `ServingSizeView` (visible when viewing a food item's details). Tapping it opens `CorrectionFormView`: shows current nutrition values, allows the user to enter corrected values for each field. "Submit Correction" calls `POST /api/foods/:id/corrections`. Show success confirmation. The corrected values are applied to the user's current log entry only (their personal log uses whatever serving they entered).
  - Depends on: `8.0.2`, `6.1.4`

---

## Phase 9 — History & Progress Charts

> Daily log browsing, weekly/monthly summaries, trend visualization.

---

### 9.0 Backend History & Summaries

- [ ] **9.0.1** — Create `GET /api/meals/summary?from=YYYY-MM-DD&to=YYYY-MM-DD` endpoint (protected). Returns daily aggregated totals for each day in the range: `[{ date, total_calories, total_protein, total_carbs, total_fat, meal_count }]`. Uses a SQL query that groups `meal_logs` by `logged_at` date. Write integration test with multiple days of data.
  - Depends on: `5.0.1`, `2.0.5`

- [ ] **9.0.2** — Create `GET /api/meals/weekly-average` endpoint (protected). Returns the current week's (Monday-Sunday) daily averages for calories, protein, carbs, fat. Also returns the number of days logged this week. Write integration test.
  - Depends on: `9.0.1`

---

### 9.1 iOS History & Charts

- [ ] **9.1.1** — Create a `HistoryViewModel` (ObservableObject). Published properties: `selectedDate` (Date), `dailyLog` (meal entries for selected date), `weeklySummary` ([DailyTotal] for the current week), `monthlySummary` ([DailyTotal] for the current month). Methods: `loadDay(date)`, `loadWeek()`, `loadMonth()`. Calls `GET /api/meals?date=` for daily and `GET /api/meals/summary?from=&to=` for ranges.
  - Depends on: `5.0.2`, `9.0.1`, `2.1.1`

- [ ] **9.1.2** — Build `HistoryView` with a calendar date picker at the top (use SwiftUI `DatePicker` with `.graphical` style or a horizontal scrollable week strip). Selecting a date loads that day's log below: calorie/macro totals for the day, then meal slot sections (same layout as dashboard meal slots, but read-only). "Today" button snaps back to the current date.
  - Depends on: `9.1.1`

- [ ] **9.1.3** — Build `WeeklySummaryCard` component. Shows: average daily calories (vs target), average protein/carbs/fat, best day (closest to target), number of days logged. Use simple text and progress bars. Embed this in `HistoryView` above the daily detail.
  - Depends on: `9.1.1`, `9.0.2`

- [ ] **9.1.4** — Build `TrendChartsView` using Swift Charts framework. Create a line chart showing daily calories over the past 30 days with a horizontal goal line. Below it, three smaller line charts for protein, carbs, and fat over the same period. X-axis: dates. Y-axis: grams/calories. Color-code each macro. Add a segmented control to switch between 7-day, 30-day, and 90-day views. Each view fetches the appropriate range from `GET /api/meals/summary`.
  - Depends on: `9.1.1`, `9.0.1`

- [ ] **9.1.5** — Add `HistoryView` and `TrendChartsView` to the main tab bar. Tab bar items: Dashboard (house icon), History (calendar icon), Charts (chart icon), Settings (gear icon). Wire navigation in `AppView`.
  - Depends on: `9.1.2`, `9.1.4`, `6.0.5`, `2.1.7`

---

## Phase 10 — Macro Coach AI

> Rule engine, LLM integration, smart trigger, and debrief UI.

---

### 10.0 Python AI Microservice Setup

- [ ] **10.0.1** — Initialize the Python project inside `ai-service/`. Create `pyproject.toml` or `requirements.txt` with: `fastapi`, `uvicorn`, `pydantic`, `httpx`. Create `main.py` with a FastAPI app and a `GET /health` endpoint. Create a `Dockerfile` for containerized deployment. Verify the service starts and responds on port 8001.
  - Depends on: `1.0.1`

- [ ] **10.0.2** — Define Pydantic request/response models. `CoachRequest`: `user_id`, `date`, `daily_totals` (cal/protein/carbs/fat consumed), `targets` (cal/protein/carbs/fat goals), `dietary_preferences` ([str]), `goal` (lose_weight/build_muscle), `tier` (free/pro), `weekly_history` (optional list of past 7 days' totals). `CoachResponse`: `content` (string — the debrief text), `tier` (free/pro).
  - Depends on: `10.0.1`

---

### 10.1 Rule Engine (Free Tier)

- [ ] **10.1.1** — Build the rule engine in `ai-service/services/rule_engine.py`. Function `generate_free_debrief(request: CoachRequest) -> str`. Logic: (1) Compare each macro to target, compute percentages. (2) Build sentences using templates: calorie summary ("You ate X of your Y calorie goal — [great job / a bit over / under]"), per-macro summary ("Protein: 85g of 120g (71%)"). (3) Add one actionable insight based on the biggest gap (e.g., "You were short on protein today — try adding a high-protein snack tomorrow"). Return the assembled string. Write unit tests with various input scenarios.
  - Depends on: `10.0.2`

- [ ] **10.1.2** — Create `POST /api/coach/debrief` endpoint in the Python service. Accepts `CoachRequest`. If `tier == "free"`, call the rule engine. Return `CoachResponse`. Write integration test.
  - Depends on: `10.1.1`

---

### 10.2 LLM Coach (Pro Tier)

- [ ] **10.2.1** — Install the Anthropic Python SDK (`anthropic`) or OpenAI SDK. Create `ai-service/services/llm_coach.py`. Build a `generate_pro_debrief(request: CoachRequest) -> str` function. Construct a system prompt that defines the Macro Coach persona: friendly, encouraging, plain-English, non-judgmental nutritional coach for beginners. Include the user's goal, dietary preferences, and daily/weekly data in the user message. Call the LLM API. Parse and return the response content. Use temperature ~0.7 for natural tone.
  - Depends on: `10.0.2`

- [ ] **10.2.2** — Build the prompt template in `ai-service/services/prompt_manager.py`. Function `build_prompt(request: CoachRequest) -> dict` that returns `{ system_prompt, user_message }`. System prompt defines persona and output guidelines (keep under 200 words, use plain language, mention specific foods the user ate, give 1-2 actionable tips). User message injects: today's data (each meal slot with foods and totals), targets, % achieved, dietary tags, and if `weekly_history` is present, weekly patterns. Write unit tests that verify the prompt includes the correct data.
  - Depends on: `10.0.2`

- [ ] **10.2.3** — Build the trend analyzer in `ai-service/services/trend_analyzer.py`. Function `analyze_trends(weekly_history: list[DailyTotal], targets: Targets) -> str`. Detects patterns: (1) consistently under/over on a specific macro, (2) weekday vs weekend differences, (3) improving or declining trend. Returns a 1-2 sentence trend summary string (e.g., "You tend to eat more carbs on weekends" or "Your protein intake has been improving over the past week"). Write unit tests.
  - Depends on: `10.0.2`

- [ ] **10.2.4** — Update the `POST /api/coach/debrief` endpoint to handle `tier == "pro"`. Call `build_prompt()`, then `generate_pro_debrief()`. If `weekly_history` is provided, also call `analyze_trends()` and append the trend insight to the LLM response. Return `CoachResponse`. Write integration test (mock the LLM API call).
  - Depends on: `10.2.1`, `10.2.2`, `10.2.3`, `10.1.2`

---

### 10.3 Smart Trigger & Notifications (Node.js)

- [ ] **10.3.1** — Create a `coach_trigger_status` table (or add fields to `users`): `last_meal_logged_at` (timestamp), `debrief_sent_today` (boolean, resets daily). On every `POST /api/meals`, update `last_meal_logged_at` to `now()`. Add this to the meal log controller.
  - Depends on: `5.0.1`, `1.1.3`

- [ ] **10.3.2** — Create a scheduled job (using `node-cron` or `bull` queue) that runs every 30 minutes. For each user where: (a) `last_meal_logged_at` is more than 1.5 hours ago, (b) `last_meal_logged_at` is today, and (c) `debrief_sent_today == false`: trigger the debrief flow. Mark `debrief_sent_today = true`. Reset all `debrief_sent_today` flags at midnight. Write unit test for the filtering logic.
  - Depends on: `10.3.1`

- [ ] **10.3.3** — Implement the debrief trigger flow. When the cron job identifies an eligible user: (1) Fetch their day's meal data via internal call to `GET /api/meals?date=today`, (2) Fetch their profile/targets, (3) Fetch their last 7 days via `GET /api/meals/summary`, (4) Build a `CoachRequest` and call the Python AI service's `POST /api/coach/debrief`, (5) Save the response to `coach_sessions` table, (6) Send a push notification. Write integration test with mocked AI service.
  - Depends on: `10.3.2`, `10.2.4`, `1.1.11`, `9.0.1`

- [ ] **10.3.4** — Set up APNs push notification delivery. Install `apn` npm package. Create `src/services/notification.service.ts`. Function `sendPushNotification(deviceToken, title, body, data)`. Configure with APNs key (.p8 file), team ID, and bundle ID from env. Send notification with title: "Your Macro Coach debrief is ready" and body: a preview of the first sentence. Include `{ session_id }` in the notification payload so the app can deep-link to the debrief screen. Write integration test with mock APNs.
  - Depends on: `1.2.2`

- [ ] **10.3.5** — Create `POST /api/users/device-token` endpoint (protected). Accepts `{ device_token }`. Stores/updates the user's APNs device token in the `users` table (add `device_token` column). Called by the iOS app after obtaining notification permission. Write integration test.
  - Depends on: `2.0.5`, `1.1.3`

---

### 10.4 iOS Macro Coach UI

- [ ] **10.4.1** — Request push notification permission on iOS. In `AppDelegate` or on first dashboard load, call `UNUserNotificationCenter.requestAuthorization(options: [.alert, .sound])`. On grant, register for remote notifications. In `didRegisterForRemoteNotificationsWithDeviceToken`, convert the device token to a hex string and call `POST /api/users/device-token`.
  - Depends on: `10.3.5`, `6.0.5`

- [ ] **10.4.2** — Create `GET /api/coach/sessions?date=YYYY-MM-DD` endpoint in the Node.js API (protected). Returns the coach session for the given date (if it exists). Returns 404 if no debrief yet. This is called when the user opens the Macro Coach screen. Write integration test.
  - Depends on: `1.1.11`, `2.0.5`

- [ ] **10.4.3** — Build `MacroCoachView` in SwiftUI. Layout: date at the top, the debrief text displayed in a card with friendly typography (large body text, not a code block). If the debrief includes a trend section, show it in a separate card below with a "Weekly Trends" header. Show a loading skeleton if fetching. Show an empty state ("No debrief yet — log your meals and check back tonight!") if no session exists. Call `GET /api/coach/sessions?date=today` on appear.
  - Depends on: `10.4.2`, `2.1.1`

- [ ] **10.4.4** — Handle push notification deep linking. When the user taps the Macro Coach notification, the app should open directly to `MacroCoachView` for today's date. In `AppDelegate.didReceive` or `UNUserNotificationCenterDelegate.didReceive`, extract `session_id` from notification payload and navigate to the coach screen. If app was not running, handle the launch notification in `AppView`.
  - Depends on: `10.4.1`, `10.4.3`, `2.1.7`

- [ ] **10.4.5** — Add a "Macro Coach" entry point to the Dashboard. Below the meal slots, add a card: if today's debrief exists, show a preview (first ~50 chars) with "Read more →". If no debrief yet, show "Your debrief will arrive after your last meal". Tapping navigates to `MacroCoachView`.
  - Depends on: `10.4.3`, `6.0.5`

---

## Phase 11 — Offline Support

> Core Data caching and background sync.

---

### 11.0 Offline Meal Logging

- [ ] **11.0.1** — Set up Core Data stack in the iOS project. Create a `.xcdatamodeld` file with entities: `CachedMealLog` (mirrors `meal_logs` fields plus a `sync_status` enum: synced/pending/failed and a `local_id` UUID), `CachedFood` (mirrors food fields for offline access to recently used foods). Create a `PersistenceController` singleton.
  - Depends on: `1.0.4`

- [ ] **11.0.2** — Modify the meal logging flow: when the user adds a meal, first save to Core Data with `sync_status = pending`. Then attempt the `POST /api/meals` API call. On success, update `sync_status = synced` and store the server ID. On network failure, leave as `pending`. The dashboard should read from Core Data so it works offline.
  - Depends on: `11.0.1`, `6.1.5`

- [ ] **11.0.3** — Build a `SyncEngine` service. On app launch and when network connectivity changes (using `NWPathMonitor`), find all Core Data `CachedMealLog` entries with `sync_status = pending`. For each, call `POST /api/meals`. On success, update to `synced`. On 409 (duplicate), mark as `synced`. On other failures, increment a retry counter. Log sync results. Limit batch size to 50 entries.
  - Depends on: `11.0.2`

- [ ] **11.0.4** — Cache recently searched and recently logged foods to Core Data. When a food is fetched from the API, upsert it into `CachedFood`. When offline, the food search shows only cached foods (with a banner: "Offline — showing saved foods only"). Barcode scan shows "Barcode scan requires internet" message when offline.
  - Depends on: `11.0.1`, `6.1.1`, `6.1.3`

- [ ] **11.0.5** — Create a `NetworkMonitor` utility using `NWPathMonitor`. Publish a `@Published var isConnected: Bool` property. Inject this as an environment object. Use it to show/hide offline banners throughout the app and to control whether API calls or Core Data reads are used.
  - Depends on: `1.0.4`

---

## Phase 12 — Settings & Profile Management

> User settings, profile editing, goal adjustment.

---

### 12.0 iOS Settings Screen

- [ ] **12.0.1** — Build `SettingsView` in SwiftUI. Sections: **Account** (email, auth provider — read only), **Profile** (link to edit profile), **Nutrition Goals** (link to edit targets), **Dietary Preferences** (link to edit), **Subscription** (current plan, upgrade/manage), **About** (app version, privacy policy link), **Log Out** button. Use `List` with grouped style.
  - Depends on: `3.0.4`, `2.1.7`

- [ ] **12.0.2** — Build `EditProfileView`. Pre-fills current profile data. Allows editing: weight, height, activity level, goal. On save, call `PUT /api/users/profile`. If targets are auto-calculated, show a confirmation: "Updating your profile will recalculate your daily targets. Continue?". Refresh profile data on success.
  - Depends on: `3.0.5`, `12.0.1`

- [ ] **12.0.3** — Build `EditTargetsView`. Shows current targets (calories, protein, carbs, fat) with editable text fields. Toggle between "Auto-calculated" and "Custom". Switching to auto recalculates from profile. Switching to custom allows free editing. Save calls `POST /api/users/targets` (with appropriate mode). Show a calorie/macro breakdown pie chart as a preview.
  - Depends on: `3.0.3`, `12.0.1`

- [ ] **12.0.4** — Build `EditDietaryPreferencesView`. Same chip multi-select as onboarding step 4 (Vegetarian, Vegan, Keto, Gluten-Free), pre-populated with current selections. Save calls `PUT /api/users/profile` with updated `dietary_preferences` array.
  - Depends on: `3.0.5`, `12.0.1`

- [ ] **12.0.5** — Implement logout. On "Log Out" tap, show confirmation alert. On confirm: clear JWT from `TokenStore` (Keychain), clear Core Data caches, reset `AuthViewModel.isAuthenticated = false` (which triggers navigation back to `LoginView`).
  - Depends on: `12.0.1`, `2.1.2`, `11.0.1`

---

## Phase 13 — Monetization

> Pro subscription, App Store integration, ad framework, feature gating.

---

### 13.0 Backend Subscription Management

- [ ] **13.0.1** — Create `POST /api/subscriptions/verify` endpoint (protected). Accepts `{ receipt_data }` (App Store receipt). Verifies the receipt with Apple's `/verifyReceipt` endpoint (or use the newer App Store Server API). On valid receipt with active subscription, update `users.subscription_status = "pro"`. Store transaction ID to prevent replay. Return `{ status: "pro", expiry_date }`. Write integration test with mocked Apple response.
  - Depends on: `1.1.3`, `2.0.5`

- [ ] **13.0.2** — Create `GET /api/subscriptions/status` endpoint (protected). Returns the user's current subscription status and expiry date. If `subscription_status = "pro"` but expiry has passed, downgrade to "free" and return the updated status. Write integration test.
  - Depends on: `13.0.1`

---

### 13.1 iOS Subscription & Ads

- [ ] **13.1.1** — Set up StoreKit 2 in the iOS project. Define product IDs for monthly and annual plans in App Store Connect (e.g., `com.nutritrack.pro.monthly`, `com.nutritrack.pro.annual`). Create a `StoreManager` class that loads products using `Product.products(for:)`, handles purchasing with `Product.purchase()`, and listens for transaction updates via `Transaction.updates`.
  - Depends on: `1.0.4`

- [ ] **13.1.2** — Build `SubscriptionView` (paywall screen). Shows: feature comparison (Free vs Pro), monthly price, annual price with "Save X%" badge, "Subscribe" button for each plan, "Restore Purchases" button. On successful purchase, send receipt to `POST /api/subscriptions/verify`. On verification success, update the local user model to `pro`. Use clean, minimal design — no dark patterns.
  - Depends on: `13.1.1`, `13.0.1`

- [ ] **13.1.3** — Implement feature gating throughout the iOS app. Create a `SubscriptionManager` (ObservableObject) with a `isPro: Bool` property (fetched from `GET /api/subscriptions/status` on app launch). Gate: (a) Macro Coach — free users see rule-based debrief, show "Upgrade for personalized coaching" CTA on the coach screen; (b) export data — show lock icon with upgrade prompt. Inject `SubscriptionManager` as an environment object.
  - Depends on: `13.1.2`, `13.0.2`, `10.4.3`

- [ ] **13.1.4** — Integrate an ad framework (e.g., Google AdMob) for the free tier. Add a banner ad at the bottom of the `DashboardView` and `HistoryView`. Only show ads when `SubscriptionManager.isPro == false`. Follow Apple's ad guidelines (no interstitials on first launch, ads must not obscure content). Add AdMob SDK via SPM.
  - Depends on: `13.1.3`, `6.0.5`, `9.1.2`

---

## Phase 14 — Testing, Polish & Launch

> End-to-end testing, performance optimization, beta, and App Store submission.

---

### 14.0 Testing

- [ ] **14.0.1** — Write end-to-end API tests covering the full user journey: register → create profile → set targets → search food → log meal → get daily totals → get weekly summary → trigger coach debrief → verify coach session saved. Use a test database with seeded food data. Run as part of CI.
  - Depends on: `10.3.3`, `9.0.1`, `8.0.3`

- [ ] **14.0.2** — Write iOS UI tests using XCTest UI testing framework. Cover: login flow, onboarding flow (4 steps), log a meal from search, log a meal from barcode, view dashboard with updated totals, view history, open Macro Coach screen. Use mock API responses for deterministic tests.
  - Depends on: `10.4.5`, `9.1.5`, `13.1.3`

- [ ] **14.0.3** — Test offline flow manually: enable airplane mode, log a meal, verify it appears on dashboard, re-enable connectivity, verify the meal syncs and server data matches. Document as a manual QA checklist.
  - Depends on: `11.0.3`

- [ ] **14.0.4** — Load test the food search endpoint. Use `k6` or `autocannon` to send 100 concurrent search requests. Verify response time stays under 500ms (NFR-03). If too slow, add a caching layer (in-memory LRU cache for the top 1000 searches) or optimize the PostgreSQL query.
  - Depends on: `4.1.1`

---

### 14.1 Performance & Polish

- [ ] **14.1.1** — Profile the iOS app using Xcode Instruments. Check: app launch time (target < 2s), dashboard scroll performance (target 60fps), memory usage during barcode scanning. Fix any identified bottlenecks: lazy load images, optimize Core Data fetch requests, reduce view re-renders.
  - Depends on: `14.0.2`

- [ ] **14.1.2** — Add loading states and error handling across all iOS screens. Every API call should show: loading indicator during fetch, error message with retry button on failure, empty state message when data is empty (e.g., "No meals logged yet — tap + to add your first meal").
  - Depends on: `14.0.2`

- [ ] **14.1.3** — Polish the UI: consistent spacing, font sizes (use Dynamic Type for accessibility), color palette (define in an `Asset Catalog` with dark mode support), haptic feedback on key actions (logging a meal, favoriting), smooth animations on card expand/collapse and progress ring fill.
  - Depends on: `14.1.2`

---

### 14.2 Beta & Launch

- [ ] **14.2.1** — Deploy the Node.js API and Python AI service to a cloud provider (e.g., Railway, Render, or AWS). Set up environment variables. Configure a managed PostgreSQL instance for production. Run the USDA/OFF seed scripts against the production database. Verify all endpoints work in production.
  - Depends on: `14.0.1`

- [ ] **14.2.2** — Set up Sentry for error tracking: install `@sentry/node` in the API, `sentry-sdk` in the Python service, and the Sentry iOS SDK. Configure DSNs, enable crash reporting and performance monitoring. Verify errors are captured in the Sentry dashboard.
  - Depends on: `14.2.1`

- [ ] **14.2.3** — Set up basic analytics tracking. Instrument key events: user_registered, onboarding_completed, meal_logged, barcode_scanned, food_searched, coach_debrief_viewed, subscription_purchased. Use a lightweight service (Mixpanel, PostHog, or custom event logging to the database). Add analytics calls on the iOS side at each event point.
  - Depends on: `14.2.1`, `14.1.3`

- [ ] **14.2.4** — Distribute the app via TestFlight for beta testing. Upload a build to App Store Connect, add internal testers (minimum 5-10 people). Create a beta feedback form (Google Form or TestFlight's built-in feedback). Run beta for 1-2 weeks. Collect and triage feedback.
  - Depends on: `14.2.2`, `14.2.3`, `14.1.3`

- [ ] **14.2.5** — Prepare App Store listing. Write app description (concise, benefit-focused), create 6.5" and 5.5" screenshots for key screens (onboarding, dashboard, food logging, Macro Coach, charts). Add keywords. Set pricing (app is free, in-app purchases for Pro). Write privacy policy and terms of service. Set age rating.
  - Depends on: `14.2.4`

- [ ] **14.2.6** — Address beta feedback: fix critical bugs, polish UX issues, adjust copy/wording. Create a final release build. Submit to App Store for review. Monitor review status and respond to any reviewer questions.
  - Depends on: `14.2.5`

- [ ] **14.2.7** — Post-launch monitoring checklist. After app goes live: monitor Sentry for crash-free rate (target > 99%), check API error rates, verify push notifications are being delivered, monitor subscription purchases, review initial user analytics (drop-off points, DAU). Set up alerts for API downtime and error spikes.
  - Depends on: `14.2.6`

---

## Dependency Graph Summary

```
Phase 1 (Scaffolding)
  └── Phase 2 (Auth)
        └── Phase 3 (Onboarding)
        │     └── Phase 6 (Dashboard & Logging UI)
        │           └── Phase 7 (Favorites & Custom Meals)
        │           └── Phase 8 (Community Database)
        │           └── Phase 11 (Offline Support)
        │           └── Phase 12 (Settings)
        └── Phase 4 (Food Database)
        │     └── Phase 5 (Meal Logging API)
        │           └── Phase 6 (Dashboard & Logging UI)
        │           └── Phase 9 (History & Charts)
        │                 └── Phase 10 (Macro Coach)
        │                       └── Phase 13 (Monetization)
        │                             └── Phase 14 (Testing & Launch)
```

---

*Document Version: 1.0*
*Last Updated: March 10, 2026*
