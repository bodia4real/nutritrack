import pytest
from httpx import AsyncClient, ASGITransport
from main import app


@pytest.mark.asyncio
async def test_free_debrief():
    transport = ASGITransport(app=app)
    async with AsyncClient(transport=transport, base_url="http://test") as client:
        resp = await client.post(
            "/api/coach/debrief",
            json={
                "user_id": "test-user",
                "date": "2026-03-10",
                "daily_totals": {"calories": 1800, "protein_g": 90, "carbs_g": 220, "fat_g": 55},
                "targets": {"daily_calories": 2000, "protein_g": 120, "carbs_g": 250, "fat_g": 67},
                "goal": "lose_weight",
                "tier": "free",
            },
        )
    assert resp.status_code == 200
    data = resp.json()
    assert data["tier"] == "free"
    assert len(data["content"]) > 0
