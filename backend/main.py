import asyncio
import os
import time
from collections import OrderedDict, defaultdict, deque
from datetime import date, datetime, timedelta, timezone
from urllib.parse import quote, urlparse
from zoneinfo import ZoneInfo, ZoneInfoNotFoundError

import airportsdata
import httpx
import travelpayouts
from dotenv import load_dotenv
from fastapi import FastAPI, HTTPException, Request
from fastapi.responses import JSONResponse

load_dotenv()
app = FastAPI(title="Flight Look")
airports = airportsdata.load("IATA")
demo = os.getenv("DEMO_MODE", "false").lower() == "true"
client_id = os.getenv("AMADEUS_CLIENT_ID", "")
secret = os.getenv("AMADEUS_CLIENT_SECRET", "")
weather_key = os.getenv("OPENWEATHER_API_KEY", "")
affiliate = os.getenv("TRIP_AFFILIATE_TEMPLATE", "")
provider = os.getenv("FLIGHT_PROVIDER", "travelpayouts").lower()
tp_token = os.getenv("TRAVELPAYOUTS_TOKEN", "")
tp_marker = os.getenv("TRAVELPAYOUTS_MARKER", "")
tp_market = os.getenv("TRAVELPAYOUTS_MARKET", "us")
tp_currency = os.getenv("TRAVELPAYOUTS_CURRENCY", "usd")
cache = OrderedDict()
requests = defaultdict(deque)
token = ""
token_until = 0
token_lock = asyncio.Lock()
weather_lock = asyncio.Lock()


def cached(key, ttl):
    entry = cache.get(key)
    if entry:
        cache.move_to_end(key)
        return entry[0], time.time() - entry[1] > ttl
    return None, True


def save(key, value):
    cache[key] = (value, time.time())
    cache.move_to_end(key)
    while len(cache) > 512:
        cache.popitem(last=False)


@app.middleware("http")
async def limit(request: Request, call_next):
    now = time.monotonic()
    key = request.client.host if request.client else "unknown"
    q = requests[key]
    while q and now - q[0] > 60:
        q.popleft()
    if len(q) >= 90:
        return JSONResponse({"detail": "Too many requests"}, status_code=429)
    q.append(now)
    if len(requests) > 4096:
        for k in list(requests):
            if not requests[k] or now - requests[k][-1] > 60:
                del requests[k]
    return await call_next(request)


@app.get("/api/airports")
def search_airports(q: str = ""):
    q = q.strip().lower()[:80]
    if len(q) < 2:
        return []
    matches = []
    for code, a in airports.items():
        if q in f"{code} {a['name']} {a['city']} {a['country']}".lower():
            matches.append({"code": code, "name": a["name"], "city": a["city"]})
    matches.sort(key=lambda a: (a["code"].lower() != q, not a["code"].lower().startswith(q), a["city"]))
    return matches[:12]


def zone(code):
    try:
        return ZoneInfo(airports[code]["tz"])
    except (KeyError, ZoneInfoNotFoundError):
        return timezone.utc


def instant(value, code):
    dt = datetime.fromisoformat(value.replace("Z", "+00:00"))
    return dt if dt.tzinfo else dt.replace(tzinfo=zone(code))


async def amadeus(client, origin, dest, day, back):
    global token, token_until
    if not client_id or not secret:
        raise RuntimeError("Amadeus credentials are not configured")
    base = "https://test.api.amadeus.com"
    async with token_lock:
        if time.time() >= token_until:
            r = await client.post(base + "/v1/security/oauth2/token", data={
                "grant_type": "client_credentials", "client_id": client_id,
                "client_secret": secret})
            r.raise_for_status()
            data = r.json()
            token = data["access_token"]
            token_until = time.time() + max(0, int(data["expires_in"]) - 60)
    params = {"originLocationCode": origin, "destinationLocationCode": dest,
              "departureDate": day, "adults": 1, "max": 30}
    if back:
        params["returnDate"] = back
    r = await client.get(base + "/v2/shopping/flight-offers",
                         params=params, headers={"Authorization": "Bearer " + token})
    r.raise_for_status()
    return r.json()


async def forecast(client, code):
    key = ("weather", code)
    async with weather_lock:
        value, stale = cached(key, 1800)
        if not stale:
            return value, False
        a = airports[code]
        if weather_key:
            try:
                r = await client.get("https://api.openweathermap.org/data/2.5/forecast",
                    params={"lat": a["lat"], "lon": a["lon"], "appid": weather_key, "units": "metric"})
                r.raise_for_status()
                value = {"items": r.json()["list"], "updatedAt": datetime.now(timezone.utc).isoformat()}
                save(key, value)
                return value, False
            except (httpx.HTTPError, KeyError, ValueError):
                pass
        return value, bool(value)


def weather_at(data, stale, arrival):
    if not data:
        return None
    stamp = arrival.timestamp()
    items = data["items"]
    if not items or stamp < items[0]["dt"] - 5400 or stamp > items[-1]["dt"] + 5400:
        return None
    item = min(items, key=lambda x: abs(x["dt"] - stamp))
    return {"temperature": round(item["main"]["temp"]),
            "condition": item["weather"][0]["main"], "forecastAt": item["dt"],
            "updatedAt": data["updatedAt"], "stale": stale}


def booking_url(origin, dest, day, back, carrier, number):
    if not affiliate:
        return None
    try:
        url = affiliate.format(origin=quote(origin), dest=quote(dest), date=quote(day),
                               return_date=quote(back or ""), carrier=quote(carrier), number=quote(number))
        parsed = urlparse(url)
        host = parsed.hostname or ""
        if parsed.scheme == "https" and (host == "trip.com" or host.endswith(".trip.com")):
            return url
    except (KeyError, ValueError):
        pass
    return None


def normalize(raw, origin, dest, day, back, weather, stale):
    names = raw.get("dictionaries", {}).get("carriers", {})
    result = []
    for offer in raw.get("data", []):
        its = offer.get("itineraries", [])
        if not its or not its[0].get("segments"):
            continue
        segs = its[0]["segments"]
        first, last = segs[0], segs[-1]
        dep, arr = first["departure"], last["arrival"]
        code = arr["iataCode"]
        arrival = instant(arr["at"], code)
        carrier, number = first["carrierCode"], first["number"]
        result.append({"airline": names.get(carrier, carrier), "carrier": carrier,
            "flightNumber": carrier + number, "departure": dep["at"], "arrival": arr["at"],
            "arrivalAirport": code, "duration": its[0]["duration"], "stops": len(segs)-1,
            "price": offer["price"]["total"], "currency": offer["price"]["currency"],
            "weather": weather_at(weather, stale, arrival),
            "bookingUrl": booking_url(origin, dest, day, back, carrier, number),
            "segments": [{"from": s["departure"]["iataCode"], "to": s["arrival"]["iataCode"],
                          "aircraft": s.get("aircraft", {}).get("code", "")} for s in segs]})
    return result


def demo_offers(origin, dest, day, back):
    data = []
    for i, hour in enumerate([9, 13, 18]):
        dep = datetime.combine(date.fromisoformat(day), datetime.min.time()).replace(hour=hour, tzinfo=zone(origin))
        arr = (dep.astimezone(timezone.utc) + timedelta(hours=7, minutes=15+i*20)).astimezone(zone(dest))
        carrier = ["BA", "VS", "AA"][i]
        data.append({"price": {"total": str(420+i*85), "currency": "USD"},
            "itineraries": [{"duration": f"PT7H{15+i*20}M", "segments": [{
                "carrierCode": carrier, "number": str(100+i),
                "departure": {"iataCode": origin, "at": dep.isoformat()},
                "arrival": {"iataCode": dest, "at": arr.isoformat()}}]}]})
    return {"data": data, "dictionaries": {"carriers": {"BA": "British Airways", "VS": "Virgin Atlantic", "AA": "American Airlines"}}}


@app.get("/api/flights")
async def flights(origin: str, dest: str, date: str, return_date: str | None = None):
    origin, dest = origin.upper(), dest.upper()
    try:
        day = __import__("datetime").date.fromisoformat(date)
        back = __import__("datetime").date.fromisoformat(return_date) if return_date else None
        if day < datetime.now(zone(origin)).date() or (back and back < day):
            raise ValueError()
    except ValueError:
        raise HTTPException(422, "Invalid travel dates")
    if origin not in airports or dest not in airports or origin == dest:
        raise HTTPException(422, "Choose two different valid airports")
    key = ("flights", provider, origin, dest, date, return_date)
    raw, stale = cached(key, 300)
    updated = None
    async with httpx.AsyncClient(timeout=15) as client:
        if stale:
            try:
                if demo:
                    raw = demo_offers(origin, dest, date, return_date)
                elif provider == "travelpayouts":
                    raw = await travelpayouts.fetch(client, tp_token, origin, dest, date, return_date, tp_market, tp_currency)
                elif provider == "amadeus":
                    raw = await amadeus(client, origin, dest, date, return_date)
                else:
                    raise RuntimeError("Unknown flight provider")
                save(key, raw)
                stale = False
            except (httpx.HTTPError, RuntimeError, KeyError, ValueError):
                if raw is None:
                    raise HTTPException(503, "Flight provider unavailable or not configured")
        updated = datetime.fromtimestamp(cache[key][1], timezone.utc).isoformat()
        if demo:
            now = datetime.now(timezone.utc)
            weather = {"updatedAt": now.isoformat(), "items": [
                {"dt": int((now + timedelta(hours=h)).timestamp()),
                 "main": {"temp": 16}, "weather": [{"main": "Clouds"}]}
                for h in range(0, 121, 3)]}
            weather_stale = False
        else:
            weather, weather_stale = await forecast(client, dest)
    if not demo and provider == "travelpayouts":
        results = travelpayouts.normalize(raw, origin, dest, date, return_date, tp_marker,
            tp_currency, zone, weather, weather_stale, weather_at)
    else:
        results = normalize(raw, origin, dest, date, return_date, weather, weather_stale)
    return {"flights": results, "provider": "demo" if demo else provider,
            "updatedAt": updated, "stale": stale, "demo": demo}
