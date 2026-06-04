import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class CreateRequestScreen extends StatefulWidget {
  const CreateRequestScreen({super.key});

  @override
  State<CreateRequestScreen> createState() => _CreateRequestScreenState();
}

class _CreateRequestScreenState extends State<CreateRequestScreen> {
  final _formKey = GlobalKey<FormState>();
  final hospitalController = TextEditingController();
  final notesController = TextEditingController();
  String? bloodGroup;
  String urgency = 'Normal';
  String? _selectedCity;

  final List<String> _cities = [
    'Karachi',
    'Lahore',
    'Faisalabad',
    'Rawalpindi',
    'Gujranwala',
    'Peshawar',
    'Multan',
    'Hyderabad',
    'Islamabad',
    'Quetta',
    'Layyah',
  ];

  Future<void> createRequest() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCity == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please select a city.')));
      return;
    }

    try {
      final user = FirebaseAuth.instance.currentUser!;
      await FirebaseFirestore.instance.collection('requests').add({
        'patientId': user.uid,
        'hospital': hospitalController.text.trim(),
        'bloodGroup': bloodGroup,
        'urgency': urgency,
        'notes': notesController.text.trim(),
        'status': 'Pending',
        'city': _selectedCity,
        'timestamp':
            FieldValue.serverTimestamp(), // Added timestamp for sorting
      });
      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create Blood Request')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildSectionTitle(context, 'Request Details'),
              const SizedBox(height: 16),
              _buildDropdown(
                label: 'Blood Group',
                value: bloodGroup,
                items: ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'],
                onChanged: (val) => setState(() => bloodGroup = val),
              ),
              const SizedBox(height: 16),
              _buildDropdown(
                label: 'Urgency',
                value: urgency,
                items: ['Normal', 'Urgent'],
                onChanged: (val) => setState(() => urgency = val!),
              ),
              const SizedBox(height: 24),
              _buildSectionTitle(context, 'Location'),
              const SizedBox(height: 16),
              _buildTextField(
                controller: hospitalController,
                label: 'Hospital Name',
              ),
              const SizedBox(height: 16),
              _buildDropdown(
                label: 'City',
                value: _selectedCity,
                items: _cities,
                onChanged: (val) => setState(() => _selectedCity = val),
              ),
              const SizedBox(height: 24),
              _buildSectionTitle(context, 'Additional Information'),
              const SizedBox(height: 16),
              _buildTextField(
                controller: notesController,
                label: 'Notes (Optional)',
                maxLines: 4,
              ),
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: createRequest,
                child: const Text(
                  'Submit Request',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title) {
    return Text(
      title,
      style: Theme.of(
        context,
      ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    int maxLines = 1,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
      validator: (value) => (value == null || value.isEmpty) && maxLines == 1
          ? 'Please fill this field'
          : null,
    );
  }

  Widget _buildDropdown({
    required String label,
    String? value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    return DropdownButtonFormField<String>(
      value: value,
      onChanged: onChanged,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
      validator: (value) => value == null ? 'Please select an option' : null,
      items: items
          .map((e) => DropdownMenuItem(value: e, child: Text(e)))
          .toList(),
    );
  }
}
