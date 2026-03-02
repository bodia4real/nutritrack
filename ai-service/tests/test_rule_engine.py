from models import CoachRequest, DailyTotals, Targets
from services.rule_engine import generate_free_debrief


def _make_request(
    calories=1800,
    protein=100,
    carbs=200,
    fat=60,
    target_cal=2000,
    target_pro=120,
    target_carb=250,
    target_fat=67,
    goal="lose_weight",
):
    return CoachRequest(
        user_id="test",
        date="2026-03-10",
        daily_totals=DailyTotals(calories=calories, protein_g=protein, carbs_g=carbs, fat_g=fat),
        targets=Targets(daily_calories=target_cal, protein_g=target_pro, carbs_g=target_carb, fat_g=target_fat),
        goal=goal,
        tier="free",
    )


def test_on_track_debrief():
    req = _make_request(calories=2000, protein=120, carbs=250, fat=67)
    result = generate_free_debrief(req)
    assert "great job" in result.lower()
    assert "2000" in result


def test_under_calories():
    req = _make_request(calories=1200)
    result = generate_free_debrief(req)
    assert "under" in result.lower()


def test_over_calories():
    req = _make_request(calories=2500)
    result = generate_free_debrief(req)
    assert "over" in result.lower()


def test_protein_gap_advice():
    req = _make_request(protein=60, carbs=250, fat=67)
    result = generate_free_debrief(req)
    assert "protein" in result.lower()


def test_fat_over_advice():
    req = _make_request(protein=120, carbs=250, fat=100)
    result = generate_free_debrief(req)
    assert "fat" in result.lower()
