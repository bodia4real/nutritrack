from pydantic import BaseModel


class DailyTotals(BaseModel):
    calories: float
    protein_g: float
    carbs_g: float
    fat_g: float


class Targets(BaseModel):
    daily_calories: int
    protein_g: int
    carbs_g: int
    fat_g: int


class CoachRequest(BaseModel):
    user_id: str
    date: str
    daily_totals: DailyTotals
    targets: Targets
    dietary_preferences: list[str] = []
    goal: str  # "lose_weight" or "build_muscle"
    tier: str  # "free" or "pro"
    weekly_history: list[DailyTotals] | None = None


class CoachResponse(BaseModel):
    content: str
    tier: str
