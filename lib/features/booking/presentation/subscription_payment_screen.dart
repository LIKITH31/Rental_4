import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/providers/items_provider.dart';
import 'mock_payment_gateway_dialog.dart';

class SubscriptionPaymentScreen extends ConsumerStatefulWidget {
  final String tierId;
  final String tierName;
  final double amount;
  final String billingCycle;

  const SubscriptionPaymentScreen({
    super.key,
    required this.tierId,
    required this.tierName,
    required this.amount,
    required this.billingCycle,
  });

  @override
  ConsumerState<SubscriptionPaymentScreen> createState() => _SubscriptionPaymentScreenState();
}

class _SubscriptionPaymentScreenState extends ConsumerState<SubscriptionPaymentScreen> {
  bool _isProcessing = false;
  int _selectedMethod = 0;

  // Form Controllers
  final TextEditingController _cardNumberController = TextEditingController();
  final TextEditingController _expiryController = TextEditingController();
  final TextEditingController _cvvController = TextEditingController();
  final TextEditingController _upiController = TextEditingController();

  Future<void> _processPayment() async {
    // Basic Validation
    if (_selectedMethod == 0) { // Card
      if (_cardNumberController.text.isEmpty || _expiryController.text.isEmpty || _cvvController.text.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please fill all card details')));
        return;
      }
    } else if (_selectedMethod == 1) { // UPI
      if (_upiController.text.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please enter UPI ID')));
        return;
      }
    }

    setState(() => _isProcessing = true);

    // Simulate Network Delay
    await Future.delayed(const Duration(seconds: 2));

    try {
      final user = ref.read(currentUserProvider);
      if (user == null) return;

      final duration = widget.billingCycle == 'yearly' ? const Duration(days: 365) : const Duration(days: 30);
      final expiryDate = DateTime.now().add(duration);

      // Update Subscription (Uses new 'subscriptions' collection path via service)
      await ref.read(firestoreServiceProvider).updateSubscription(
        user.uid, 
        widget.tierId, 
        expiryDate
      );

      if (mounted) {
        // Navigate to Success
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (context) => const SubscriptionSuccessScreen()),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  void dispose() {
    _cardNumberController.dispose();
    _expiryController.dispose();
    _cvvController.dispose();
    _upiController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Subscription Payment')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Order Summary
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Plan', style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.w600)),
                      Text('${widget.tierName} (${widget.billingCycle})', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black)),
                    ],
                  ),
                  const Divider(height: 24, thickness: 1),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Total Payable', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
                      Text(
                        '₹${widget.amount.toStringAsFixed(0)}', 
                        style: const TextStyle(
                          fontWeight: FontWeight.bold, 
                          fontSize: 20,
                          color: Color(0xFF781C2E), 
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),

            const Text('Payment Method', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            const SizedBox(height: 16),
            
            _buildMethodTile(0, 'Credit / Debit Card', Icons.credit_card),
            _buildMethodTile(1, 'UPI (Google Pay / PhonePe)', Icons.qr_code_scanner),
            _buildMethodTile(2, 'Scan QR Code', Icons.qr_code_2),
            _buildMethodTile(3, 'Netbanking', Icons.account_balance),
            _buildMethodTile(4, 'Wallets', Icons.account_balance_wallet),

            const SizedBox(height: 48),

            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                onPressed: _isProcessing ? null : _openPaymentGateway,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF781C2E),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: _isProcessing 
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text('PROCEED TO PAY', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMethodTile(int index, String title, IconData icon) {
    // Selection logic remains for 'preference', but actual entry happens in gateway
    final isSelected = _selectedMethod == index;
    return GestureDetector(
      onTap: () => setState(() => _selectedMethod = index),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          border: Border.all(color: isSelected ? const Color(0xFF781C2E) : Colors.grey[300]!, width: isSelected ? 2 : 1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(icon, color: isSelected ? const Color(0xFF781C2E) : Colors.grey),
            const SizedBox(width: 16),
            Text(title, style: TextStyle(fontWeight: isSelected ? FontWeight.bold : FontWeight.normal)),
            const Spacer(),
            if (isSelected) const Icon(Icons.check_circle, color: Color(0xFF781C2E)),
          ],
        ),
      ),
    );
  }

  void _openPaymentGateway() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => MockPaymentGatewayDialog(
        amount: widget.amount, 
        paymentMethodIndex: _selectedMethod,
        onSuccess: _processPayment,
      ),
    );
  }
}

class SubscriptionSuccessScreen extends StatelessWidget {
  const SubscriptionSuccessScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.check_circle, color: Colors.green, size: 100)
                .animate().scale(curve: Curves.elasticOut, duration: 800.ms),
            const SizedBox(height: 24),
            const Text('Subscription Active!', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            const Text('Thank you for upgrading.', style: TextStyle(color: Colors.grey)),
            const SizedBox(height: 48),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Back to Home'),
            ),
          ],
        ),
      ),
    );
  }
}
