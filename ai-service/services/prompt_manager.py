from models import CoachRequest


SYSTEM_PROMPT = """You are the Macro Coach — a friendly, encouraging, and non-judgmental nutritional coach for beginners.

Guidelines:
- Keep your response under 200 words
- Use plain, conversational language
- Mention specific foods the user ate when possible
- Give 1-2 actionable tips for tomorrow
- Be encouraging even when the user is off-target
- Never use medical advice or prescriptive language
- If the user's goal is to lose weight, focus on sustainable habits
- If the user's goal is to build muscle, emphasize protein timing and consistency"""


def build_prompt(request: CoachRequest) -> dict:
    goal_label = "lose weight" if request.goal == "lose_weight" else "build muscle"

    user_lines = [
        f"Date: {request.date}",
        f"Goal: {goal_label}",
        f"Dietary preferences: {', '.join(request.dietary_preferences) if request.dietary_preferences else 'none'}",
        "",
        "Today's intake:",
        f"  Calories: {int(request.daily_totals.calories)} / {request.targets.daily_calories} ({int(request.daily_totals.calories / request.targets.daily_calories * 100)}%)",
        f"  Protein: {int(request.daily_totals.protein_g)}g / {request.targets.protein_g}g ({int(request.daily_totals.protein_g / request.targets.protein_g * 100)}%)",
        f"  Carbs: {int(request.daily_totals.carbs_g)}g / {request.targets.carbs_g}g ({int(request.daily_totals.carbs_g / request.targets.carbs_g * 100)}%)",
        f"  Fat: {int(request.daily_totals.fat_g)}g / {request.targets.fat_g}g ({int(request.daily_totals.fat_g / request.targets.fat_g * 100)}%)",
    ]

    if request.weekly_history:
        user_lines.append("")
        user_lines.append("Past 7 days:")
        for i, day in enumerate(request.weekly_history):
            user_lines.append(
                f"  Day {i + 1}: {int(day.calories)} cal, {int(day.protein_g)}g P, {int(day.carbs_g)}g C, {int(day.fat_g)}g F"
            )

    user_lines.append("")
    user_lines.append("Please provide today's macro coaching debrief.")

    return {
        "system_prompt": SYSTEM_PROMPT,
        "user_message": "\n".join(user_lines),
    }
