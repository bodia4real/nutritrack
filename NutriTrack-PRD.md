# NutriTrack - Product Requirements Document

## 1. Project Overview

### Vision
NutriTrack is a clean, beginner-friendly iOS nutrition tracking app that helps users starting their fitness or diet journey log meals, track daily calories and macros, and set personal goals. The key differentiator is **Macro Coach** — an AI-powered evening debrief that delivers plain-English insights about the user's day, not just numbers.

### Target Audience
**Beginner fitness and diet users** — people starting a weight loss or muscle gain journey who need guidance and clarity, not spreadsheets. They may not understand macros yet and benefit from actionable, human-readable coaching rather than raw data.

### Platform Strategy
- **Phase 1 (MVP):** Native iOS app (Swift/SwiftUI)
- **Phase 2:** Web companion dashboard

### Monetization
- **Free tier:** Core tracking + rule-based Macro Coach summaries + ads
- **Pro tier:** Full LLM-powered AI coaching, trend graphs, data export, meal planning suggestions, recipe recommendations, ad-free experience
- **Pricing:** Monthly subscription + discounted annual plan

---

## 2. Core Requirements

### Functional Requirements
| ID | Requirement | Priority |
|----|-------------|----------|
| FR-01 | Users can create an account via email/password, Apple Sign-In, or Google Sign-In | Must Have |
| FR-02 | Users complete onboarding to set their goal (lose weight or build muscle), enter body stats, and select dietary preferences | Must Have |
| FR-03 | App auto-calculates daily calorie and macro targets using Mifflin-St Jeor formula, with manual override option | Must Have |
| FR-04 | Users can log food via barcode scan, food database search, or custom meal selection | Must Have |
| FR-05 | Users can log meals across four fixed slots: Breakfast, Lunch, Dinner, Snacks | Must Have |
| FR-06 | Users can save favorite foods and custom meal combos for quick re-logging | Must Have |
| FR-07 | Macro Coach delivers an AI-powered evening debrief after the user's last meal | Must Have |
| FR-08 | Users can view daily logs, weekly/monthly summaries, and visual trend charts | Must Have |
| FR-09 | Offline meal logging with sync when back online | Must Have |
| FR-10 | Community-powered food database with crowdsourced corrections | Should Have |
| FR-11 | Dietary preference tags (vegetarian, vegan, keto, gluten-free) influence Macro Coach suggestions | Should Have |

### Non-Functional Requirements
| ID | Requirement |
|----|-------------|
| NFR-01 | App should load and be usable within 2 seconds on modern iPhones |
| NFR-02 | Offline-logged meals must sync reliably when connectivity is restored |
| NFR-03 | Food search results should return within 500ms |
| NFR-04 | Barcode scan should identify products within 1 second |
| NFR-05 | AI coaching responses should generate within 5 seconds |

---

## 3. Core Features

### 3.1 Onboarding & Goal Setting
- User selects their primary goal: **Lose Weight** or **Build Muscle**
- User enters: age, weight, height, activity level
- App auto-calculates daily targets (calories, protein, carbs, fat) using Mifflin-St Jeor formula
- User can manually override any calculated target
- User selects dietary preferences: vegetarian, vegan, keto, gluten-free (optional, multi-select)

### 3.2 Food Logging
- **Barcode Scanner:** Scans product barcodes and pulls nutrition data from the database
- **Food Search:** Search across USDA FoodData Central (generic foods) + Open Food Facts (packaged products) + community submissions
- **Serving Selection:** Default to common serving sizes (1 cup, 1 slice, 1 piece) with option to switch to manual gram entry
- **Quick Access:**
  - Recently logged foods shown at the top of search
  - Favorite (starred) individual foods
  - Custom meals — saved food combinations (e.g., "My morning oatmeal" = oats + banana + peanut butter)
- **Meal Slots:** Four fixed categories — Breakfast, Lunch, Dinner, Snacks

### 3.3 Community Food Database & Correction System
- When a barcode scan returns no result, the user can submit the product with nutrition info
- Newly submitted foods are tagged as **"Unverified"** with a visual indicator
- If another user scans the same product and finds incorrect nutrition data, they can:
  - Manually correct the values for their own log
  - Flag the product as "Not Correct" and submit their corrected values
- **Threshold-based auto-correction:** When a defined percentage of users who scanned a product flag it as incorrect with similar corrected values, the product info auto-updates for everyone

### 3.4 Daily Dashboard
- **Hero element:** Large calorie progress ring/bar showing consumed vs. remaining
- **Macro breakdown:** Prominent display of protein, carbs, and fat progress — equal visual weight, not hidden
- **Meal slots:** Four sections (Breakfast, Lunch, Dinner, Snacks) with logged foods and per-meal totals
- **Quick add:** Easy entry point to log food from the dashboard

### 3.5 Macro Coach (AI Evening Debrief)
- **Trigger:** Smart trigger — fires after the user logs their last meal and no activity for 1-2 hours
- **Delivery:** Push notification leading to a conversational debrief screen

#### Content Tiers:

**Free Tier (Rule-Based):**
- Daily summary: how the user performed against calorie and macro goals
- Simple template-based insights (e.g., "You hit 80% of your protein goal today")

**Pro Tier (LLM-Powered):**
- Personalized, conversational daily summary
- Actionable tips tailored to the user's dietary preferences (e.g., "Try swapping your afternoon snack for Greek yogurt tomorrow to hit your protein target" — or tofu for vegetarian users)
- Weekly trend analysis and pattern recognition (e.g., "You tend to undereat protein on weekdays and overeat carbs on weekends")
- Tone: plain English, encouraging, non-judgmental

### 3.6 History & Progress Tracking
- **Daily log view:** Scroll through past days to see all logged foods and totals
- **Weekly/monthly summaries:** Aggregated averages and totals
- **Visual trend charts:** Graphs showing calorie and macro trends over time
- *Note: All tracking features available to all users at MVP launch. Trend charts to be moved behind Pro tier post-MVP.*

### 3.7 Notifications
- **Macro Coach debrief only** — no meal reminders, no motivational nudges, no streaks
- Minimal and respectful; the app is there when the user needs it

### 3.8 Offline Support
- Users can log meals while offline
- Data syncs automatically when connectivity is restored
- Barcode scanning and food search require internet
- AI coaching requires internet

---

## 4. Core Components

### 4.1 iOS App (Client)
| Component | Description |
|-----------|-------------|
| **AuthModule** | Handles email/password, Apple Sign-In, and Google Sign-In authentication flows |
| **OnboardingFlow** | Multi-step screens for goal selection, body stats input, macro calculation, dietary preference selection |
| **DashboardView** | Main screen with calorie ring, macro progress bars, meal slot sections |
| **FoodLogger** | Barcode scanner (AVFoundation), food search interface, serving size picker, meal slot assignment |
| **FavoritesManager** | Save/retrieve starred foods and custom meal combinations |
| **MacroCoachView** | Evening debrief screen displaying AI-generated insights in a chat-like format |
| **HistoryView** | Calendar-based daily log browser, weekly/monthly summary cards |
| **ChartsView** | Trend graphs for calories and macros over time (Swift Charts) |
| **OfflineSyncEngine** | Core Data local cache for offline logging, background sync with conflict resolution |
| **SettingsView** | Profile editing, goal/macro adjustment, dietary preferences, Pro subscription management |

### 4.2 Node.js API Server (Main Backend)
| Component | Description |
|-----------|-------------|
| **Auth Service** | User registration, login, session management, social auth token verification |
| **User Service** | Profile management, goal/macro storage, dietary preferences |
| **Food Service** | Unified search across USDA + Open Food Facts + community database, barcode lookup |
| **Meal Log Service** | CRUD for daily meal logs, offline sync reconciliation |
| **Community Food Service** | User-submitted food entries, correction submissions, threshold-based auto-correction engine |
| **Favorites Service** | Starred foods and custom meal CRUD |
| **Subscription Service** | Pro tier management, receipt validation (App Store) |
| **Notification Service** | Smart trigger logic for Macro Coach, push notification dispatch (APNs) |

### 4.3 Python AI Microservice
| Component | Description |
|-----------|-------------|
| **Rule Engine** | Template-based daily summaries for free tier users |
| **LLM Coach** | Sends structured user data (daily/weekly intake, goals, preferences) to LLM API, returns personalized coaching |
| **Trend Analyzer** | Aggregates user data over time, detects patterns (weekday vs weekend, consistent shortfalls) |
| **Prompt Manager** | Constructs and manages LLM prompts with user context, ensures consistent tone and quality |

### 4.4 Database (PostgreSQL)
| Table/Domain | Description |
|--------------|-------------|
| **users** | Account info, auth credentials, subscription status |
| **user_profiles** | Age, weight, height, activity level, goals, dietary preferences |
| **user_targets** | Daily calorie and macro targets (auto-calculated or manual) |
| **foods** | Master food database (USDA + Open Food Facts sourced entries) |
| **community_foods** | User-submitted food entries with verification status |
| **food_corrections** | Submitted corrections per product, used for threshold calculations |
| **meal_logs** | Daily meal entries linked to user, meal slot, food item, serving size |
| **favorite_foods** | User-starred individual foods |
| **custom_meals** | User-created meal combinations with linked food items |
| **coach_sessions** | Stored Macro Coach debrief history per user per day |

---

## 5. App/User Flow

### 5.1 First-Time User Flow
```
App Launch
  └── Sign Up Screen
        ├── Email + Password
        ├── Continue with Apple
        └── Continue with Google
              └── Onboarding Step 1: Select Goal
                    ├── Lose Weight
                    └── Build Muscle
                          └── Onboarding Step 2: Enter Body Stats
                                └── Age, Weight, Height, Activity Level
                                      └── Onboarding Step 3: Review Calculated Targets
                                            ├── Accept auto-calculated targets
                                            └── Override with custom values
                                                  └── Onboarding Step 4: Dietary Preferences (optional)
                                                        ├── Vegetarian
                                                        ├── Vegan
                                                        ├── Keto
                                                        └── Gluten-Free
                                                              └── Dashboard (Home Screen)
```

### 5.2 Daily Usage Flow
```
Open App
  └── Dashboard
        ├── View calorie + macro progress
        ├── Tap meal slot (Breakfast / Lunch / Dinner / Snacks)
        │     └── Food Logging Screen
        │           ├── Search food database
        │           ├── Scan barcode
        │           ├── Select from Recents
        │           ├── Select from Favorites
        │           └── Select a Custom Meal
        │                 └── Select serving size (preset or grams)
        │                       └── Confirm → Added to meal slot → Return to Dashboard
        ├── View History (past days, summaries, charts)
        └── Settings (edit profile, goals, preferences, manage Pro)
```

### 5.3 Macro Coach Flow
```
User logs last meal of the day
  └── 1-2 hours of inactivity detected
        └── Push Notification: "Your daily debrief is ready"
              └── User taps notification
                    └── Macro Coach Screen
                          ├── [Free] Rule-based summary
                          │     └── "You ate 1,850 of your 2,100 cal goal. Protein was at 72%."
                          └── [Pro] LLM-powered coaching
                                ├── Personalized daily summary
                                ├── Actionable tips for tomorrow
                                └── Weekly trend insights
```

### 5.4 Community Correction Flow
```
User scans barcode
  └── Product found but data looks wrong
        └── User taps "Report Incorrect Info"
              └── User enters corrected nutrition values
                    └── Correction saved to food_corrections table
                          └── System checks: has X% of scanners flagged this product?
                                ├── No → Product stays as-is (flagged corrections stored)
                                └── Yes → Product auto-updates with corrected values for all users
```

---

## 6. Tech Stack

### Client (iOS)
| Layer | Technology |
|-------|------------|
| Language | Swift |
| UI Framework | SwiftUI |
| Charts | Swift Charts |
| Barcode Scanning | AVFoundation |
| Local Storage / Offline | Core Data |
| Networking | URLSession / Alamofire |
| Push Notifications | APNs (Apple Push Notification service) |
| Auth | Sign in with Apple SDK, Google Sign-In SDK |

### Main Backend (API Server)
| Layer | Technology |
|-------|------------|
| Runtime | Node.js |
| Framework | Express.js or Fastify |
| Database | PostgreSQL |
| ORM | Prisma or Knex.js |
| Authentication | JWT + OAuth2 (Apple, Google) |
| Push Notifications | APNs (node-apn or firebase-admin) |
| Food Data Sources | USDA FoodData Central API, Open Food Facts API |

### AI Microservice
| Layer | Technology |
|-------|------------|
| Language | Python |
| Framework | FastAPI |
| LLM Integration | Anthropic Claude API / OpenAI API |
| Data Processing | Pandas / NumPy (for trend analysis) |
| Communication | REST API (called by Node.js backend) |

### Infrastructure
| Layer | Technology |
|-------|------------|
| Hosting | AWS / GCP / Railway |
| Database Hosting | Managed PostgreSQL (AWS RDS / Supabase / Neon) |
| File Storage | AWS S3 (for community food images, if added later) |
| CI/CD | GitHub Actions |
| Monitoring | Sentry (error tracking), basic analytics |

---

## 7. Implementation Plan

### Phase 1: Foundation (Weeks 1-3)
- [ ] Set up PostgreSQL database schema (users, profiles, targets, foods, meal_logs)
- [ ] Build Node.js API server with project structure, error handling, middleware
- [ ] Implement Auth Service (email/password registration, login, JWT tokens)
- [ ] Integrate Apple Sign-In and Google Sign-In (OAuth2 token verification)
- [ ] Set up iOS project (SwiftUI, navigation structure, networking layer)
- [ ] Build Sign Up / Login screens (email + social login)

### Phase 2: Onboarding & Core Data (Weeks 4-5)
- [ ] Build onboarding flow UI (goal selection, body stats input, dietary preferences)
- [ ] Implement Mifflin-St Jeor calculation logic on backend
- [ ] Build User Service and User Targets API endpoints
- [ ] Connect onboarding screens to backend APIs
- [ ] Seed food database with USDA FoodData Central data
- [ ] Integrate Open Food Facts API for barcode lookups

### Phase 3: Food Logging (Weeks 6-8)
- [ ] Build Food Service (unified search across USDA + Open Food Facts + community)
- [ ] Implement barcode scanner using AVFoundation
- [ ] Build food search UI with serving size picker (presets + gram entry)
- [ ] Build Meal Log Service (CRUD for meal entries per slot)
- [ ] Build Dashboard view (calorie ring, macro progress bars, meal slot sections)
- [ ] Implement Recents tracking in food search
- [ ] Build Favorites system (star foods, create custom meals)

### Phase 4: Community Database (Weeks 9-10)
- [ ] Build Community Food Service (user submissions with "Unverified" tagging)
- [ ] Build food correction submission flow
- [ ] Implement threshold-based auto-correction engine
- [ ] Build UI for submitting new foods and reporting incorrect info

### Phase 5: Macro Coach AI (Weeks 11-13)
- [ ] Set up Python FastAPI microservice
- [ ] Build Rule Engine for free tier (template-based daily summaries)
- [ ] Build Trend Analyzer (weekly pattern detection)
- [ ] Integrate LLM API for Pro tier coaching
- [ ] Build Prompt Manager with user context injection
- [ ] Implement smart trigger logic (detect last meal + inactivity period)
- [ ] Set up APNs push notification delivery
- [ ] Build Macro Coach debrief screen on iOS

### Phase 6: History, Charts & Offline (Weeks 14-15)
- [ ] Build History view (daily log browser, weekly/monthly summaries)
- [ ] Build trend charts using Swift Charts
- [ ] Implement Core Data local cache for offline meal logging
- [ ] Build background sync engine with conflict resolution

### Phase 7: Monetization & Polish (Weeks 16-17)
- [ ] Implement Pro subscription (StoreKit 2)
- [ ] Build Subscription Service with App Store receipt validation
- [ ] Gate Pro features (LLM coaching, trends, export, meal suggestions, ad-free)
- [ ] Integrate ad framework for free tier
- [ ] Build Settings screen (profile editing, goal adjustment, subscription management)

### Phase 8: Testing & Launch (Weeks 18-20)
- [ ] End-to-end testing across all user flows
- [ ] Performance optimization (food search speed, dashboard load time)
- [ ] Beta testing via TestFlight
- [ ] App Store listing (screenshots, description, metadata)
- [ ] Launch monitoring setup (Sentry, analytics)
- [ ] App Store submission

---

## Success Metrics

### User Acquisition
- Target downloads in first 3 months post-launch
- App Store conversion rate (page views → installs)
- Sign-up completion rate (install → account created)

### Engagement
- Daily Active Users (DAU) / Monthly Active Users (MAU)
- % of users logging meals at least 3x per week
- Average meals logged per active user per day
- Macro Coach open rate (notification tap-through)

### Revenue
- Free → Pro conversion rate
- Monthly vs annual subscription split
- Subscriber retention (monthly churn rate)
- Average Revenue Per User (ARPU)

---

*Document Version: 1.0*
*Last Updated: March 10, 2026*
