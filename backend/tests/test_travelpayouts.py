import sys
import unittest
from datetime import datetime, timezone
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import main
import travelpayouts


class TravelpayoutsTests(unittest.TestCase):
    def test_normalize_cached_offer(self):
        rows = [{"origin_airport": "JFK", "destination_airport": "LHR",
                 "departure_at": "2027-01-10T18:00:00-05:00",
                 "duration_to": 420, "transfers": 0, "price": 500,
                 "airline": "BA", "flight_number": 178,
                 "link": "/search/JFK1001LHR1?t=example"}]
        result = travelpayouts.normalize(rows, "JFK", "LHR", "2027-01-10", None,
            "12345", "usd", main.zone, None, False, main.weather_at)
        self.assertEqual(len(result), 1)
        self.assertEqual(result[0]["arrival"], "2027-01-11T06:00:00+00:00")
        self.assertTrue(result[0]["arrivalEstimated"])
        self.assertIn("marker=12345", result[0]["bookingUrl"])
        self.assertTrue(result[0]["cachedFare"])

    def test_unknown_duration_does_not_invent_arrival(self):
        rows = [{"origin_airport": "JFK", "destination_airport": "LHR",
                 "departure_at": "2027-01-10T18:00:00-05:00", "price": 500}]
        result = travelpayouts.normalize(rows, "JFK", "LHR", "2027-01-10", None,
            "", "usd", main.zone, None, False, main.weather_at)
        self.assertIsNone(result[0]["arrival"])
        self.assertIsNone(result[0]["weather"])

    def test_external_link_rejected(self):
        self.assertIsNone(travelpayouts.affiliate_link("//evil.example/search", "123"))
        self.assertIsNone(travelpayouts.affiliate_link("https://evil.example", "123"))
