import 'package:flutter/material.dart';
import 'screens/admin_mobile_screen.dart';
import 'data/catalog_database.dart';
import 'services/admin_mobile_auth.dart';

// Entry point for the separately installable administrative edition.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  CatalogDatabase.configureAdminEdition();
  runApp(const AdminEditionApp());
}

class AdminEditionApp extends StatelessWidget {
  const AdminEditionApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Aminbookhouse Admin',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF315C55)), useMaterial3: true),
    home: const _AdminGate(),
  );
}

class _AdminGate extends StatefulWidget {
  const _AdminGate();
  @override
  State<_AdminGate> createState() => _AdminGateState();
}

class _AdminGateState extends State<_AdminGate> {
  final _password = TextEditingController();
  bool _ready = false, _configured = false, _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    AdminMobileAuth.configured().then((v) { if (mounted) setState(() { _configured = v; _ready = true; }); });
  }
  @override
  void dispose() { _password.dispose(); super.dispose(); }

  Future<void> _submit() async {
    setState(() { _busy = true; _error = null; });
    try {
      if (_configured) {
        if (!await AdminMobileAuth.verify(_password.text)) throw StateError('گذرواژه صحیح نیست.');
      } else {
        await AdminMobileAuth.setPassword(_password.text);
      }
      if (mounted) Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: (_) => const AdminMobileScreen()));
    } catch (e) {
      if (mounted) setState(() => _error = e.toString().replaceFirst('Bad state: ', ''));
    } finally { if (mounted) setState(() => _busy = false); }
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.admin_panel_settings_outlined, size: 64),
                const SizedBox(height: 16),
                Text(_configured ? 'ورود به پنل مدیریت' : 'تنظیم گذرواژه مدیر', style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 8),
                Text(_configured ? 'گذرواژه مدیر را وارد کنید.' : 'در نخستین اجرا گذرواژه‌ای با حداقل ۱۰ نویسه تعیین کنید.'),
                const SizedBox(height: 16),
                TextField(controller: _password, obscureText: true, decoration: const InputDecoration(labelText: 'گذرواژه', border: OutlineInputBorder()), onSubmitted: (_) => _submit()),
                if (_error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error))),
                const SizedBox(height: 16),
                SizedBox(width: double.infinity, child: FilledButton(onPressed: _busy ? null : _submit, child: Text(_busy ? 'لطفاً صبر کنید...' : _configured ? 'ورود' : 'ثبت گذرواژه'))),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
