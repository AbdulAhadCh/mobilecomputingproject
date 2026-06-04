import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class RewardsScreen extends StatefulWidget {
  const RewardsScreen({super.key});

  @override
  State<RewardsScreen> createState() => _RewardsScreenState();
}

class _RewardsScreenState extends State<RewardsScreen> {
  int _donationCount = 0;
  String _rewardTier = 'Bronze';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadDonationData();
  }

  Future<void> _loadDonationData() async {
    // Ensure the loading state is set at the beginning of a fetch.
    if (!_isLoading) {
      setState(() {
        _isLoading = true;
      });
    }

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        // If user is somehow null, stop loading and exit.
        if (mounted) setState(() => _isLoading = false);
        return;
      }

      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      if (mounted) {
        if (doc.exists) {
          // If the document exists, update the state with the donation count.
          final count = doc.data()!['donationCount'] ?? 0;
          setState(() {
            _donationCount = count;
            _rewardTier = _getTierForCount(count);
          });
        } else {
          // If the document doesn't exist, default to 0 donations.
          setState(() {
            _donationCount = 0;
            _rewardTier = _getTierForCount(0);
          });
        }
      }
    } catch (e) {
      // If any error occurs, show a snackbar and stop loading.
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load rewards: ${e.toString()}')),
        );
      }
    } finally {
      // **This is the critical fix:** Always set loading to false after the try/catch block.
      // This ensures the loading indicator never gets stuck.
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  String _getTierForCount(int count) {
    if (count >= 20) return 'Platinum';
    if (count >= 10) return 'Gold';
    if (count >= 5) return 'Silver';
    return 'Bronze';
  }

  Color _getColorForTier(String tier) {
    switch (tier) {
      case 'Platinum':
        return Colors.blueGrey;
      case 'Gold':
        return Colors.amber;
      case 'Silver':
        return Colors.grey[600]!;
      default:
        return Colors.brown[400]!;
    }
  }

  IconData _getIconForTier(String tier) {
    switch (tier) {
      case 'Platinum':
        return Icons.military_tech;
      case 'Gold':
        return Icons.emoji_events;
      case 'Silver':
        return Icons.star;
      default:
        return Icons.star_border;
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _getColorForTier(_rewardTier);
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _loadDonationData,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(_getIconForTier(_rewardTier), size: 100, color: color),
                    const SizedBox(height: 20),
                    Text(
                      '$_rewardTier Donor',
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(fontWeight: FontWeight.bold, color: color),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'You have made $_donationCount donations!',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 40),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 20.0),
                      child: Text(
                        'Donate more to unlock higher tiers and more rewards.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
