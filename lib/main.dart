import 'dart:async';
import 'dart:convert';
import 'dart:io';

// Keep the standard Flutter Material import for stable SDK compatibility.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

const configuredApi = String.fromEnvironment('API_BASE_URL');
String get api => configuredApi.isNotEmpty
    ? configuredApi
    : Platform.isAndroid
    ? 'http://10.0.2.2:8000'
    : 'http://127.0.0.1:8000';
const ink = Color(0xff0b3d3b);
const deepTeal = Color(0xff115e59);
const teal = Color(0xff14b8a6);
const mint = Color(0xff5eead4);
const ice = Color(0xffcffafe);
const paper = Color(0xfff0fdfa);
String iso(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
String clockText(String s) => s.length >= 16 ? s.substring(11, 16) : s;
String durationText(String s) =>
    s.replaceFirst('PT', '').replaceAll('H', 'h ').replaceAll('M', 'm').trim();

Future<dynamic> getJson(String path, Map<String, String> params) async {
  final r = await http
      .get(Uri.parse('$api$path').replace(queryParameters: params))
      .timeout(const Duration(seconds: 25));
  if (r.statusCode != 200) {
    throw Exception(
      r.statusCode == 503
          ? 'Flight service unavailable. Check backend configuration.'
          : 'Request failed (${r.statusCode}).',
    );
  }
  return jsonDecode(r.body);
}

void main() => runApp(const FlightApp());

class FlightApp extends StatelessWidget {
  const FlightApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Flight Look',
    theme: ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: paper,
      colorScheme: ColorScheme.fromSeed(seedColor: deepTeal).copyWith(
        primary: deepTeal,
        onPrimary: Colors.white,
        primaryContainer: mint,
        onPrimaryContainer: ink,
        secondary: teal,
        onSecondary: ink,
        secondaryContainer: ice,
        onSecondaryContainer: ink,
        surface: paper,
        onSurface: ink,
        outline: deepTeal,
        outlineVariant: ice,
      ),
      textTheme: ThemeData.light().textTheme.apply(
        bodyColor: ink,
        displayColor: ink,
      ),
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(18)),
          borderSide: BorderSide(color: ice),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(18)),
          borderSide: BorderSide(color: ice),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(18)),
          borderSide: BorderSide(color: deepTeal, width: 2),
        ),
        filled: true,
        fillColor: Colors.white,
      ),
    ),
    home: const SearchPage(),
  );
}

enum AccountMode { login, register, reset }

class FlightNav extends StatelessWidget {
  final bool account;
  const FlightNav({super.key, required this.account});

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 10),
      child: Container(
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(40),
        ),
        child: Row(
          children: [
            _item(context, false, Icons.search, 'Search'),
            _item(context, true, Icons.person_outline, 'Account'),
          ],
        ),
      ),
    ),
  );

  Widget _item(BuildContext context, bool target, IconData icon, String label) {
    final selected = account == target;
    return Expanded(
      child: Material(
        color: selected ? ink : Colors.transparent,
        borderRadius: BorderRadius.circular(32),
        child: InkWell(
          borderRadius: BorderRadius.circular(32),
          onTap: () {
            if (selected) return;
            if (target) {
              Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const AccountPage()));
            } else {
              Navigator.of(context).popUntil((route) => route.isFirst);
            }
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 19, color: selected ? mint : deepTeal),
                const SizedBox(width: 7),
                Text(
                  label,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: selected ? Colors.white : deepTeal,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Presentation only. No credentials are sent or stored.
class AccountPage extends StatefulWidget {
  const AccountPage({super.key});
  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  AccountMode mode = AccountMode.login;

  void unavailable() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Account service unavailable'),
        content: const Text(
          'This screen is a preview. Account access is not connected yet.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final title = switch (mode) {
      AccountMode.login => 'Log in',
      AccountMode.register => 'Create account',
      AccountMode.reset => 'Reset password',
    };
    return Scaffold(
      appBar: AppBar(backgroundColor: paper, title: const Text('Account')),
      bottomNavigationBar: const FlightNav(account: true),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: ink,
                borderRadius: BorderRadius.circular(26),
              ),
              child: Row(
                children: [
                  const CircleAvatar(
                    backgroundColor: mint,
                    child: Icon(Icons.person_outline, color: ink),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontSize: 25,
                            fontWeight: FontWeight.w800,
                            color: mint,
                          ),
                        ),
                        Text(
                          mode == AccountMode.reset
                              ? 'Request a password reset.'
                              : 'Your Flight Look account.',
                          style: const TextStyle(color: ice, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            TextField(
              key: ValueKey('email-$mode'),
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email',
                prefixIcon: Icon(Icons.email_outlined),
              ),
            ),
            if (mode != AccountMode.reset) ...[
              const SizedBox(height: 12),
              TextField(
                key: ValueKey('password-$mode'),
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Password',
                  prefixIcon: Icon(Icons.lock_outline),
                ),
              ),
            ],
            if (mode == AccountMode.login)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => setState(() => mode = AccountMode.reset),
                  child: const Text('Forgot password?'),
                ),
              ),
            const SizedBox(height: 16),
            FilledButton(onPressed: unavailable, child: Text(title)),
            if (mode == AccountMode.login) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: unavailable,
                icon: const Icon(Icons.account_circle_outlined),
                label: const Text('Continue with Google'),
              ),
              TextButton(
                onPressed: () => setState(() => mode = AccountMode.register),
                child: const Text('Create an account'),
              ),
            ] else
              TextButton(
                onPressed: () => setState(() => mode = AccountMode.login),
                child: const Text('Back to log in'),
              ),
            const SizedBox(height: 12),
            const Text(
              'Preview only · Account service is not connected.',
              style: TextStyle(color: Colors.black54),
            ),
          ],
        ),
      ),
    );
  }
}

class AirportField extends StatefulWidget {
  final String label;
  final String? initial;
  final ValueChanged<String?> onChanged;
  const AirportField({
    super.key,
    required this.label,
    this.initial,
    required this.onChanged,
  });
  @override
  State<AirportField> createState() => _AirportFieldState();
}

class _AirportFieldState extends State<AirportField> {
  late final TextEditingController controller = TextEditingController(
    text: widget.initial,
  );
  Timer? timer;
  List<dynamic> matches = [];
  int generation = 0;
  void changed(String value) {
    widget.onChanged(null);
    timer?.cancel();
    final n = ++generation;
    setState(() => matches = []);
    if (value.trim().length < 2) return;
    timer = Timer(const Duration(milliseconds: 300), () async {
      try {
        final data = await getJson('/api/airports', {'q': value});
        if (mounted && n == generation) setState(() => matches = data as List);
      } catch (_) {}
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      TextField(
        controller: controller,
        onChanged: changed,
        decoration: InputDecoration(
          labelText: widget.label,
          prefixIcon: const Icon(Icons.local_airport_outlined),
        ),
      ),
      if (matches.isNotEmpty)
        Material(
          color: Colors.white,
          child: Column(
            children: [
              for (final a in matches)
                ListTile(
                  dense: true,
                  title: Text('${a['code']} · ${a['city']}'),
                  subtitle: Text(a['name']),
                  onTap: () {
                    generation++;
                    controller.text = "${a['code']} · ${a['city']}";
                    widget.onChanged(a['code'] as String);
                    setState(() => matches = []);
                    FocusScope.of(context).unfocus();
                  },
                ),
            ],
          ),
        ),
    ],
  );
}

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});
  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  String? origin = 'JFK', dest = 'LHR';
  DateTime departure = DateTime.now().add(const Duration(days: 1));
  DateTime? returnDate;
  int fieldVersion = 0;
  Future<void> pick(bool returning) async {
    final today = DateUtils.dateOnly(DateTime.now());
    final min = returning ? DateUtils.dateOnly(departure) : today;
    final current = returning ? returnDate : departure;
    final chosen = await showDatePicker(
      context: context,
      initialDate: current != null && !current.isBefore(min) ? current : min,
      firstDate: min,
      lastDate: today.add(const Duration(days: 365)),
    );
    if (chosen != null && mounted) {
      setState(() {
        if (returning) {
          returnDate = chosen;
        } else {
          departure = chosen;
          if (returnDate != null && returnDate!.isBefore(chosen)) {
            returnDate = null;
          }
        }
      });
    }
  }

  void search() {
    if (origin == null || dest == null || origin == dest) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Select two different airports from the suggestions.'),
        ),
      );
      return;
    }
    FocusScope.of(context).unfocus();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ResultsPage(
          origin: origin!,
          dest: dest!,
          day: iso(departure),
          back: returnDate == null ? null : iso(returnDate!),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    bottomNavigationBar: const FlightNav(account: false),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  color: ink,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.flight_takeoff, color: mint, size: 21),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Flight Look',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'Travel workspace',
                      style: TextStyle(fontSize: 12, color: deepTeal),
                    ),
                  ],
                ),
              ),
              IconButton.filledTonal(
                tooltip: 'Account',
                icon: const Icon(Icons.person_outline),
                onPressed: () => Navigator.of(
                  context,
                ).push(MaterialPageRoute(builder: (_) => const AccountPage())),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const Text(
            'Find your flight',
            style: TextStyle(
              fontSize: 30,
              height: 1.15,
              fontWeight: FontWeight.w800,
              color: ink,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Search routes and arrival forecasts.',
            style: TextStyle(fontSize: 14, color: deepTeal),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: ink,
              borderRadius: BorderRadius.circular(26),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.route_outlined, color: mint, size: 18),
                    const SizedBox(width: 7),
                    const Text(
                      'Your route',
                      style: TextStyle(color: ice, fontSize: 13),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: deepTeal,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        returnDate == null ? 'One way' : 'Round trip',
                        style: const TextStyle(
                          color: ice,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Text(
                      origin ?? '—',
                      style: const TextStyle(
                        color: mint,
                        fontSize: 34,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const Expanded(
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 12),
                        child: Row(
                          children: [
                            Expanded(child: Divider(color: teal)),
                            Icon(Icons.flight, color: mint, size: 20),
                            Expanded(child: Divider(color: teal)),
                          ],
                        ),
                      ),
                    ),
                    Text(
                      dest ?? '—',
                      style: const TextStyle(
                        color: mint,
                        fontSize: 34,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '${iso(departure)}${returnDate == null ? ' · Departure' : ' → ${iso(returnDate!)}'}',
                  style: const TextStyle(color: ice, fontSize: 13),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Search settings',
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AirportField(
                  key: ValueKey('o$fieldVersion'),
                  label: 'Departure airport',
                  initial: fieldVersion == 0 ? 'JFK · New York' : origin,
                  onChanged: (v) => setState(() => origin = v),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: IconButton.filledTonal(
                    tooltip: 'Swap airports',
                    icon: const Icon(Icons.swap_vert),
                    onPressed: () {
                      if (origin == null || dest == null) return;
                      setState(() {
                        final old = origin;
                        origin = dest;
                        dest = old;
                        fieldVersion++;
                      });
                    },
                  ),
                ),
                AirportField(
                  key: ValueKey('d$fieldVersion'),
                  label: 'Arrival airport',
                  initial: fieldVersion == 0 ? 'LHR · London' : dest,
                  onChanged: (v) => setState(() => dest = v),
                ),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  onPressed: () => pick(false),
                  icon: const Icon(Icons.calendar_today_outlined),
                  label: Text('Depart · ${iso(departure)}'),
                ),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => pick(true),
                        icon: const Icon(Icons.event_repeat),
                        label: Text(
                          returnDate == null ? 'Add return' : iso(returnDate!),
                        ),
                      ),
                    ),
                    if (returnDate != null)
                      IconButton(
                        tooltip: 'Remove return',
                        onPressed: () => setState(() => returnDate = null),
                        icon: const Icon(Icons.close),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: search,
                  icon: const Icon(Icons.search),
                  label: const Text('Search flights'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    backgroundColor: mint,
                    foregroundColor: ink,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const Row(
            children: [
              Icon(Icons.cloud_outlined, color: deepTeal, size: 18),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Forecasts cover arrivals within the next 5 days.',
                  style: TextStyle(color: deepTeal, fontSize: 12),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

class ResultsPage extends StatefulWidget {
  final String origin, dest, day;
  final String? back;
  const ResultsPage({
    super.key,
    required this.origin,
    required this.dest,
    required this.day,
    this.back,
  });
  @override
  State<ResultsPage> createState() => _ResultsPageState();
}

class _ResultsPageState extends State<ResultsPage> {
  late Future<dynamic> future = load();
  Future<dynamic> load() => getJson('/api/flights', {
    'origin': widget.origin,
    'dest': widget.dest,
    'date': widget.day,
    if (widget.back != null) 'return_date': widget.back!,
  });
  void retry() => setState(() => future = load());
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(backgroundColor: paper, title: const Text('Flight results')),
    body: FutureBuilder<dynamic>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Could not load flights. Check the server connection.',
                ),
                TextButton(onPressed: retry, child: const Text('Try again')),
              ],
            ),
          );
        }
        final data = snapshot.data as Map<String, dynamic>;
        final flights = data['flights'] as List;
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: ink,
                borderRadius: BorderRadius.circular(26),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Flight results',
                    style: TextStyle(color: ice, fontSize: 13),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${widget.origin}  →  ${widget.dest}',
                    style: const TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                      color: mint,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${widget.day}${widget.back == null ? '' : '  ·  Return ${widget.back}'}  ·  ${flights.length} results',
                    style: const TextStyle(color: ice, fontSize: 13),
                  ),
                ],
              ),
            ),
            if (data['demo'] == true)
              const Padding(
                padding: EdgeInsets.only(top: 12),
                child: Text(
                  'Demo results · Sample fares and schedules',
                  style: TextStyle(color: Colors.deepOrange),
                ),
              ),
            if (data['stale'] == true)
              Text('Cached fares · ${data['updatedAt']}'),
            if (data['provider'] == 'travelpayouts')
              const Padding(
                padding: EdgeInsets.only(top: 10),
                child: Text('Aviasales cached fares · Prices and availability may change.'),
              ),
            const SizedBox(height: 14),
            if (flights.isEmpty)
              Text(data['provider'] == 'travelpayouts'
                ? 'No cached fares for this route and date. Flights may still be available.'
                : 'No flights found. Try another date.'),
            for (final f in flights)
              FlightCard(
                flight: f as Map<String, dynamic>,
                demo: data['demo'] == true,
              ),
          ],
        );
      },
    ),
  );
}

class FlightCard extends StatelessWidget {
  final Map<String, dynamic> flight;
  final bool demo;
  const FlightCard({super.key, required this.flight, required this.demo});
  @override
  Widget build(BuildContext context) {
    final w = flight['weather'] as Map<String, dynamic>?;
    final condition = w?['condition'] as String? ?? '';
    final icon = condition == 'Clear'
        ? Icons.wb_sunny_outlined
        : condition == 'Rain' || condition == 'Thunderstorm'
        ? Icons.water_drop_outlined
        : Icons.cloud_outlined;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: mint,
                child: Text(
                  flight['carrier'],
                  style: TextStyle(color: ink, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      flight['airline'],
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                    Text(
                      flight['flightNumber'],
                      style: const TextStyle(color: Colors.black54),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Text(
                clockText(flight['departure']),
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      durationText(flight['duration']),
                      style: const TextStyle(fontSize: 12),
                    ),
                    const Divider(),
                    Text(
                      flight['stops'] == null ? 'Stops unknown' : flight['stops'] == 0
                          ? 'Direct'
                          : '${flight['stops']} stops',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ],
                ),
              ),
              Text(
                flight['arrival'] == null ? '—' : clockText(flight['arrival']),
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${flight['departure'].toString().substring(0, 10)} · Local',
                style: const TextStyle(fontSize: 11),
              ),
              Text(
                flight['arrival'] == null ? 'Arrival unknown' :
                  "${flight['arrival'].toString().substring(0, 10)} · ${flight['arrivalEstimated'] == true ? 'Est.' : 'Local'}",
                style: const TextStyle(fontSize: 11),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: paper,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Row(
              children: [
                Icon(icon, color: teal),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    w == null
                        ? '${flight['arrivalAirport']} · Forecast unavailable'
                        : '${flight['arrivalAirport']} · ${w['temperature']}°C · $condition${w['stale'] == true ? ' · Cached' : ''}',
                  ),
                ),
              ],
            ),
          ),
          if (w != null)
            Padding(
              padding: const EdgeInsets.only(top: 5),
              child: Text(
                'Forecast updated ${w['updatedAt']}',
                style: const TextStyle(fontSize: 11, color: Colors.black54),
              ),
            ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Text(
                  "${flight['currency']} ${flight['price']}",
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              FilledButton(
                onPressed: demo || flight['bookingUrl'] == null
                    ? null
                    : () async {
                        final ok = await launchUrl(
                          Uri.parse(flight['bookingUrl']),
                          mode: LaunchMode.externalApplication,
                        );
                        if (!ok && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Could not open Trip.com'),
                            ),
                          );
                        }
                      },
                child: Text(flight['bookingProvider'] == 'Aviasales' ? 'Open Aviasales' : 'Book on Trip.com'),
              ),
            ],
          ),
          if (!demo && flight['bookingUrl'] == null)
            const Text(
              'Affiliate link not configured.',
              style: TextStyle(fontSize: 12),
            ),
        ],
      ),
    );
  }
}
