# NutriTrack

A smart nutrition tracking app with AI-powered macro coaching. Track meals via search or barcode scan, monitor daily macro targets, and receive personalized coaching debriefs.

## Architecture

```
fitness/
├── ios/            # SwiftUI iOS app (iOS 17+)
├── api/            # Node.js + Express + Prisma REST API
├── ai-service/     # Python FastAPI microservice (Macro Coach AI)
└── docs/           # PRD and implementation plan
```

## Tech Stack

| Layer        | Technology                                   |
|-------------|----------------------------------------------|
| iOS App     | SwiftUI, Core Data, Swift Charts, StoreKit 2 |
| API         | Node.js, Express, TypeScript, Prisma, PostgreSQL |
| AI Service  | Python, FastAPI, Anthropic/OpenAI SDK        |
| Database    | PostgreSQL                                    |
| CI/CD       | GitHub Actions                                |

## Getting Started

### API

```bash
cd api
cp .env.example .env   # configure DATABASE_URL and JWT_SECRET
npm install
npx prisma db push
npm run dev
```

### AI Service

```bash
cd ai-service
python -m venv .venv
source .venv/bin/activate   # or .venv\Scripts\activate on Windows
pip install -r requirements.txt
uvicorn main:app --port 8001 --reload
```

### iOS

Open `ios/NutriTrack.xcodeproj` in Xcode 15+ and run on a simulator or device.

## Documentation

- [Product Requirements Document](./NutriTrack-PRD.md)
- [Implementation Plan](./NutriTrack-Implementation-Plan.md)
