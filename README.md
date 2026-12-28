# Flight Look

Flutter flight discovery app with a FastAPI backend, Aviasales cached fare data and arrival weather.

## Public landing page

The static website is in `landing/`. It includes a responsive project overview, feature preview, route-search link and privacy page. No build step is needed.

The mobile-app banner includes Google Play and App Store buttons. Set `googlePlayUrl` and `appleStoreUrl` in `landing/app.js` to your published HTTPS listing URLs. Until configured, the buttons are disabled and the banner says listings are coming soon.

Preview locally from the project root

```powershell
python -m http.server 8080 --directory landing
```

Open http://localhost:8080.

### Publish for Travelpayouts

1. Create a GitHub repository and upload the project, excluding `.env`, virtual environments and build output.
2. In Cloudflare Pages or Netlify, connect the repository. Set the build output or publish directory to `landing` and leave the build command empty.
3. Deploy and copy the public HTTPS URL, such as `https://your-project.pages.dev`.
4. In Travelpayouts, create a project and use that URL as its traffic source. Describe the site accurately as a flight discovery project in development.
5. After joining Aviasales, use Travelpayouts' link creation tool for affiliate links. If your generated `tp.media` link supports a dynamic destination, set `affiliateTemplate` in `landing/app.js` with its encoded destination replaced by `{destination}`. Otherwise use a fixed generated link for your promotional links. Verify attribution before relying on commissions. The default route search opens Aviasales without affiliate tracking.

The page preview uses illustrative flight data. The Aviasales route URL encodes day and month only, so confirm the year on Aviasales. Review the privacy page for your hosting setup before publishing. The site has not been deployed automatically.

[Travelpayouts affiliate link instructions](https://support.travelpayouts.com/hc/en-us/articles/5711895629714-Aviasales-affiliate-links)

## Set up Travelpayouts

1. Register at [Travelpayouts](https://www.travelpayouts.com/) and join the Aviasales affiliate program.
2. Copy your API token from Profile → API token. Find your affiliate marker (partner ID) in your account.
3. Copy `backend/.env.example` to `backend/.env` and edit these values locally.

```dotenv
FLIGHT_PROVIDER=travelpayouts
TRAVELPAYOUTS_TOKEN=your_api_token
TRAVELPAYOUTS_MARKER=your_partner_id
TRAVELPAYOUTS_MARKET=us
TRAVELPAYOUTS_CURRENCY=usd
OPENWEATHER_API_KEY=your_openweather_key
DEMO_MODE=false
```

Keep the token and weather key on the server. Never commit `.env` or include keys in Flutter. Choose a market and currency appropriate to your audience. Verify affiliate attribution with your account's link tools.

The [Aviasales Data API](https://support.travelpayouts.com/hc/en-us/articles/203956163-Aviasales-Data-API) returns cached observations of previous searches, generally from the last 48 hours for the date endpoint. It does not confirm live inventory. Empty results mean no matching cached observations. The app opens the Aviasales search link supplied by the API, with the configured marker. It does not book through Trip.com. A separate live Flights Search API requires approval and currently lists a verified 50,000 monthly active user requirement. [Access requirements](https://support.travelpayouts.com/hc/en-us/articles/41495290650386-How-to-get-access-to-an-API-token-approval-and-traffic-requirements)

Departure time and duration are shown when supplied. Arrival time is estimated from departure plus outbound duration, and weather uses that estimate. Forecasts outside the next five days are unavailable. Price and availability must be checked on the booking site.

## Run locally

Install Flutter and Python 3.11+. iOS builds require macOS and Xcode.

From the project root in PowerShell

```powershell
python -m venv backend/.venv
backend/.venv/Scripts/python.exe -m pip install -r backend/requirements.txt
Copy-Item backend/.env.example backend/.env
```

Edit `backend/.env` as described above. The example defaults to `DEMO_MODE=true` for synthetic UI previews without keys. Start the server

```powershell
Set-Location backend
./.venv/Scripts/python.exe -m uvicorn main:app --host 0.0.0.0 --port 8000
```

In another terminal from the project root

```powershell
flutter pub get
flutter run
```

Android emulator uses `http://10.0.2.2:8000`; iOS simulator uses `http://127.0.0.1:8000`. For a physical device, set your computer's reachable LAN address with `flutter run --dart-define=API_BASE_URL=http://192.168.1.10:8000`. Use HTTPS for deployment. Android permits cleartext in debug builds only. On macOS/Linux use `backend/.venv/bin/python` for Python commands.

## Caching and checks

The backend caches provider responses for five minutes and weather for thirty minutes. It can return previously cached data after provider failure with a stale indicator. Caches are in memory and reset on restart. Public deployments need shared rate limiting and caching across replicas.

```powershell
flutter analyze
flutter test
backend/.venv/Scripts/python.exe -m unittest discover -s backend/tests
```
