from models import CoachRequest


def generate_free_debrief(request: CoachRequest) -> str:
    totals = request.daily_totals
    targets = request.targets

    cal_pct = (totals.calories / targets.daily_calories * 100) if targets.daily_calories else 0
    pro_pct = (totals.protein_g / targets.protein_g * 100) if targets.protein_g else 0
    carb_pct = (totals.carbs_g / targets.carbs_g * 100) if targets.carbs_g else 0
    fat_pct = (totals.fat_g / targets.fat_g * 100) if targets.fat_g else 0

    if cal_pct <= 90:
        cal_msg = f"You ate {int(totals.calories)} of your {targets.daily_calories} calorie goal — you were a bit under today."
    elif cal_pct <= 110:
        cal_msg = f"You ate {int(totals.calories)} of your {targets.daily_calories} calorie goal — great job staying on track!"
    else:
        cal_msg = f"You ate {int(totals.calories)} of your {targets.daily_calories} calorie goal — a bit over today."

    lines = [cal_msg, ""]

    lines.append(f"Protein: {int(totals.protein_g)}g of {targets.protein_g}g ({int(pro_pct)}%)")
    lines.append(f"Carbs: {int(totals.carbs_g)}g of {targets.carbs_g}g ({int(carb_pct)}%)")
    lines.append(f"Fat: {int(totals.fat_g)}g of {targets.fat_g}g ({int(fat_pct)}%)")
    lines.append("")

    gaps = {
        "protein": targets.protein_g - totals.protein_g,
        "carbs": targets.carbs_g - totals.carbs_g,
        "fat": targets.fat_g - totals.fat_g,
    }

    biggest_gap_name = max(gaps, key=lambda k: abs(gaps[k]))
    gap_value = gaps[biggest_gap_name]

    if gap_value > 0:
        tips = {
            "protein": "Try adding a high-protein snack like Greek yogurt or a protein shake tomorrow.",
            "carbs": "Consider adding whole grains or fruit to fill your carb target tomorrow.",
            "fat": "A handful of nuts or some avocado could help you hit your fat goal.",
        }
        lines.append(f"You were short on {biggest_gap_name} today. {tips[biggest_gap_name]}")
    elif gap_value < 0:
        lines.append(
            f"You went over on {biggest_gap_name} today — try being mindful of portion sizes for {biggest_gap_name}-heavy foods."
        )
    else:
        lines.append("You nailed your macros today — keep it up!")

    return "\n".join(lines)
