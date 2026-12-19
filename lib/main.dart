import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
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
      ..addJavaScriptChannel('EnzioPrint', onMessageReceived: (message) { _createAndPrintReceipt(message.message); })
      ..loadFlutterAsset('assets/enzio_app.html');
  }

  Future<void> _createAndPrintReceipt(String raw) async {
    try {
      final data = jsonDecode(raw) as Map<String, dynamic>;
      final rows = (data['items'] as List<dynamic>? ?? []).map((item) {
        final row = Map<String, dynamic>.from(item as Map);
        final qty = (row['qty'] as num?)?.toDouble() ?? 1;
        final price = (row['price'] as num?)?.toDouble() ?? 0;
        return <String, dynamic>{
          'name': row['name']?.toString() ?? '-',
          'qty': qty,
          'unit': row['unit']?.toString() ?? 'unit',
          'price': price,
          'total': qty * price,
        };
      }).toList();
      final doc = pw.Document();
      final blue = PdfColor.fromHex('#24577C');
      final pale = PdfColor.fromHex('#EAF2FC');
      String money(dynamic value) {
        final n = (value as num?)?.round() ?? 0;
        final s = n.toString();
        final out = StringBuffer();
        for (var i = 0; i < s.length; i++) {
          if (i > 0 && (s.length - i) % 3 == 0) out.write('.');
          out.write(s[i]);
        }
        return 'Rp${out.toString()}';
      }
      doc.addPage(pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(34),
        build: (context) => [
          pw.Center(child: pw.Text('ENZIO OFFICIAL', style: pw.TextStyle(fontSize: 23, fontWeight: pw.FontWeight.bold, color: blue))),
          pw.SizedBox(height: 3),
          pw.Center(child: pw.Text('SERVICE & INSTALASI • AC', style: const pw.TextStyle(fontSize: 10))),
          pw.Center(child: pw.Text('WhatsApp: 08981799966', style: const pw.TextStyle(fontSize: 9))),
          pw.Center(child: pw.Text('Jl. Letjen TNI ZA Maulani RT.23 No.08 Sungai Nangka, Balikpapan Selatan', style: const pw.TextStyle(fontSize: 8))),
          pw.SizedBox(height: 10),
          pw.Container(height: 3, color: blue),
          pw.SizedBox(height: 14),
          pw.Center(child: pw.Text('RINCIAN BIAYA PEKERJAAN AC', style: pw.TextStyle(fontSize: 15, fontWeight: pw.FontWeight.bold, color: blue))),
          pw.SizedBox(height: 14),
          pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            pw.Expanded(child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
              pw.Text(data['customerAddress']?.toString() ?? '-', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
              pw.Text(data['customerName']?.toString() ?? '-'),
              pw.Text('WA: ${data['customerPhone'] ?? '-'}'),
            ])),
            pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
              pw.Text('No. Nota: ${data['invoiceNo'] ?? '-'}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
              pw.Text('Tanggal: ${data['dateLabel'] ?? '-'}'),
            ]),
          ]),
          pw.SizedBox(height: 14),
          pw.TableHelper.fromTextArray(
            headers: ['NO', 'ITEM', 'QTY', 'HARGA SATUAN', 'TOTAL'],
            data: rows.asMap().entries.map((entry) {
              final r = entry.value;
              return [
                '${entry.key + 1}.',
                r['name'].toString(),
                '${r['qty']} ${r['unit']}',
                money(r['price']),
                money(r['total']),
              ];
            }).toList(),
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.black, fontSize: 8),
            headerDecoration: pw.BoxDecoration(color: pale),
            cellStyle: const pw.TextStyle(fontSize: 8),
            cellAlignment: pw.Alignment.centerLeft,
            cellAlignments: {
              0: pw.Alignment.center,
              2: pw.Alignment.center,
              3: pw.Alignment.centerRight,
              4: pw.Alignment.centerRight,
            },
            border: pw.TableBorder.all(color: PdfColor.fromHex('#C8D5E0'), width: .6),
            cellPadding: const pw.EdgeInsets.all(7),
          ),
          pw.SizedBox(height: 12),
          pw.Align(alignment: pw.Alignment.centerRight, child: pw.SizedBox(width: 250, child: pw.Column(children: [
            _pdfTotalRow('SUBTOTAL', money(data['subtotal']), false, blue, pale),
            if (((data['discount'] as num?)?.toDouble() ?? 0) > 0)
              _pdfTotalRow(data['discountLabel']?.toString() ?? 'DISKON', '- ${money(data['discount'])}', false, blue, pale),
            _pdfTotalRow('GRAND TOTAL', money(data['grandTotal']), true, blue, pale),
          ]))),
          pw.SizedBox(height: 18),
          pw.Text('CATATAN PEMBAYARAN', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: blue, fontSize: 10)),
          pw.Text('Transfer / Cash / QRIS\nPembayaran dapat dilakukan saat pengerjaan.\nTerima kasih atas kepercayaan Anda.', style: const pw.TextStyle(fontSize: 9)),
          pw.SizedBox(height: 38),
          pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
            pw.Text('ENZIO OFFICIAL\nService & Instalasi', style: const pw.TextStyle(fontSize: 9)),
            pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
              if (data['warrantyEnabled'] == true)
                pw.Text('Garansi ${data['warrantyDays'] ?? 30} hari', style: pw.TextStyle(color: PdfColors.red, fontWeight: pw.FontWeight.bold, fontSize: 9)),
              pw.Text(data['warrantyNote']?.toString() ?? 'Tidak ada garansi', style: pw.TextStyle(fontSize: 8, fontStyle: pw.FontStyle.italic)),
            ]),
          ]),
        ],
      ));
      await Printing.layoutPdf(
        onLayout: (format) async => doc.save(),
        name: 'Nota-Enzio-${data['invoiceNo'] ?? 'service'}.pdf',
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal membuat PDF nota: $e')),
      );
    }
  }

  pw.Widget _pdfTotalRow(String label, String value, bool highlight, PdfColor blue, PdfColor pale) {
    return pw.Container(
      color: highlight ? pale : PdfColors.white,
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 7),
      child: pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
        pw.Text(label, style: pw.TextStyle(fontSize: highlight ? 10 : 9, fontWeight: pw.FontWeight.bold, color: blue)),
        pw.Text(value, style: pw.TextStyle(fontSize: highlight ? 10 : 9, fontWeight: pw.FontWeight.bold, color: blue)),
      ]),
    );
  }

  String _js(String s) => "'${s.replaceAll('\\', '\\\\').replaceAll("'", "\\'").replaceAll('\n', ' ')}'";
  Future<bool> handleBack() async { if (await controller.canGoBack()) { await controller.goBack(); return false; } return true; }
  @override Widget build(BuildContext context) => PopScope(canPop: false, onPopInvokedWithResult: (didPop, result) async { if (!didPop && await handleBack() && mounted) await Supabase.instance.client.auth.signOut(); }, child: Scaffold(body: SafeArea(child: Stack(children: [WebViewWidget(controller: controller), if (loading) const Center(child: CircularProgressIndicator())]))));
}
