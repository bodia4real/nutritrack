from fastapi import APIRouter

from models import CoachRequest, CoachResponse
from services.rule_engine import generate_free_debrief
from services.llm_coach import generate_pro_debrief
from services.trend_analyzer import analyze_trends

router = APIRouter()


@router.post("/api/coach/debrief")
async def coach_debrief(request: CoachRequest) -> CoachResponse:
    if request.tier == "pro":
        content = await generate_pro_debrief(request)

        if request.weekly_history:
            trend_insight = analyze_trends(request.weekly_history, request.targets)
            if trend_insight:
                content += f"\n\nWeekly Trends: {trend_insight}"
    else:
        content = generate_free_debrief(request)

    return CoachResponse(content=content, tier=request.tier)
