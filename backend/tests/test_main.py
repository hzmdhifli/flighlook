import asyncio
import sys
import unittest
from datetime import datetime, timedelta, timezone
from pathlib import Path
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import main


class FlightTests(unittest.TestCase):
    def test_airport_search(self):
        self.assertEqual(main.search_airports("JFK")[0]["code"], "JFK")

    def test_demo_search(self):
        day = (datetime.now(timezone.utc) + timedelta(days=2)).date().isoformat()
        with patch.object(main, "demo", True):
            result = asyncio.run(main.flights("JFK", "LHR", day))
        self.assertTrue(result["demo"])
        self.assertEqual(len(result["flights"]), 3)
        self.assertIsNotNone(result["flights"][0]["weather"])

    def test_forecast_outside_window(self):
        now = datetime.now(timezone.utc)
        data = {"items": [{"dt": int(now.timestamp()), "main": {"temp": 12},
                           "weather": [{"main": "Clouds"}]}], "updatedAt": now.isoformat()}
        self.assertIsNone(main.weather_at(data, False, now + timedelta(days=10)))

    def test_booking_requires_trip_host(self):
        with patch.object(main, "affiliate", "https://example.org/{origin}"):
            self.assertIsNone(main.booking_url("JFK", "LHR", "2027-01-01", None, "BA", "123"))
