import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import 'create_request_screen.dart';
import 'request_details_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  String? _userRole;
  String? _userBloodGroup;
  String? _userCity;
  bool _isAvailable = false;

  @override
  void initState() {
    super.initState();
    _fetchUserData();
  }

  Future<void> _fetchUserData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();
    if (!doc.exists || !mounted) return;
    final data = doc.data()!;

    setState(() {
      _userRole = data['role'];
      _userBloodGroup = data['bloodGroup'];
      _userCity = data['city'];
      _isAvailable = data['isAvailable'] ?? false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _fetchUserData,
        child: _userRole == null
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.all(16.0),
                child: _userRole == 'donor'
                    ? _buildDonorDashboard()
                    : _buildPatientDashboard(),
              ),
      ),
    );
  }

  Widget _buildPatientDashboard() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ElevatedButton.icon(
          icon: const Icon(Icons.add),
          label: const Text('Create New Blood Request'),
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const CreateRequestScreen()),
          ),
        ),
        const SizedBox(height: 20),
        _buildSectionTitle('My Requests'),
        _buildMyRequestList(),
      ],
    );
  }

  Widget _buildDonorDashboard() {
    return Column(
      children: [
        _buildAvailabilityToggle(),
        const SizedBox(height: 20),
        _buildSectionTitle('Pending Requests in $_userCity'),
        _buildDonorRequestList(),
        const SizedBox(height: 20),
        _buildSectionTitle('My Donation History'),
        _buildDonationHistory(),
      ],
    );
  }

  Widget _buildMyRequestList() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('requests')
          .where('patientId', isEqualTo: FirebaseAuth.instance.currentUser!.uid)
          .orderBy('timestamp', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(16.0),
              child: Text('You have no requests.'),
            ),
          );
        }

        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: snapshot.data!.docs.length,
          itemBuilder: (context, index) =>
              _buildMyRequestCard(snapshot.data!.docs[index]),
        );
      },
    );
  }

  Widget _buildDonorRequestList() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('requests')
          .where('status', isEqualTo: 'Pending')
          .where('city', isEqualTo: _userCity)
          .where('bloodGroup', whereIn: [_userBloodGroup, 'O-'])
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(16.0),
              child: Text('No pending requests match your profile.'),
            ),
          );
        }

        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: snapshot.data!.docs.length,
          itemBuilder: (context, index) =>
              _buildDonorRequestCard(snapshot.data!.docs[index]),
        );
      },
    );
  }

  Widget _buildDonationHistory() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('requests')
          .where('donorId', isEqualTo: FirebaseAuth.instance.currentUser!.uid)
          .where('status', isEqualTo: 'Accepted')
          .orderBy('timestamp', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(16.0),
              child: Text('Your donation history is empty.'),
            ),
          );
        }

        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: snapshot.data!.docs.length,
          itemBuilder: (context, index) {
            final donation = snapshot.data!.docs[index];
            final acceptedDate = (donation['timestamp'] as Timestamp?)
                ?.toDate();
            return Card(
              margin: const EdgeInsets.symmetric(vertical: 8),
              child: ListTile(
                leading: const Icon(Icons.bloodtype, color: Colors.green),
                title: Text('Donated at ${donation['hospital']}'),
                subtitle: acceptedDate != null
                    ? Text('On: ${DateFormat.yMMMd().format(acceptedDate)}')
                    : null,
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildMyRequestCard(QueryDocumentSnapshot request) {
    final isAccepted = request['status'] == 'Accepted';
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        title: Text(
          'To: ${request['hospital']}',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text('Urgency: ${request['urgency']}'),
        trailing: Chip(
          label: Text(request['status']),
          backgroundColor: isAccepted
              ? Colors.green.withOpacity(0.2)
              : Colors.orange.withOpacity(0.2),
          labelStyle: TextStyle(
            color: isAccepted ? Colors.green : Colors.orange,
            fontWeight: FontWeight.bold,
          ),
        ),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => RequestDetailsScreen(request: request),
          ),
        ),
      ),
    );
  }

  Widget _buildDonorRequestCard(QueryDocumentSnapshot request) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: ListTile(
        leading: CircleAvatar(
          child: Text(request['bloodGroup']),
          backgroundColor: Theme.of(context).primaryColor.withOpacity(0.1),
        ),
        title: Text(
          'Request at ${request['hospital']}',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text('Urgency: ${request['urgency']}'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => RequestDetailsScreen(request: request),
          ),
        ),
      ),
    );
  }

  Widget _buildAvailabilityToggle() {
    return Card(
      child: SwitchListTile(
        title: const Text(
          'Available for Donation',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        value: _isAvailable,
        onChanged: (value) {
          setState(() => _isAvailable = value);
          FirebaseFirestore.instance
              .collection('users')
              .doc(FirebaseAuth.instance.currentUser!.uid)
              .update({'isAvailable': value});
        },
        activeColor: Theme.of(context).primaryColor,
        secondary: Icon(
          _isAvailable ? Icons.check_circle : Icons.cancel,
          color: _isAvailable ? Colors.green : Colors.grey,
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Text(
        title,
        textAlign: TextAlign.center,
        style: Theme.of(
          context,
        ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
      ),
    );
  }
}
