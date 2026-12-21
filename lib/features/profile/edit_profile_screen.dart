import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../auth/auth_form.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  TextEditingController? _name;
  bool _busy = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Το αρχικό όνομα διαβάζεται μία φορά, όταν το context έχει πια πρόσβαση στο AppScope.
    _name ??= TextEditingController(
      text: AppScope.of(context).auth.currentUser?.displayName ?? '',
    );
  }

  @override
  void dispose() {
    _name?.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name!.text.trim();
    if (name.isEmpty) return;
    final auth = AppScope.of(context).auth;
    final navigator = Navigator.of(context);
    setState(() => _busy = true);
    await auth.updateDisplayName(name);
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Επεξεργασία προφίλ')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _name,
            decoration: const InputDecoration(labelText: 'Όνομα'),
          ),
          const SizedBox(height: 16),
          BusyButton(label: 'Αποθήκευση', busy: _busy, onPressed: _save),
        ],
      ),
    );
  }
}
