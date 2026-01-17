import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:uuid/uuid.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/models/item_model.dart';
import '../../../../core/models/order_model.dart';
import '../../../booking/presentation/booking_screen.dart';
import '../../../booking/presentation/payment_screen.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/models/review_model.dart';
import '../../../../core/services/firestore_service.dart';


class ItemDetailsScreen extends StatelessWidget {
  final ItemModel item;

  const ItemDetailsScreen({super.key, required this.item});

  void _handleAction(BuildContext context) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please login to continue')),
      );
      return;
    }

    // Always Rent Flow
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => BookingScreen(item: item),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currency = '₹';
    // Prioritize Rental Price display since we are forcing Rent Now
    final price = '$currency${item.rentalPricePerDay} / day';

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar.large(
            expandedHeight: 300,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              title: Text(item.title),
              background: Container(
                color: Colors.grey.shade900,
                child: item.images.isNotEmpty 
                  ? Image.network(
                      item.images.first, 
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const Center(child: Icon(Icons.image, size: 100, color: Colors.white54)),
                    )
                  : const Center(
                      child: Icon(Icons.image, size: 100, color: Colors.white54),
                    ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Theme.of(context).primaryColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          item.category,
                          style: TextStyle(
                            color: Theme.of(context).primaryColor,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        price,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: Colors.green,
                        ),
                      ),
                    ],
                  ).animate().fadeIn().slideX(),
                  const SizedBox(height: 24),
                  Text(
                    'Description',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    item.description,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 24),
                  // Always show rental rates since we are renting
                  _buildDetailRow(context, 'Security Deposit', '$currency${item.securityDeposit ?? 0}'),
                  const SizedBox(height: 12),
                  _buildDetailRow(context, 'Weekly Rate', item.rentalPricePerWeek != null ? '$currency${item.rentalPricePerWeek}' : '-'),
                  const SizedBox(height: 12),
                  _buildDetailRow(context, 'Monthly Rate', item.rentalPricePerMonth != null ? '$currency${item.rentalPricePerMonth}' : '-'),
                  const SizedBox(height: 12),
                  if (item.originalPrice != null) ...[
                    _buildDetailRow(context, 'Original Price (MRP)', '$currency${item.originalPrice}'),
                    const SizedBox(height: 12),
                  ],
                  if (item.dimensions != null) ...[
                    _buildDetailRow(context, 'Dimensions / Specs', item.dimensions!),
                    const SizedBox(height: 12),
                  ],
                  const SizedBox(height: 24),
                  
                  const SizedBox(height: 24),
                  
                  const Divider(),
                  const SizedBox(height: 16),
                  
                  // Owner Profile
                  Row(
                    children: [
                      const CircleAvatar(child: Icon(Icons.store)),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Rented by ${item.ownerName}',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          Row(
                            children: [
                              Text(
                                'Verified Seller',
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.grey),
                              ),
                              const SizedBox(width: 8),
                              const Icon(Icons.star, size: 14, color: Colors.amber),
                              Text(
                                ' ${item.averageRating > 0 ? item.averageRating.toStringAsFixed(1) : "New"} (${item.reviewCount})',
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),

                  // Reviews disabled due to DB rules
                  const SizedBox.shrink(),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: ElevatedButton(
            onPressed: () => _handleAction(context),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              backgroundColor: const Color(0xFF781C2E), // Primary Color
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text(
              'RENT NOW',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(BuildContext context, String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: Colors.grey)),
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _buildReviewsList(BuildContext context) {
    // We need Consumer/Provider to access FirestoreService if using Riverpod, 
    // or just use generic Firestore instance if simpler. 
    // Assuming we can access FirestoreService or create a stream.
    // For now, let's assume we can get it from context via Riverpod if converted to ConsumerWidget,
    // or just direct instance if we passed it.
    // However, usually we use Consumer. Let's convert this widget to ConsumerWidget?
    // Or simpler: use a FutureBuilder with a new instance for now (not best practice but works for quick add),
    // OR BETTER: Use the Riverpod Consumer inside the build method.
    
    // Actually, let's use a StreamBuilder with a directly created service or similar.
    // To match the existing style, I should probably access the provider.
    // But since this is a StatelessWidget, getting ref is hard without conversion.
    // Let's rely on `Consumer` wrapper.
    
    return StreamBuilder<List<ReviewModel>>(
      // Ideally we get this stream from a provider. 
      // Since I can't easily change the class to ConsumerWidget in one Replace call safely without breaking imports,
      // I'll use a hack or assume FirebaseAuth instance.
      // Better: Convert `ItemDetailsScreen` to `ConsumerWidget` in separate step? 
      // No, let's just use `Consumer` widget here.
      stream: FirebaseAuth.instance.currentUser != null 
          ? FirebaseFirestore.instance
              .collection('reviews')
              .where('targetId', isEqualTo: item.id)
              .orderBy('createdAt', descending: true)
              .snapshots()
              .map((snap) => snap.docs.map((doc) => ReviewModel.fromFirestore(doc)).toList())
          : const Stream.empty(),
      builder: (context, snapshot) {
        if (snapshot.hasError) return Text('Error loading reviews: ${snapshot.error}');
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        
        final reviews = snapshot.data ?? [];
        if (reviews.isEmpty) return const Text('No reviews yet. Be the first to rent and review!', style: TextStyle(color: Colors.grey));

        return ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: reviews.length > 3 ? 3 : reviews.length, // Show max 3
          separatorBuilder: (_, __) => const SizedBox(height: 16),
          itemBuilder: (context, index) {
            final review = reviews[index];
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: Colors.grey.shade200,
                  backgroundImage: review.reviewerImage != null ? NetworkImage(review.reviewerImage!) : null,
                  child: review.reviewerImage == null ? Text(review.reviewerName[0].toUpperCase()) : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(review.reviewerName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                          const Spacer(),
                          Text(DateFormat.yMMMd().format(review.createdAt), style: const TextStyle(fontSize: 10, color: Colors.grey)),
                        ],
                      ),
                      Row(
                        children: List.generate(5, (starIndex) {
                          return Icon(
                            starIndex < review.rating ? Icons.star : Icons.star_border,
                            size: 12,
                            color: Colors.amber,
                          );
                        }),
                      ),
                      const SizedBox(height: 4),
                      if (review.comment.isNotEmpty)
                        Text(review.comment, style: const TextStyle(fontSize: 13)),
                    ],
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
