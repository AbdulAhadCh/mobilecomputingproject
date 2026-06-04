import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class RequestsScreen extends StatelessWidget {
  const RequestsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const Center(child: Text('Please log in to see your requests.'));
    }

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('requests')
          .where('patientId', isEqualTo: user.uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(
            child: Text('You have not created any donation requests yet.'),
          );
        }

        final requests = snapshot.data!.docs;

        return ListView.builder(
          padding: const EdgeInsets.all(16.0),
          itemCount: requests.length,
          itemBuilder: (context, index) {
            final request = requests[index];
            final data = request.data() as Map<String, dynamic>;

            final String status = data['status'];
            final String? donorId = data['donorId'];

            return Card(
              elevation: 4,
              margin: const EdgeInsets.symmetric(vertical: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Blood Group: ${data['bloodGroup']}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text('Hospital: ${data['hospital']}'),
                    const SizedBox(height: 8),
                    Text('Urgency: ${data['urgency']}'),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Text('Status: '),
                        Chip(
                          label: Text(
                            status,
                            style: const TextStyle(color: Colors.white),
                          ),
                          backgroundColor: status == 'Pending'
                              ? Colors.orange
                              : status == 'Accepted'
                              ? Colors.green
                              : Colors.grey,
                        ),
                      ],
                    ),
                    if (status == 'Accepted' && donorId != null) ...[
                      const SizedBox(height: 8),
                      FutureBuilder<DocumentSnapshot>(
                        future: FirebaseFirestore.instance
                            .collection('users')
                            .doc(donorId)
                            .get(),
                        builder: (context, donorSnapshot) {
                          if (donorSnapshot.connectionState ==
                              ConnectionState.waiting) {
                            return const Text('Loading donor info...');
                          }
                          if (donorSnapshot.hasData &&
                              donorSnapshot.data!.exists) {
                            final donorData =
                                donorSnapshot.data!.data()
                                    as Map<String, dynamic>;
                            return Text(
                              'Accepted by: ${donorData['fullName']}',
                            );
                          }
                          return const Text('Accepted by: An unknown donor');
                        },
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
