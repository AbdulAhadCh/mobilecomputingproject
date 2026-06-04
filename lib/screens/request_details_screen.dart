import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class RequestDetailsScreen extends StatefulWidget {
  final QueryDocumentSnapshot request;

  const RequestDetailsScreen({super.key, required this.request});

  @override
  State<RequestDetailsScreen> createState() => _RequestDetailsScreenState();
}

class _RequestDetailsScreenState extends State<RequestDetailsScreen> {
  Map<String, dynamic>? _otherUserData;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchOtherUserData();
  }

  void _fetchOtherUserData() async {
    try {
      final requestData = widget.request.data() as Map<String, dynamic>;

      String? otherId = requestData['patientId'];

      if (otherId != null) {
        final doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(otherId)
            .get();
        if (mounted) {
          setState(() {
            _otherUserData = doc.data();
            _isLoading = false;
          });
        }
      } else {
        if (mounted) setState(() => _isLoading = false);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error fetching details: ${e.toString()}')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final requestData = widget.request.data() as Map<String, dynamic>;

    return Scaffold(
      appBar: AppBar(title: const Text('Request Details')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  if (_otherUserData != null) ...[
                    _buildUserInfoCard(theme, _otherUserData!),
                    const SizedBox(height: 16),
                  ],
                  Card(
                    child: Column(
                      children: [
                        _buildInfoRow(
                          theme,
                          icon: Icons.bloodtype,
                          title: 'Blood Group',
                          value: requestData['bloodGroup'],
                        ),
                        const Divider(height: 1),
                        _buildInfoRow(
                          theme,
                          icon: Icons.local_hospital,
                          title: 'Hospital',
                          value: requestData['hospital'],
                        ),
                        const Divider(height: 1),
                        _buildInfoRow(
                          theme,
                          icon: Icons.location_city,
                          title: 'City',
                          value: requestData['city'],
                        ),
                        const Divider(height: 1),
                        _buildInfoRow(
                          theme,
                          icon: Icons.priority_high,
                          title: 'Urgency',
                          value: requestData['urgency'],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Additional Notes',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            requestData['notes'].isNotEmpty
                                ? requestData['notes']
                                : 'No additional notes were provided.',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
      bottomNavigationBar: _buildActionButtons(context, theme),
    );
  }

  Widget _buildUserInfoCard(ThemeData theme, Map<String, dynamic> userData) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            CircleAvatar(
              radius: 24,
              child: Text(userData['fullName']?[0] ?? 'U'),
            ),
            const SizedBox(width: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  userData['fullName'] ?? 'User',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
                Text('Patient', style: TextStyle(color: Colors.grey[600])),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(
    ThemeData theme, {
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12.0, horizontal: 16.0),
      child: Row(
        children: [
          Icon(icon, color: theme.primaryColor, size: 22),
          const SizedBox(width: 16),
          Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
          ),
          const Spacer(),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              color: theme.textTheme.bodyMedium?.color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context, ThemeData theme) {
    final isAccepted = widget.request['status'] == 'Accepted';
    final isMyRequest =
        widget.request['patientId'] == FirebaseAuth.instance.currentUser?.uid;

    if (isAccepted || isMyRequest) {
      // If the request is already accepted or it is the patient's own request, show no actions.
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.all(16).copyWith(bottom: 24),
      decoration: BoxDecoration(
        color: theme.cardColor,
        border: Border(top: BorderSide(color: theme.dividerColor, width: 1.0)),
      ),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: () => Navigator.pop(context),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                side: BorderSide(color: Colors.grey.shade300),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                'Back',
                style: TextStyle(color: theme.textTheme.bodyLarge?.color),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: ElevatedButton(
              onPressed: () async {
                final donorId = FirebaseAuth.instance.currentUser!.uid;
                await FirebaseFirestore.instance
                    .collection('requests')
                    .doc(widget.request.id)
                    .update({
                      'status': 'Accepted',
                      'donorId': donorId,
                      'timestamp': FieldValue.serverTimestamp(),
                    });
                await FirebaseFirestore.instance
                    .collection('users')
                    .doc(donorId)
                    .update({'donationCount': FieldValue.increment(1)});
                if (mounted) Navigator.pop(context);
              },
              child: const Text(
                'Accept',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
