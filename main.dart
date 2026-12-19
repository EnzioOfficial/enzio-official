import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const supabaseUrl = String.fromEnvironment('SUPABASE_URL', defaultValue: 'https://cajtcprizynlyzxeivoh.supabase.co');
const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY', defaultValue: 'sb_publishable_E-fGpnV5N-JYaPEC89k9RA_mefmTdcO');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(url: supabaseUrl, anonKey: supabaseAnonKey);
  runApp(const EnzioApp());
}

class EnzioApp extends StatelessWidget {
  const EnzioApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Enzio Official', debugShowCheckedModeBanner: false,
    theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0877D1)), useMaterial3: true),
    home: const AuthGate(),
  );
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});
  @override
  Widget build(BuildContext context) => StreamBuilder<AuthState>(
    stream: Supabase.instance.client.auth.onAuthStateChange,
    builder: (context, snapshot) {
      final session = Supabase.instance.client.auth.currentSession;
      return session == null ? const LoginPage() : const ProfileGate();
    },
  );
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}
class _LoginPageState extends State<LoginPage> {
  final email = TextEditingController();
  final password = TextEditingController();
  bool busy = false, obscure = true;
  String? error;
  Future<void> login() async {
    setState(() { busy = true; error = null; });
    try {
      await Supabase.instance.client.auth.signInWithPassword(email: email.text.trim(), password: password.text);
    } on AuthException catch (e) { setState(() => error = e.message); }
      catch (e) { setState(() => error = 'Gagal masuk. Periksa koneksi internet.'); }
    if (mounted) setState(() => busy = false);
  }
  @override
  void dispose() { email.dispose(); password.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF2F7FD), body: Center(child: SingleChildScrollView(padding: const EdgeInsets.all(24), child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 420), child: Card(elevation: 1, child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [
      const Icon(Icons.ac_unit, size: 54, color: Color(0xFF0877D1)), const SizedBox(height: 12),
      const Text('ENZIO OFFICIAL', style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
      const Text('Manajemen Service AC', style: TextStyle(color: Colors.blueGrey)), const SizedBox(height: 28),
      TextField(controller: email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.email_outlined), border: OutlineInputBorder())), const SizedBox(height: 14),
      TextField(controller: password, obscureText: obscure, decoration: InputDecoration(labelText: 'Password', prefixIcon: const Icon(Icons.lock_outline), border: const OutlineInputBorder(), suffixIcon: IconButton(icon: Icon(obscure ? Icons.visibility : Icons.visibility_off), onPressed: () => setState(() => obscure = !obscure)))),
      if (error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(error!, style: const TextStyle(color: Colors.red))), const SizedBox(height: 20),
      SizedBox(width: double.infinity, child: FilledButton(onPressed: busy ? null : login, child: Padding(padding: const EdgeInsets.all(12), child: busy ? const CircularProgressIndicator() : const Text('MASUK')))),
      const SizedBox(height: 10), const Text('Gunakan akun yang sudah dibuat di Supabase Auth.', textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: Colors.blueGrey)),
    ])))))));
  }
}

class ProfileGate extends StatefulWidget { const ProfileGate({super.key}); @override State<ProfileGate> createState() => _ProfileGateState(); }
class _ProfileGateState extends State<ProfileGate> {
  String? role, fullName, error;
  @override void initState() { super.initState(); loadProfile(); }
  Future<void> loadProfile() async {
    try {
      final user = Supabase.instance.client.auth.currentUser!;
      final row = await Supabase.instance.client.from('profiles').select('role, full_name').eq('id', user.id).maybeSingle();
      if (row == null) { setState(() => error = 'Profil belum ditemukan. Hubungi admin untuk mengatur profil akun.'); return; }
      setState(() { role = (row['role'] ?? '').toString().toLowerCase(); fullName = row['full_name']?.toString(); });
    } catch (e) { setState(() => error = 'Tidak dapat membaca profil atau izin database: $e'); }
  }
  @override Widget build(BuildContext context) {
    if (error != null) return Scaffold(body: Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [Text(error!, textAlign: TextAlign.center), const SizedBox(height: 16), FilledButton(onPressed: () async { await Supabase.instance.client.auth.signOut(); }, child: const Text('Kembali ke login'))]))));
    if (role == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (role != 'admin' && role != 'employee' && role != 'karyawan') return Scaffold(body: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [const Text('Role akun belum dikenali.'), Text(role!), FilledButton(onPressed: () => Supabase.instance.client.auth.signOut(), child: const Text('Keluar'))])));
    return AppWebView(role: role!, fullName: fullName ?? '');
  }
}

class AppWebView extends StatefulWidget {
  final String role, fullName;
  const AppWebView({super.key, required this.role, required this.fullName});
  @override State<AppWebView> createState() => _AppWebViewState();
}
class _AppWebViewState extends State<AppWebView> {
  late final WebViewController controller;
  bool loading = true;
  @override void initState() {
    super.initState();
    controller = WebViewController()..setJavaScriptMode(JavaScriptMode.unrestricted)..setBackgroundColor(const Color(0xFFF4F8FC))
      ..setNavigationDelegate(NavigationDelegate(onPageFinished: (_) async {
        final role = widget.role;
        await controller.runJavaScript("""
          localStorage.setItem('enzio_auth_role', '$role');
          localStorage.setItem('enzio_auth_name', ${_js(widget.fullName)});
          if ('$role' != 'admin') {
            document.querySelectorAll('[data-tab="finance"]').forEach(e => e.style.display='none');
            const finance=document.getElementById('finance'); if(finance) finance.style.display='none';
          }
          const top=document.querySelector('header .top');
          if(top && !document.getElementById('enzioAccountBar')) {
            const bar=document.createElement('div'); bar.id='enzioAccountBar'; bar.style.cssText='margin-top:10px;font-size:12px;display:flex;justify-content:space-between;align-items:center;gap:8px';
            bar.innerHTML='<span>Masuk: '+${_js(widget.fullName.isEmpty ? widget.role : widget.fullName)}+'</span><button id="enzioLogout" style="border:1px solid #ffffff88;background:transparent;color:white;border-radius:8px;padding:6px 10px">Keluar</button>';
            document.querySelector('header').appendChild(bar);
            document.getElementById('enzioLogout').onclick=()=>EnzioBridge.logout();
          }
        """);
        if (mounted) setState(() => loading = false);
      }))
      ..addJavaScriptChannel('EnzioBridge', onMessageReceived: (_) async { await Supabase.instance.client.auth.signOut(); })
      ..loadFlutterAsset('assets/enzio_app.html');
  }
  String _js(String s) => "'${s.replaceAll('\\', '\\\\').replaceAll("'", "\\'").replaceAll('\n', ' ')}'";
  Future<bool> handleBack() async { if (await controller.canGoBack()) { await controller.goBack(); return false; } return true; }
  @override Widget build(BuildContext context) => PopScope(canPop: false, onPopInvokedWithResult: (didPop, result) async { if (!didPop && await handleBack() && mounted) await Supabase.instance.client.auth.signOut(); }, child: Scaffold(body: SafeArea(child: Stack(children: [WebViewWidget(controller: controller), if (loading) const Center(child: CircularProgressIndicator())]))));
}
