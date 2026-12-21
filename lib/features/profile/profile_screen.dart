import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../core/ui.dart';
import '../history/favorites_screen.dart';
import '../history/history_screen.dart';
import 'edit_profile_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = AppScope.of(context).auth;
    return Scaffold(
      appBar: AppBar(title: const Text('Προφίλ')),
      body: ListenableBuilder(
        listenable: auth,
        builder: (context, _) {
          final user = auth.currentUser;
          return ListView(
            children: [
              ListTile(
                leading: const CircleAvatar(child: Icon(Icons.person)),
                title: Text(user?.displayName ?? ''),
                subtitle: Text(user?.email ?? ''),
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: const Text('Επεξεργασία προφίλ'),
                onTap: () => openScreen(context, const EditProfileScreen()),
              ),
              ListTile(
                leading: const Icon(Icons.history),
                title: const Text('Ιστορικό'),
                onTap: () => openScreen(context, const HistoryScreen()),
              ),
              ListTile(
                leading: const Icon(Icons.favorite_border),
                title: const Text('Αγαπημένα'),
                onTap: () => openScreen(context, const FavoritesScreen()),
              ),
              ListTile(
                leading: const Icon(Icons.logout),
                title: const Text('Αποσύνδεση'),
                onTap: auth.signOut,
              ),
            ],
          );
        },
      ),
    );
  }
}
