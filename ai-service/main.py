from fastapi import FastAPI
from routes import router

app = FastAPI(title="NutriTrack AI Service", version="1.0.0")

app.include_router(router)


@app.get("/health")
async def health():
    return {"status": "ok"}
