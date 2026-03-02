from models import DailyTotals, Targets
from services.trend_analyzer import analyze_trends


def _targets():
    return Targets(daily_calories=2000, protein_g=120, carbs_g=250, fat_g=67)


def _day(cal=2000, pro=120, carb=250, fat=67):
    return DailyTotals(calories=cal, protein_g=pro, carbs_g=carb, fat_g=fat)


def test_consistent_week():
    history = [_day() for _ in range(7)]
    result = analyze_trends(history, _targets())
    assert "consistent" in result.lower()


def test_low_protein_detected():
    history = [_day(pro=80) for _ in range(7)]
    result = analyze_trends(history, _targets())
    assert "protein" in result.lower()


def test_weekend_overeating():
    history = [_day(cal=1800) for _ in range(5)] + [_day(cal=2800) for _ in range(2)]
    result = analyze_trends(history, _targets())
    assert "weekend" in result.lower()


def test_too_few_days():
    history = [_day(), _day()]
    result = analyze_trends(history, _targets())
    assert result == ""
