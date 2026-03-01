import os

from models import CoachRequest
from services.prompt_manager import build_prompt


async def generate_pro_debrief(request: CoachRequest) -> str:
    prompt = build_prompt(request)

    api_key = os.environ.get("ANTHROPIC_API_KEY")
    if not api_key:
        return _fallback_debrief(request)

    try:
        import anthropic

        client = anthropic.Anthropic(api_key=api_key)
        message = client.messages.create(
            model="claude-sonnet-4-20250514",
            max_tokens=500,
            system=prompt["system_prompt"],
            messages=[{"role": "user", "content": prompt["user_message"]}],
            temperature=0.7,
        )
        return message.content[0].text
    except Exception:
        return _fallback_debrief(request)


def _fallback_debrief(request: CoachRequest) -> str:
    """Fallback when LLM API is unavailable."""
    from services.rule_engine import generate_free_debrief

    return generate_free_debrief(request) + "\n\n(AI coaching temporarily unavailable — showing standard debrief.)"
