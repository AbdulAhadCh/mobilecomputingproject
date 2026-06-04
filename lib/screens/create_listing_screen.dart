import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class CreateListingScreen extends StatefulWidget {
  const CreateListingScreen({super.key});

  @override
  State<CreateListingScreen> createState() => _CreateListingScreenState();
}

class _CreateListingScreenState extends State<CreateListingScreen> {
  final _formKey = GlobalKey<FormState>();
  String? _bloodGroup;
  double? _price;

  void _submitListing() async {
    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save();

      final user = FirebaseAuth.instance.currentUser!;
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      final userName = userDoc.data()?['fullName'] ?? 'Anonymous Donor';

      await FirebaseFirestore.instance.collection('marketplace').add({
        'sellerId': user.uid,
        'sellerName': userName,
        'bloodGroup': _bloodGroup,
        'price': _price,
        'postedAt': FieldValue.serverTimestamp(),
        'status': 'available', // <-- Set initial status
      });

      if (mounted) {
        Navigator.pop(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create New Listing')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              DropdownButtonFormField<String>(
                decoration: const InputDecoration(labelText: 'Blood Group'),
                value: _bloodGroup,
                items: ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-']
                    .map(
                      (label) =>
                          DropdownMenuItem(child: Text(label), value: label),
                    )
                    .toList(),
                onChanged: (value) => setState(() => _bloodGroup = value),
                validator: (value) =>
                    value == null ? 'Please select a blood group' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                decoration: const InputDecoration(labelText: 'Price per Unit'),
                keyboardType: TextInputType.number,
                onSaved: (value) => _price = double.tryParse(value!),
                validator: (value) {
                  if (value == null || value.isEmpty)
                    return 'Please enter a price';
                  if (double.tryParse(value) == null)
                    return 'Please enter a valid number';
                  return null;
                },
              ),
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: _submitListing,
                child: const Text('Create Listing'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
