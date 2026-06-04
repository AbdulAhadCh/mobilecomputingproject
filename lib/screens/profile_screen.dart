import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'login_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final fullNameController = TextEditingController();
  final phoneController = TextEditingController();
  final cityController = TextEditingController();
  final lastDonationDateController = TextEditingController();

  String? bloodGroup;
  String? userRole;

  @override
  void initState() {
    super.initState();
    fetchUserData();
  }

  Future<void> fetchUserData() async {
    final user = FirebaseAuth.instance.currentUser!;
    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();
    final data = doc.data()!;

    setState(() {
      fullNameController.text = data['fullName'] ?? '';
      phoneController.text = data['phone'] ?? '';
      cityController.text = data['city'] ?? '';
      bloodGroup = data['bloodGroup'];
      userRole = data['role'];
      if (data.containsKey('lastDonationDate') &&
          data['lastDonationDate'].isNotEmpty) {
        lastDonationDateController.text = data['lastDonationDate'];
      }
    });
  }

  Future<void> saveProfile() async {
    try {
      final user = FirebaseAuth.instance.currentUser!;
      final data = {
        'fullName': fullNameController.text.trim(),
        'bloodGroup': bloodGroup,
        'phone': phoneController.text.trim(),
        'city': cityController.text.trim(),
      };

      if (userRole == 'donor') {
        data['lastDonationDate'] = lastDonationDateController.text.trim();
      }

      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .update(data);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile updated successfully')),
      );
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            TextField(
              controller: fullNameController,
              decoration: const InputDecoration(labelText: 'Full Name'),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: bloodGroup,
              onChanged: (value) => setState(() => bloodGroup = value),
              decoration: const InputDecoration(labelText: 'Blood Group'),
              items: [
                'A+',
                'A-',
                'B+',
                'B-',
                'AB+',
                'AB-',
                'O+',
                'O-',
              ].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: phoneController,
              decoration: const InputDecoration(labelText: 'Phone Number'),
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: cityController,
              decoration: const InputDecoration(labelText: 'City'),
            ),
            if (userRole == 'donor') ...[
              const SizedBox(height: 12),
              TextField(
                controller: lastDonationDateController,
                decoration: const InputDecoration(
                  labelText: 'Last Donation Date',
                ),
                readOnly: true,
                onTap: () async {
                  final date = await showDatePicker(
                    context: context,
                    initialDate: DateTime.now(),
                    firstDate: DateTime(2000),
                    lastDate: DateTime.now(),
                  );

                  if (date != null) {
                    lastDonationDateController.text = DateFormat(
                      'yyyy-MM-dd',
                    ).format(date);
                  }
                },
              ),
            ],
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: saveProfile,
                child: const Text('Save'),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () async {
                  await FirebaseAuth.instance.signOut();
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                    (_) => false,
                  );
                },
                child: const Text('Logout'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
