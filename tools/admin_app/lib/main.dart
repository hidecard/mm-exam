/// Mm Exam Licence Admin — Smith's offline key-issuing app.
/// 1 device = 1 key. Seed stays in app-private storage only.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import 'src/ed25519.dart';
import 'src/licence.dart';

void main() => runApp(const AdminApp());

class Sale {
  Sale({required this.date, required this.serial, required this.scope,
    required this.deviceCode, required this.buyer, required this.note,
    required this.key});
  final String date, serial, scope, deviceCode, buyer, note, key;
  Map<String, dynamic> toJson() => {'date': date, 'serial': serial,
    'scope': scope, 'deviceCode': deviceCode, 'buyer': buyer,
    'note': note, 'key': key};
  factory Sale.fromJson(Map<String, dynamic> j) => Sale(
    date: '${j['date'] ?? ''}', serial: '${j['serial'] ?? ''}',
    scope: '${j['scope'] ?? ''}', deviceCode: '${j['deviceCode'] ?? ''}',
    buyer: '${j['buyer'] ?? ''}', note: '${j['note'] ?? ''}',
    key: '${j['key'] ?? ''}');
}

String randomSerial() {
  const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  final r = Random.secure();
  return List.generate(8, (_) => alphabet[r.nextInt(alphabet.length)]).join();
}

String salesCsv(List<Sale> sales) {
  String esc(String s) => '"${s.replaceAll('"', '""')}"';
  final rows = <String>['date,serial,scope,device_code,buyer,note,key'];
  for (final s in sales) {
    rows.add([s.date, s.serial, s.scope, s.deviceCode, s.buyer, s.note, s.key]
        .map(esc).join(','));
  }
  return rows.join('\n');
}

class AdminApp extends StatefulWidget {
  const AdminApp({super.key});
  @override
  State<AdminApp> createState() => _AdminAppState();
}

class _AdminAppState extends State<AdminApp> {
  bool mm = true;
  int tab = 0;
  List<int>? seed;
  bool seedStored = false;
  final sales = <Sale>[];
  final seedCtrl = TextEditingController();
  final deviceCtrl = TextEditingController();
  final serialCtrl = TextEditingController(text: randomSerial());
  final buyerCtrl = TextEditingController();
  final noteCtrl = TextEditingController();
  final verifyKeyCtrl = TextEditingController();
  final verifyDeviceCtrl = TextEditingController();
  final searchCtrl = TextEditingController();
  String scope = 'ALL';
  String? issuedKey, message, verifyResult;

  String t(String my, String en) => mm ? my : en;

  Future<File?> _file(String name) async {
    if (kIsWeb) return null;
    try {
      final dir = await getApplicationDocumentsDirectory();
      return File('${dir.path}/$name');
    } catch (_) {
      return null;
    }
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final sf = await _file('mm_exam_admin_seed.txt');
    if (sf != null && await sf.exists()) {
      seedStored = (await sf.readAsString()).trim().isNotEmpty;
    }
    final lf = await _file('mm_exam_admin_sales.json');
    if (lf != null && await lf.exists()) {
      try {
        final list = jsonDecode(await lf.readAsString()) as List;
        sales.addAll(list
            .map((e) => Sale.fromJson(Map<String, dynamic>.from(e as Map))));
      } catch (_) {}
    }
    if (mounted) setState(() {});
  }

  Future<void> _saveSales() async {
    final lf = await _file('mm_exam_admin_sales.json');
    await lf?.writeAsString(jsonEncode(sales.map((s) => s.toJson()).toList()));
  }

  String? get pubHex =>
      seed == null ? null : hexEncode(ed25519PublicKey(seed!));
  bool get seedMatchesApp => pubHex == licencePublicKeyHex;

  Future<void> _setSeed(String hex, {bool store = true}) async {
    final clean = hex.trim().toLowerCase().replaceAll(RegExp(r'\s+'), '');
    final bytes = clean.length == 64 ? hexDecode(clean) : null;
    if (bytes == null || bytes.length != 32) {
      setState(() => message =
          t('Seed မှားနေတယ် — hex 64 လုံး ဖြစ်ရမယ်', 'Bad seed — 64 hex chars'));
      return;
    }
    seed = bytes;
    if (store) {
      final sf = await _file('mm_exam_admin_seed.txt');
      if (sf != null) {
        await sf.writeAsString(clean);
        seedStored = true;
      }
    }
    setState(() => message = seedMatchesApp
        ? t('Seed OK — Mm Exam app နဲ့ ကိုက်တယ်', 'Seed OK — matches app')
        : t('သတိ: seed က app public key နဲ့ မကိုက်ဘူး — key တွေ ပွင့်မှာ မဟုတ်ဘူး',
            'WARNING: seed does not match app public key'));
  }

  Future<void> _unlockStored() async {
    final sf = await _file('mm_exam_admin_seed.txt');
    if (sf != null && await sf.exists()) {
      await _setSeed(await sf.readAsString(), store: false);
    }
  }

  Future<void> _removeSeed() async {
    final sf = await _file('mm_exam_admin_seed.txt');
    if (sf != null && await sf.exists()) await sf.delete();
    setState(() {
      seed = null;
      seedStored = false;
      seedCtrl.clear();
      message = t('Seed ဖြုတ်ပြီးပြီ', 'Seed removed');
    });
  }

  void _issue() {
    if (seed == null) {
      setState(() => message = t('Seed အရင် ထည့်ပါ', 'Load seed first'));
      return;
    }
    final device = deviceCtrl.text.trim();
    if (!isValidDeviceCode(device)) {
      setState(() => message = t('Device code မှားနေတယ် (K7XF-H5CO-KCUW-UIQP)',
          'Invalid Device code'));
      return;
    }
    final serial = serialCtrl.text.trim().toUpperCase();
    if (!RegExp(r'^[A-Z0-9]{4,16}$').hasMatch(serial)) {
      setState(() => message = t('Serial မှားနေတယ်', 'Invalid serial'));
      return;
    }
    if (sales.any((s) => s.serial == serial)) {
      setState(() =>
          message = t('Serial ထပ်နေတယ် — အသစ် ထုတ်ပါ', 'Serial already used'));
      return;
    }
    final scopeEnum = switch (scope) {
      'GED' => LicenceScope.ged,
      'G12' => LicenceScope.grade12,
      _ => LicenceScope.all,
    };
    final key = buildLicenceKey(scopeEnum, serial, seed!, deviceCode: device);
    setState(() {
      issuedKey = key;
      sales.insert(0, Sale(
        date: DateTime.now().toIso8601String().substring(0, 19),
        serial: serial, scope: scope, deviceCode: device.toUpperCase(),
        buyer: buyerCtrl.text.trim(), note: noteCtrl.text.trim(), key: key));
      message = t('Key ထုတ်ပြီးပြီ — မှတ်တမ်းထဲ ထည့်ပြီး', 'Key issued + logged');
      serialCtrl.text = randomSerial();
    });
    _saveSales();
  }

  void _verify() {
    final device = verifyDeviceCtrl.text.trim();
    if (!isValidDeviceCode(device)) {
      setState(() => verifyResult = t('Device code မှားနေတယ်', 'Invalid Device code'));
      return;
    }
    final r = checkLicenceKey(verifyKeyCtrl.text, deviceCode: device);
    setState(() => verifyResult = switch (r.verdict) {
          LicenceVerdict.valid =>
            t('မှန်တယ် — ${r.scope.name.toUpperCase()} Pro ပွင့်မယ်',
                'VALID — ${r.scope.name.toUpperCase()} Pro'),
          LicenceVerdict.wrongDevice =>
            t('တခြား device အတွက် key ပါ', 'Key is for ANOTHER device'),
          LicenceVerdict.invalid => t('Key မမှန်ဘူး', 'INVALID key'),
        });
  }

  Future<void> _copy(String text, String done) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (mounted) setState(() => message = done);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Mm Exam Admin',
      theme: ThemeData(colorSchemeSeed: const Color(0xFF2F6FED),
          useMaterial3: true),
      darkTheme: ThemeData(colorSchemeSeed: const Color(0xFF2F6FED),
          brightness: Brightness.dark, useMaterial3: true),
      themeMode: ThemeMode.system,
      home: Builder(builder: (context) {
        final wide = MediaQuery.sizeOf(context).width >= 760;
        final pages = [_issuePage(), _verifyPage(), _logPage()];
        final dests = [
          (Icons.vpn_key_outlined, t('Key ထုတ်', 'Issue')),
          (Icons.verified_outlined, t('စစ်', 'Verify')),
          (Icons.receipt_long_outlined, t('မှတ်တမ်း', 'Sales')),
        ];
        return Scaffold(
          appBar: AppBar(
            title: Text(t('Mm Exam Admin — Key ထုတ်ရန်', 'Mm Exam Admin')),
            actions: [
              TextButton(onPressed: () => setState(() => mm = !mm),
                  child: Text(mm ? 'English' : 'မြန်မာ')),
              Icon(seed == null ? Icons.lock_outline : Icons.lock_open,
                  color: seed == null
                      ? null
                      : (seedMatchesApp ? Colors.green : Colors.orange)),
              const SizedBox(width: 12),
            ],
          ),
          body: Row(children: [
            if (wide)
              NavigationRail(
                selectedIndex: tab,
                onDestinationSelected: (i) => setState(() => tab = i),
                labelType: NavigationRailLabelType.all,
                destinations: [
                  for (final d in dests)
                    NavigationRailDestination(
                        icon: Icon(d.$1), label: Text(d.$2)),
                ],
              ),
            Expanded(child: Center(child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView(padding: const EdgeInsets.all(16), children: [
                if (message != null)
                  Card(
                    color: Theme.of(context).colorScheme.secondaryContainer,
                    child: Padding(padding: const EdgeInsets.all(12),
                        child: Text(message!)),
                  ),
                pages[tab],
              ]),
            ))),
          ]),
          bottomNavigationBar: wide
              ? null
              : NavigationBar(
                  selectedIndex: tab,
                  onDestinationSelected: (i) => setState(() => tab = i),
                  destinations: [
                    for (final d in dests)
                      NavigationDestination(icon: Icon(d.$1), label: d.$2),
                  ],
                ),
        );
      }),
    );
  }

  Widget _seedCard() => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Icon(Icons.key_outlined),
              const SizedBox(width: 8),
              Text(t('Private Seed', 'Private Seed'),
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.bold)),
            ]),
            const SizedBox(height: 8),
            Text(t(
                'သတိ: Seed ရှိသူ key အတု ထုတ်လို့ရတယ်။ App private storage ထဲမှာပဲ သိမ်းတယ်၊ internet မပို့ဘူး။ Offline backup (USB/paper) လုပ်ထားပါ။',
                'WARNING: anyone with the seed can mint keys. App-private storage only, never sent. Keep offline backup.')),
            const SizedBox(height: 12),
            if (seed == null) ...[
              TextField(
                controller: seedCtrl,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: t('Seed hex paste (64 လုံး)', 'Paste seed hex'),
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              Wrap(spacing: 10, children: [
                FilledButton.icon(
                  onPressed: () => _setSeed(seedCtrl.text),
                  icon: const Icon(Icons.lock_open),
                  label: Text(t('Seed သုံး + သိမ်း', 'Use + store')),
                ),
                if (seedStored)
                  OutlinedButton.icon(
                    onPressed: _unlockStored,
                    icon: const Icon(Icons.fingerprint),
                    label: Text(t('သိမ်းထားတာ ဖွင့်', 'Unlock stored')),
                  ),
              ]),
            ] else ...[
              Text(
                seedMatchesApp
                    ? t('Seed loaded — app နဲ့ ကိုက်တယ်', 'Seed loaded — matches')
                    : t('Seed loaded — app နဲ့ မကိုက်ဘူး!', 'Seed loaded — MISMATCH!'),
                style: TextStyle(
                    color: seedMatchesApp ? Colors.green : Colors.orange,
                    fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              Wrap(spacing: 10, children: [
                OutlinedButton.icon(
                  onPressed: () => setState(() {
                    seed = null;
                    message = t('Lock လုပ်ပြီး', 'Locked');
                  }),
                  icon: const Icon(Icons.lock_outline),
                  label: const Text('Lock'),
                ),
                OutlinedButton.icon(
                  onPressed: _removeSeed,
                  icon: const Icon(Icons.delete_outline),
                  label: Text(t('Seed ဖြုတ်', 'Remove seed')),
                ),
              ]),
            ],
          ]),
        ),
      );

  Widget _issuePage() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _seedCard(),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t('Key အသစ် ထုတ်ရန်', 'Issue new key'),
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(value: 'GED', label: Text('GED')),
                        ButtonSegment(value: 'G12', label: Text('Grade 12')),
                        ButtonSegment(value: 'ALL', label: Text('ALL')),
                      ],
                      selected: {scope},
                      onSelectionChanged: (s) =>
                          setState(() => scope = s.first),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: deviceCtrl,
                      textCapitalization: TextCapitalization.characters,
                      decoration: InputDecoration(
                        labelText: t('ဝယ်သူ Device code', 'Buyer Device code'),
                        hintText: 'K7XF-H5CO-KCUW-UIQP',
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(children: [
                      Expanded(child: TextField(
                        controller: serialCtrl,
                        textCapitalization: TextCapitalization.characters,
                        decoration: const InputDecoration(
                            labelText: 'Serial',
                            border: OutlineInputBorder()),
                      )),
                      IconButton(
                        tooltip: t('Serial အသစ်', 'New serial'),
                        onPressed: () =>
                            setState(() => serialCtrl.text = randomSerial()),
                        icon: const Icon(Icons.refresh),
                      ),
                    ]),
                    const SizedBox(height: 12),
                    TextField(
                      controller: buyerCtrl,
                      decoration: InputDecoration(
                        labelText: t('ဝယ်သူ နာမည်', 'Buyer name'),
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: noteCtrl,
                      decoration: InputDecoration(
                        labelText: t('မှတ်ချက် (ငွေ/payment)', 'Note (amount/payment)'),
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: _issue,
                      icon: const Icon(Icons.vpn_key),
                      label: Text(t('Key ထုတ်ပါ', 'Issue key')),
                    ),
                    if (issuedKey != null) ...[
                      const SizedBox(height: 16),
                      SelectableText(issuedKey!,
                          style: const TextStyle(fontFamily: 'monospace')),
                      const SizedBox(height: 10),
                      FilledButton.icon(
                        onPressed: () =>
                            _copy(issuedKey!, t('Key copy ပြီး', 'Key copied')),
                        icon: const Icon(Icons.copy),
                        label: Text(t('Key copy လုပ်', 'Copy key')),
                      ),
                    ],
                  ]),
            ),
          ),
        ],
      );

  Widget _verifyPage() => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t('Key စစ်ရန်', 'Verify key'),
                style: const TextStyle(
                    fontSize: 17, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            TextField(
              controller: verifyKeyCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                  labelText: 'Licence key', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: verifyDeviceCtrl,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                labelText: 'Device code',
                hintText: 'K7XF-H5CO-KCUW-UIQP',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _verify,
              icon: const Icon(Icons.verified_outlined),
              label: Text(t('စစ်ပါ', 'Verify')),
            ),
            if (verifyResult != null) ...[
              const SizedBox(height: 16),
              Text(verifyResult!,
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.bold)),
            ],
          ]),
        ),
      );

  Widget _logPage() {
    final q = searchCtrl.text.trim().toLowerCase();
    final shown = sales.where((s) =>
        q.isEmpty ||
        s.buyer.toLowerCase().contains(q) ||
        s.serial.toLowerCase().contains(q) ||
        s.deviceCode.toLowerCase().contains(q) ||
        s.note.toLowerCase().contains(q)).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: Text(
            '${t('ရောင်းမှတ်တမ်း', 'Sales log')} (${sales.length})',
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold))),
        OutlinedButton.icon(
          onPressed: sales.isEmpty
              ? null
              : () => _copy(salesCsv(sales), t('CSV copy ပြီး', 'CSV copied')),
          icon: const Icon(Icons.download_outlined),
          label: const Text('CSV'),
        ),
      ]),
      const SizedBox(height: 12),
      TextField(
        controller: searchCtrl,
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
          labelText: t('ရှာ (နာမည်/serial/device)', 'Search'),
          prefixIcon: const Icon(Icons.search),
          border: const OutlineInputBorder(),
        ),
      ),
      const SizedBox(height: 12),
      if (shown.isEmpty)
        Text(t('မှတ်တမ်း မရှိသေးပါ', 'No sales yet'))
      else
        for (final s in shown)
          Card(child: ListTile(
            leading: const Icon(Icons.receipt_outlined),
            title: Text('${s.scope} · ${s.serial} · ${s.buyer}'),
            subtitle: Text(
                '${s.date}\n${s.deviceCode}${s.note.isEmpty ? '' : '\n${s.note}'}'),
            isThreeLine: true,
            trailing: Wrap(children: [
              IconButton(
                tooltip: t('Key copy', 'Copy key'),
                icon: const Icon(Icons.copy),
                onPressed: () => _copy(s.key, t('Key copy ပြီး', 'Key copied')),
              ),
              IconButton(
                tooltip: t('ဖျက်', 'Delete'),
                icon: const Icon(Icons.delete_outline),
                onPressed: () {
                  setState(() => sales.remove(s));
                  _saveSales();
                },
              ),
            ]),
          )),
    ]);
  }
}
