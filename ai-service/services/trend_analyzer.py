from models import DailyTotals, Targets


def analyze_trends(weekly_history: list[DailyTotals], targets: Targets) -> str:
    if len(weekly_history) < 3:
        return ""

    insights = []

    avg_protein_pct = sum(d.protein_g / targets.protein_g for d in weekly_history) / len(weekly_history)
    avg_carbs_pct = sum(d.carbs_g / targets.carbs_g for d in weekly_history) / len(weekly_history)
    avg_fat_pct = sum(d.fat_g / targets.fat_g for d in weekly_history) / len(weekly_history)

    if avg_protein_pct < 0.8:
        insights.append("You've been consistently under on protein this week.")
    elif avg_protein_pct > 1.15:
        insights.append("You've been consistently over on protein this week.")

    if avg_carbs_pct < 0.8:
        insights.append("Your carb intake has been below target most days.")
    elif avg_carbs_pct > 1.15:
        insights.append("Your carb intake has been above target most days.")

    if avg_fat_pct > 1.15:
        insights.append("Your fat intake has been trending above target.")

    if len(weekly_history) >= 5:
        weekday_cals = [d.calories for d in weekly_history[:5]]
        weekend_cals = [d.calories for d in weekly_history[5:]]

        if weekend_cals:
            weekday_avg = sum(weekday_cals) / len(weekday_cals)
            weekend_avg = sum(weekend_cals) / len(weekend_cals)

            if weekend_avg > weekday_avg * 1.2:
                insights.append("You tend to eat more on weekends compared to weekdays.")
            elif weekend_avg < weekday_avg * 0.8:
                insights.append("You tend to eat less on weekends — make sure you're fueling enough.")

    if len(weekly_history) >= 4:
        first_half = sum(d.calories for d in weekly_history[: len(weekly_history) // 2]) / (len(weekly_history) // 2)
        second_half = sum(d.calories for d in weekly_history[len(weekly_history) // 2 :]) / (
            len(weekly_history) - len(weekly_history) // 2
        )

        if second_half < first_half * 0.9:
            insights.append("Your calorie intake has been declining over the past week.")
        elif second_half > first_half * 1.1:
            insights.append("Your calorie intake has been increasing over the past week.")

    if not insights:
        return "Your intake has been fairly consistent this week — nice stability!"

    return " ".join(insights[:2])
