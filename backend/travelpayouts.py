"""Aviasales Data API adapter. Prices are observations, never live inventory."""
from datetime import datetime, timedelta, timezone
from urllib.parse import parse_qsl, urlencode, urlsplit, urlunsplit


async def fetch(client, token, origin, dest, day, back, market, currency):
    if not token:
        raise RuntimeError("Travelpayouts API token is not configured")
    params = {"origin": origin, "destination": dest, "departure_at": day,
              "one_way": "false" if back else "true", "currency": currency,
              "market": market, "limit": 30, "sorting": "price"}
    if back:
        params["return_at"] = back
    response = await client.get(
        "https://api.travelpayouts.com/aviasales/v3/prices_for_dates",
        params=params, headers={"X-Access-Token": token})
    response.raise_for_status()
    data = response.json()
    if not data.get("success") or not isinstance(data.get("data"), list):
        raise RuntimeError("Travelpayouts returned an invalid response")
    return data["data"]


def affiliate_link(path, marker):
    # The Data API supplies a relative Aviasales search link.
    if not isinstance(path, str) or not path.startswith("/search/"):
        return None
    parts = urlsplit("https://www.aviasales.com" + path)
    query = [(k, v) for k, v in parse_qsl(parts.query) if k != "marker"]
    if marker:
        query.append(("marker", marker))
    return urlunsplit((parts.scheme, parts.netloc, parts.path, urlencode(query), parts.fragment))


def normalize(rows, origin, dest, day, back, marker, currency, airport_zone, weather, weather_stale, weather_at):
    flights = []
    for row in rows:
        # City-level matches can include other airports. Keep only the requested route.
        if row.get("origin_airport") != origin or row.get("destination_airport") != dest:
            continue
        dep = row.get("departure_at")
        if not dep:
            continue
        try:
            departure = datetime.fromisoformat(dep.replace("Z", "+00:00"))
            if departure.tzinfo is None:
                departure = departure.replace(tzinfo=airport_zone(origin))
            departure = departure.astimezone(airport_zone(origin))
            if departure.date().isoformat() != day:
                continue
            if back and not str(row.get("return_at", "")).startswith(back):
                continue
            minutes = row.get("duration_to") or (row.get("duration") if not back else None)
            minutes = int(minutes) if minutes else None
            if minutes is not None and minutes <= 0:
                minutes = None
            arrival = ((departure.astimezone(timezone.utc) + timedelta(minutes=minutes))
                       .astimezone(airport_zone(dest))) if minutes else None
            carrier = str(row.get("airline") or "")
            number = str(row.get("flight_number") or "")
            flights.append({
                "airline": carrier or "Airline unavailable", "carrier": carrier,
                "flightNumber": carrier + number if number else "",
                "departure": departure.isoformat(), "arrival": arrival.isoformat() if arrival else None,
                "arrivalEstimated": arrival is not None, "arrivalAirport": dest,
                "duration": f"PT{minutes}M" if minutes else "",
                "stops": row.get("transfers"), "price": row["price"],
                "currency": str(row.get("currency") or currency).upper(),
                "weather": weather_at(weather, weather_stale, arrival) if arrival else None,
                "bookingUrl": affiliate_link(row.get("link"), marker),
                "bookingProvider": "Aviasales", "cachedFare": True,
            })
        except (ValueError, TypeError, KeyError, OverflowError):
            continue
    return flights
