import 'dart:convert';
import 'package:flutter/material.dart';
import 'api.dart';

void main() => runApp(const SportApp());

class SportApp extends StatefulWidget {
  const SportApp({super.key});
  @override
  State<SportApp> createState() => _SportAppState();
}

class _SportAppState extends State<SportApp> {
  final api = SportApi();
  final nav = GlobalKey<NavigatorState>();
  Map<String, dynamic>? user;
  String? notice;
  @override
  void initState() {
    super.initState();
    api.onUnauthorized = () => signOut(expired: true);
  }
  void signOut({bool expired = false}) {
    api.logout();
    if (!mounted) return;
    nav.currentState?.popUntil((r) => r.isFirst);
    setState(() { user = null; notice = expired ? 'Sesi berakhir. Silakan masuk kembali.' : null; });
  }
  @override
  void dispose() { api.close(); super.dispose(); }
  @override
  Widget build(BuildContext context) => MaterialApp(
    navigatorKey: nav, debugShowCheckedModeBanner: false, title: 'SportApp',
    theme: ThemeData(useMaterial3: true, colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff087454)),
      scaffoldBackgroundColor: const Color(0xfff1f5f3),
      inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder(), filled: true, fillColor: Colors.white)),
    home: user == null ? AuthPage(api: api, notice: notice, onLogin: (u) => setState(() {user = u; notice = null;}))
      : CourtsPage(api: api, user: user!, onLogout: () => signOut()),
  );
}

void toast(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

String? requiredText(String? value, int max) {
  final s = value?.trim() ?? '';
  if (s.isEmpty) return 'Wajib diisi';
  if (s.length > max) return 'Maksimal $max karakter';
  return null;
}

class AuthPage extends StatefulWidget {
  const AuthPage({super.key, required this.api, required this.onLogin, this.notice});
  final SportApi api;
  final ValueChanged<Map<String, dynamic>> onLogin;
  final String? notice;
  @override
  State<AuthPage> createState() => _AuthPageState();
}
class _AuthPageState extends State<AuthPage> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController(), email = TextEditingController(), password = TextEditingController();
  bool register = false, busy = false, obscure = true;
  String? error;
  @override
  void dispose() { name.dispose(); email.dispose(); password.dispose(); super.dispose(); }
  Future<void> submit() async {
    if (busy || !form.currentState!.validate()) return;
    setState(() {busy = true; error = null;});
    try {
      if (register) {
        await widget.api.register(name.text.trim(), email.text.trim(), password.text);
        if (!mounted) return;
        setState(() { register = false; password.clear(); });
        toast(context, 'Registrasi berhasil. Silakan masuk.');
      } else {
        final user = await widget.api.login(email.text.trim(), password.text);
        if (!mounted) return;
        widget.onLogin(user);
      }
    } catch (e) { if (mounted) setState(() => error = e.toString()); }
    finally { if (mounted) setState(() => busy = false); }
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: Center(child: SingleChildScrollView(padding: const EdgeInsets.all(24),
      child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 420), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Icon(Icons.sports_soccer, size: 56, color: Color(0xff087454)),
        const SizedBox(height: 8),
        Text('SPORTAPP', textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w900, color: const Color(0xff087454))),
        const Text('Satu API, semua perangkat', textAlign: TextAlign.center),
        const SizedBox(height: 24),
        Card(child: Padding(padding: const EdgeInsets.all(20), child: Form(key: form, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(register ? 'Daftar akun' : 'Masuk', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 8),
          Text(register ? 'Akun baru memiliki role user.' : 'Gunakan akun pada backend SportApp.'),
          if (error != null || widget.notice != null) ...[const SizedBox(height: 12), Text(error ?? widget.notice!, style: TextStyle(color: Theme.of(context).colorScheme.error))],
          const SizedBox(height: 20),
          if (register) ...[TextFormField(controller: name, enabled: !busy, decoration: const InputDecoration(labelText: 'Nama'), validator: (v) => requiredText(v, 191)), const SizedBox(height: 12)],
          TextFormField(controller: email, enabled: !busy, keyboardType: TextInputType.emailAddress, autocorrect: false, decoration: const InputDecoration(labelText: 'Email'), validator: (v) => RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(v?.trim() ?? '') && (v?.trim().length ?? 0) <= 191 ? null : 'Email tidak valid'),
          const SizedBox(height: 12),
          TextFormField(controller: password, enabled: !busy, obscureText: obscure, enableSuggestions: false, autocorrect: false,
            decoration: InputDecoration(labelText: 'Password', suffixIcon: IconButton(onPressed: () => setState(() => obscure = !obscure), icon: Icon(obscure ? Icons.visibility : Icons.visibility_off))),
            validator: (v) => (v == null || v.isEmpty || utf8.encode(v).length > 72 || (register && v.length < 8)) ? (register ? 'Minimal 8 karakter, maksimal 72 byte' : 'Password tidak valid') : null),
          const SizedBox(height: 20),
          FilledButton(onPressed: busy ? null : submit, child: busy ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) : Text(register ? 'Daftar' : 'Masuk')),
          TextButton(onPressed: busy ? null : () => setState(() {register = !register; error = null; password.clear();}), child: Text(register ? 'Sudah punya akun? Masuk' : 'Belum punya akun? Daftar')),
        ])))),
        const SizedBox(height: 12), const Text('REST API • Express • MySQL', textAlign: TextAlign.center),
      ])),
    ))),
  );
}

class CourtsPage extends StatefulWidget {
  const CourtsPage({super.key, required this.api, required this.user, required this.onLogout});
  final SportApi api;
  final Map<String, dynamic> user;
  final VoidCallback onLogout;
  @override
  State<CourtsPage> createState() => _CourtsPageState();
}
class _CourtsPageState extends State<CourtsPage> {
  List<Court> courts = [];
  bool busy = true;
  String? error;
  bool get admin => widget.user['role'] == 'admin';
  @override
  void initState() {super.initState(); load();}
  Future<void> load() async {
    if (!mounted) return;
    setState(() {busy = true; error = null;});
    try { final result = await widget.api.courts(); if (mounted) setState(() => courts = result); }
    catch(e) { if (mounted) setState(() => error = e.toString()); }
    finally { if (mounted) setState(() => busy = false); }
  }
  Future<void> openForm() async {
    final changed = await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => CourtForm(api: widget.api)));
    if (mounted && changed == true) await load();
  }
  Future<void> openDetail(Court court) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => CourtDetail(api: widget.api, id: court.id, admin: admin)));
    if (mounted) await load();
  }
  Future<void> profile() async {
    try { final p = await widget.api.me(); if (!mounted) return;
      await showDialog<void>(context: context, builder: (c) => AlertDialog(title: const Text('Profil pengguna'), content: Text('${p['name']}\n${p['email']}\nRole: ${p['role']}'), actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('Tutup'))]));
    } catch(e) {if (mounted) toast(context, e.toString());}
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('SportApp'), actions: [IconButton(onPressed: busy ? null : load, tooltip: 'Refresh', icon: const Icon(Icons.refresh)), IconButton(onPressed: profile, tooltip: 'Profil', icon: const Icon(Icons.person_outline)), IconButton(onPressed: widget.onLogout, tooltip: 'Keluar', icon: const Icon(Icons.logout))]),
    floatingActionButton: admin ? FloatingActionButton.extended(onPressed: busy ? null : openForm, icon: const Icon(Icons.add), label: const Text('Lapangan')) : null,
    body: RefreshIndicator(onRefresh: load, child: ListView(physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.fromLTRB(16, 16, 16, 100), children: [
      Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: const Color(0xff103c32), borderRadius: BorderRadius.circular(18)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Halo, ${widget.user['name']}', style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
        const SizedBox(height: 6), Text(admin ? 'Admin • Kelola lapangan olahraga' : 'User • Jelajahi lapangan olahraga', style: const TextStyle(color: Colors.white70)),
      ])),
      const SizedBox(height: 20), Text('Daftar lapangan (${courts.length})', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 8),
      if (busy) const Padding(padding: EdgeInsets.all(32), child: Center(child: CircularProgressIndicator()))
      else if (error != null) Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(children: [Text(error!), OutlinedButton(onPressed: load, child: const Text('Coba lagi'))])))
      else if (courts.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('Belum ada data lapangan.')))
      else for (final c in courts) Card(child: ListTile(contentPadding: const EdgeInsets.all(12), leading: const CircleAvatar(child: Icon(Icons.sports_soccer)), title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.bold)), subtitle: Text('${c.sportType} • ${c.location}\n${rupiah(c.pricePerHour)}/jam • ${c.isActive ? 'Aktif' : 'Nonaktif'}'), isThreeLine: true, trailing: const Icon(Icons.chevron_right), onTap: () => openDetail(c))),
    ])),
  );
}

class CourtDetail extends StatefulWidget {
  const CourtDetail({super.key, required this.api, required this.id, required this.admin});
  final SportApi api;
  final int id;
  final bool admin;
  @override
  State<CourtDetail> createState() => _CourtDetailState();
}
class _CourtDetailState extends State<CourtDetail> {
  Court? court;
  String? error;
  bool busy = true;
  @override
  void initState() { super.initState(); load(); }
  Future<void> load() async {
    if (!mounted) return;
    setState(() {busy = true; error = null;});
    try { final result = await widget.api.detail(widget.id); if (mounted) setState(() => court = result); }
    catch(e) {if (mounted) setState(() => error = e.toString());}
    finally {if (mounted) setState(() => busy = false);}
  }
  Future<void> edit() async {
    final changed = await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => CourtForm(api: widget.api, court: court)));
    if (mounted && changed == true) await load();
  }
  Future<void> remove() async {
    final yes = await showDialog<bool>(context: context, builder: (c) => AlertDialog(title: const Text('Hapus lapangan?'), content: Text('Hapus ${court!.name} dari database bersama?'), actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')), FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Hapus'))]));
    if (yes != true || !mounted) return;
    setState(() => busy = true);
    try { await widget.api.deleteCourt(widget.id); if (!mounted) return; toast(context, 'Lapangan berhasil dihapus'); Navigator.pop(context, true); }
    catch(e) {if (mounted) {setState(() => busy = false); toast(context, e.toString());}}
  }
  @override
  Widget build(BuildContext context) {
    final c = court;
    return Scaffold(appBar: AppBar(title: const Text('Detail lapangan')),
      body: busy ? const Center(child: CircularProgressIndicator()) : error != null || c == null ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [Text(error ?? 'Data tidak tersedia'), OutlinedButton(onPressed: load, child: const Text('Coba lagi'))]))) : ListView(padding: const EdgeInsets.all(20), children: [
        Container(height: 140, decoration: BoxDecoration(color: const Color(0xff103c32), borderRadius: BorderRadius.circular(16)), child: const Icon(Icons.sports_soccer, color: Colors.white, size: 68)),
        const SizedBox(height: 20), Text(c.name, style: Theme.of(context).textTheme.headlineSmall), Text('${c.sportType} • ${c.isActive ? 'Aktif' : 'Nonaktif'}'),
        const SizedBox(height: 16), Card(child: Column(children: [ListTile(leading: const Icon(Icons.location_on_outlined), title: const Text('Lokasi'), subtitle: Text(c.location)), ListTile(leading: const Icon(Icons.payments_outlined), title: const Text('Harga per jam'), subtitle: Text(rupiah(c.pricePerHour))), ListTile(leading: const Icon(Icons.description_outlined), title: const Text('Deskripsi'), subtitle: Text(c.description?.isNotEmpty == true ? c.description! : '-'))])),
        if (widget.admin) ...[const SizedBox(height: 16), FilledButton.icon(onPressed: edit, icon: const Icon(Icons.edit), label: const Text('Edit lapangan')), OutlinedButton.icon(onPressed: remove, icon: const Icon(Icons.delete_outline), label: const Text('Hapus lapangan'))],
      ]));
  }
}

class CourtForm extends StatefulWidget {
  const CourtForm({super.key, required this.api, this.court});
  final SportApi api;
  final Court? court;
  @override
  State<CourtForm> createState() => _CourtFormState();
}
class _CourtFormState extends State<CourtForm> {
  final form = GlobalKey<FormState>();
  late final TextEditingController name, sport, location, price, description;
  late bool active;
  bool busy = false;
  String? error;
  @override
  void initState() {
    super.initState(); final c = widget.court;
    name = TextEditingController(text: c?.name ?? ''); sport = TextEditingController(text: c?.sportType ?? '');
    location = TextEditingController(text: c?.location ?? ''); price = TextEditingController(text: c?.pricePerHour.toString() ?? '');
    description = TextEditingController(text: c?.description ?? ''); active = c?.isActive ?? true;
  }
  @override
  void dispose() {for (final c in [name, sport, location, price, description]) {c.dispose();} super.dispose();}
  Future<void> save() async {
    if (busy || !form.currentState!.validate()) return;
    setState(() {busy = true; error = null;});
    try {
      await widget.api.saveCourt({'name': name.text.trim(), 'sportType': sport.text.trim(), 'location': location.text.trim(), 'pricePerHour': int.parse(price.text.trim()), 'description': description.text.trim().isEmpty ? null : description.text.trim(), 'isActive': active}, id: widget.court?.id);
      if (!mounted) return;
      toast(context, 'Lapangan berhasil disimpan'); Navigator.pop(context, true);
    } catch(e) {if (mounted) setState(() => error = e.toString());}
    finally {if (mounted) setState(() => busy = false);}
  }
  Widget field(TextEditingController c, String label, int max) => Padding(padding: const EdgeInsets.only(bottom: 12), child: TextFormField(controller: c, enabled: !busy, decoration: InputDecoration(labelText: label), validator: (v) => requiredText(v, max)));
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: Text(widget.court == null ? 'Tambah lapangan' : 'Edit lapangan')),
    body: Form(key: form, child: ListView(padding: const EdgeInsets.all(20), children: [
      if (error != null) Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(error!, style: TextStyle(color: Theme.of(context).colorScheme.error))),
      field(name, 'Nama lapangan', 191), field(sport, 'Jenis olahraga', 100), field(location, 'Lokasi', 191),
      TextFormField(controller: price, enabled: !busy, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Harga per jam (Rp)', hintText: '100000'), validator: (v) {final n = int.tryParse(v?.trim() ?? ''); return n == null || n < 0 || n > 2147483647 ? 'Masukkan harga bulat 0–2147483647' : null;}),
      const SizedBox(height: 12), TextFormField(controller: description, enabled: !busy, maxLines: 4, decoration: const InputDecoration(labelText: 'Deskripsi (opsional)'), validator: (v) => (v?.length ?? 0) > 2000 ? 'Maksimal 2000 karakter' : null),
      SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Lapangan aktif'), value: active, onChanged: busy ? null : (v) => setState(() => active = v)),
      const SizedBox(height: 12), FilledButton(onPressed: busy ? null : save, child: Text(busy ? 'Menyimpan...' : 'Simpan lapangan')),
    ])));
}
