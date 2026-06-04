import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'create_listing_screen.dart';

class MarketplaceScreen extends StatefulWidget {
  const MarketplaceScreen({super.key});

  @override
  State<MarketplaceScreen> createState() => _MarketplaceScreenState();
}

class _MarketplaceScreenState extends State<MarketplaceScreen> {
  String? _userRole;

  @override
  void initState() {
    super.initState();
    _fetchUserRole();
  }

  Future<void> _fetchUserRole() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();
    if (mounted) {
      setState(() {
        _userRole = doc.data()?['role'];
      });
    }
  }

  Future<void> _buyItem(
    BuildContext context,
    QueryDocumentSnapshot listing,
  ) async {
    // Show a loading indicator to prevent multiple clicks
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    try {
      // 1. Update the item status to 'sold' in the database
      await FirebaseFirestore.instance
          .collection('marketplace')
          .doc(listing.id)
          .update({'status': 'sold'});

      // Pop the loading indicator
      if (mounted) Navigator.pop(context);

      // 2. Fetch seller details for the receipt
      final sellerId = listing['sellerId'];
      final sellerDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(sellerId)
          .get();

      // 3. Show the enhanced receipt
      if (mounted) {
        _showReceiptDialog(context, listing, sellerDoc.data());
      }
    } catch (e) {
      // Pop the loading indicator on error
      if (mounted) Navigator.pop(context);

      // Show an error message if the purchase fails.
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Purchase failed: Insufficient permissions. Please check security rules.',
            ),
          ),
        );
      }
    }
  }

  void _showReceiptDialog(
    BuildContext context,
    QueryDocumentSnapshot listing,
    Map<String, dynamic>? sellerData,
  ) {
    final price = listing['price'] as num;
    final bloodGroup = listing['bloodGroup'] as String;
    final sellerName = sellerData?['fullName'] ?? 'N/A';
    final sellerEmail = sellerData?['email'] ?? 'N/A';

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Purchase Successful!'),
          content: SingleChildScrollView(
            child: ListBody(
              children: <Widget>[
                const Text(
                  'Thank you for your purchase. Here is your receipt:',
                ),
                const Divider(height: 24),
                Text('Item: $bloodGroup Blood'),
                Text(
                  'Price: \$${price.toStringAsFixed(2)}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const Divider(height: 24),
                const Text(
                  'Seller Information:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                Text('Name: $sellerName'),
                Text('Email: $sellerEmail'),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              child: const Text('Close'),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      floatingActionButton: _userRole == 'donor'
          ? FloatingActionButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CreateListingScreen()),
              ),
              child: const Icon(Icons.add),
            )
          : null,
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('marketplace')
            .orderBy('postedAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Text(
                'Marketplace is empty.',
                style: TextStyle(color: Colors.grey),
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(8.0),
            itemCount: snapshot.data!.docs.length,
            itemBuilder: (context, index) {
              final listing = snapshot.data!.docs[index];
              final data = listing.data() as Map<String, dynamic>;
              final price = data['price'] as num;
              final sellerName = data['sellerName'] ?? 'Seller';
              final status = data['status'] ?? 'available';
              final isSold = status == 'sold';

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  leading: CircleAvatar(
                    backgroundColor: isSold
                        ? Colors.grey.shade200
                        : theme.primaryColor.withOpacity(0.1),
                    child: Text(
                      data['bloodGroup'] as String,
                      style: TextStyle(
                        color: isSold
                            ? Colors.grey.shade500
                            : theme.primaryColor,
                        fontWeight: FontWeight.bold,
                        decoration: isSold ? TextDecoration.lineThrough : null,
                      ),
                    ),
                  ),
                  title: Text(
                    'Sold by: $sellerName',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    'Price: \$${price.toStringAsFixed(2)}',
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                  trailing: _userRole == 'patient'
                      ? (isSold
                            ? Chip(
                                label: const Text('Sold'),
                                backgroundColor: Colors.grey.shade300,
                              ) // <-- FIX: Removed const
                            : ElevatedButton(
                                onPressed: () => _buyItem(context, listing),
                                style: ElevatedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 8,
                                  ),
                                ),
                                child: const Text('Buy Now'),
                              ))
                      : null,
                ),
              );
            },
          );
        },
      ),
    );
  }
}
