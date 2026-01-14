// ignore_for_file: use_build_context_synchronously

import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:go_router/go_router.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final currentUser = FirebaseAuth.instance.currentUser;
  final usersRef = FirebaseFirestore.instance.collection('users');
  Map<String, dynamic>? userData;
  File? _localImage;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    if (currentUser == null) return;
    final doc = await usersRef.doc(currentUser!.uid).get();
    if (doc.exists) {
      setState(() {
        userData = doc.data();
      });

      final imagePath = doc.data()?['image'];
      if (imagePath != null && File(imagePath).existsSync()) {
        _localImage = File(imagePath);
      }
    }
  }

  Future<void> _pickAndSaveImageLocally() async {
    final picker = ImagePicker();
    final picked =
        await picker.pickImage(source: ImageSource.gallery, imageQuality: 75);
    if (picked == null) return;

    final dir = await getApplicationDocumentsDirectory();
    final path = '${dir.path}/profile_${currentUser!.uid}.jpg';
    final newImage = await File(picked.path).copy(path);

    await usersRef.doc(currentUser!.uid).update({'image': path});
    setState(() => _localImage = newImage);
  }

  Future<String> _promptForPassword() async {
    String password = '';
    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Re-authentication Required"),
        content: TextField(
          obscureText: true,
          decoration:
              const InputDecoration(labelText: "Enter your current password"),
          onChanged: (val) => password = val,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.secondary,
            ),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.primary,
              foregroundColor: Theme.of(context).colorScheme.onPrimary,
            ),
             child: const Text("Confirm"),
          ),
        ],
      ),
    );
    return password;
  }

  void _showEditDialog() {
    final nameController = TextEditingController(text: userData?['name'] ?? '');
    final emailController =
        TextEditingController(text: userData?['email'] ?? '');
    final phoneController =
        TextEditingController(text: userData?['phone']?.toString() ?? '');
    final addressController =
        TextEditingController(text: userData?['address'] ?? '');

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Edit Profile"),
        content: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.90,
            maxHeight: MediaQuery.of(context).size.height * 0.75,
          ),
          child: SingleChildScrollView(
            child: Column(
              children: [
                _buildSmallInput("Name", nameController),
                _buildSmallInput("Email", emailController),
                _buildSmallInput("Phone", phoneController),
                _buildSmallInput("Address", addressController),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.secondary,
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              final newEmail = emailController.text.trim();

              try {
                if (newEmail.isNotEmpty && newEmail != currentUser!.email) {
                  final password = await _promptForPassword();

                  final cred = EmailAuthProvider.credential(
                    email: currentUser!.email!,
                    password: password,
                  );
                  await currentUser!.reauthenticateWithCredential(cred);

                  await currentUser!.verifyBeforeUpdateEmail(newEmail);

                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text(
                            "Verification email sent to new address. Please verify it.")),
                  );
                }

                await usersRef.doc(currentUser!.uid).update({
                  'name': nameController.text,
                  'phone': int.tryParse(phoneController.text) ?? 0,
                  'address': addressController.text,
                });

                Navigator.pop(context);
                _loadUserData();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Profile updated")),
                );
              } catch (e) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text("Error: $e")),
                );
              }
            },
            child: const Text("Save"),
          ),
        ],
      ),
    );
  }

  Widget _buildSmallInput(String label, TextEditingController controller) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: TextField(
        controller: controller,
        decoration: InputDecoration(
          labelText: label,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          border: const OutlineInputBorder(),
        ),
        style: const TextStyle(fontSize: 13),
      ),
    );
  }

  void _resetPassword() async {
    final email = currentUser?.email;
    if (email == null) return;

    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Password reset link sent")),
      );
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }

  void _logout() async {
    await FirebaseAuth.instance.signOut();
    if (mounted) context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    if (currentUser == null) {
      return Scaffold(
        appBar: AppBar(title: const Text("Your Profile")),
        body: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                "Login to see your Profile",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
              ),
              TextButton(
                onPressed: () => context.go('/login'),
                child: const Text("/Login"),
              ),
            ],
          ),
        ),
      );
    }

    if (userData == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Your Profile'),
        actions: [
          IconButton(icon: const Icon(Icons.edit), onPressed: _showEditDialog),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: ListView(
          children: [
            GestureDetector(
              onTap: _pickAndSaveImageLocally,
              child: CircleAvatar(
                radius: 50,
                backgroundImage:
                    _localImage != null ? FileImage(_localImage!) : null,
                child: _localImage == null
                    ? const Icon(Icons.person, size: 50)
                    : null,
              ),
            ),
            const SizedBox(height: 16),
            _infoTile("Name", userData?['name']),
            _infoTile("Email", userData?['email']),
            _infoTile("Phone", userData?['phone'].toString()),
            _infoTile("Address", userData?['address'] ?? "Not set"),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              icon: const Icon(Icons.lock_reset),
              onPressed: _resetPassword,
              label: const Text("Reset Password"),
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.primary,
                foregroundColor: Theme.of(context).colorScheme.onPrimary,
              ),
            ),
            const SizedBox(height: 10),
            ElevatedButton.icon(
              icon: const Icon(Icons.logout),
              onPressed: _logout,
              label: const Text("Logout"),
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.error,
                foregroundColor: Theme.of(context).colorScheme.onError,
              ),
            ),
            const SizedBox(height: 35),
            ElevatedButton.icon(
              icon: const Icon(Icons.receipt_long),
              onPressed: () => context.go('/orders'),
              label: const Text("Order History"),
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.secondary,
                foregroundColor: Theme.of(context).colorScheme.onSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoTile(String title, String? value) {
    return ListTile(
      title: Text(title),
      subtitle: Text(value ?? 'N/A'),
    );
  }
}
