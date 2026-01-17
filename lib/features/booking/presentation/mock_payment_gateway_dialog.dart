
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

class MockPaymentGatewayDialog extends StatefulWidget {
  final double amount;
  final int paymentMethodIndex; // 0: Card, 1: UPI, 2: Netbanking
  final VoidCallback onSuccess;

  const MockPaymentGatewayDialog({
    super.key, 
    required this.amount, 
    required this.paymentMethodIndex,
    required this.onSuccess
  });

  @override
  State<MockPaymentGatewayDialog> createState() => _MockPaymentGatewayDialogState();
}

class _MockPaymentGatewayDialogState extends State<MockPaymentGatewayDialog> {
  int _state = 0; // 0: Input Details, 1: Processing, 2: Bank Page, 3: Success
  
  // REPLACE THIS WITH YOUR REAL UPI ID FOR ACTUAL PAYMENTS
  final String merchantUpiId = 'RENTALAPP.898989@okicici'; 

  @override
  void initState() {
    super.initState();
    // Manual confirmation for all methods now, to ensure user has time to pay
  }

  // Controllers
  final _cardNumberController = TextEditingController();
  final _expiryController = TextEditingController();
  final _cvvController = TextEditingController();
  final _upiController = TextEditingController();
  final _utrController = TextEditingController();

  @override
  void dispose() {
    _cardNumberController.dispose();
    _expiryController.dispose();
    _cvvController.dispose();
    _upiController.dispose();
    _utrController.dispose();
    super.dispose();
  }

  Future<void> _submitDetails() async {
    // Basic Validation
    if (widget.paymentMethodIndex == 0) { // Card
       if (_cardNumberController.text.isEmpty || _expiryController.text.isEmpty || _cvvController.text.isEmpty) {
         return; // Shake error in real app
       }
    }
    
    setState(() => _state = 1); // Processing
    
    // Simulate redirection
    await Future.delayed(const Duration(seconds: 2));
    if (!mounted) return;
    
    if (widget.paymentMethodIndex == 1) { 
      // UPI often goes straight to success or app switch, but let's simulate success for now
      // OR show a "Check your Phone" screen.
      _completePayment();
    } else {
      // Card/Netbanking goes to Bank Page
      setState(() => _state = 2);
    }
  }

  Future<void> _submitUTR() async {
    if (_utrController.text.isEmpty || _utrController.text.length < 4) {
      // Basic validation
      return;
    }
    
    setState(() => _state = 1); // Processing
    
    // Simulate Verification with Bank
    await Future.delayed(const Duration(seconds: 3));
    if (!mounted) return;
    
    _completePayment();
  }

  Future<void> _completePayment() async {
    setState(() => _state = 3); // Success
    
    // Auto close after success
    await Future.delayed(const Duration(seconds: 2));
    if (!mounted) return;
    Navigator.pop(context);
    widget.onSuccess();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      insetPadding: const EdgeInsets.all(16),
      child: SizedBox(
        height: 650,
        width: 400,
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: const BoxDecoration(
                color: Color(0xFF2C3E50),
                borderRadius: BorderRadius.vertical(top: Radius.circular(8)),
              ),
              child: Row(
                children: [
                   const Icon(Icons.lock_outline, color: Colors.white, size: 18),
                   const SizedBox(width: 8),
                   const Text('Secure Payment', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                   const Spacer(),
                   Text('₹${widget.amount.toStringAsFixed(0)}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                   const SizedBox(width: 12),
                   IconButton(
                     icon: const Icon(Icons.close, color: Colors.white70, size: 20),
                     onPressed: () => Navigator.pop(context),
                     padding: EdgeInsets.zero,
                     constraints: const BoxConstraints(),
                     tooltip: 'Close',
                   ),
                ],
              ),
            ),
            
             Expanded(
               child: SingleChildScrollView(
                 child: _buildBody(),
               ),
             ),
           ],
         ),
       ),
     );
   }

  Widget _buildBody() {
    switch (_state) {
      case 0:
        return _buildInputPage();
      case 1:
        return Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(color: Color(0xFF2C3E50)),
              const SizedBox(height: 16),
              Text(
                widget.paymentMethodIndex == 0 ? 'Contacting Bank...' : 'Verifying leads...', 
                style: const TextStyle(color: Colors.grey)
              ),
            ],
          ),
        );
      case 2:
        return _buildBankPage();
      case 3:
        return Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.check_circle, size: 60, color: Colors.green).animate().scale(),
              const SizedBox(height: 16),
              const Text('Payment Successful!', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            ],
          ),
        );
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildInputPage() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                widget.paymentMethodIndex == 0 ? Icons.credit_card : 
                widget.paymentMethodIndex == 1 ? Icons.alternate_email :
                widget.paymentMethodIndex == 2 ? Icons.qr_code_2 : Icons.account_balance,
                color: const Color(0xFF2C3E50)
              ),
              const SizedBox(width: 12),
              Text(
                widget.paymentMethodIndex == 0 ? 'Enter Card Details' :
                widget.paymentMethodIndex == 1 ? 'Enter UPI ID' : 
                widget.paymentMethodIndex == 2 ? 'Scan QR Code' : 'Login to Netbanking',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)
              ),
            ],
          ),
          const Divider(height: 32),
          
          if (widget.paymentMethodIndex == 0) ...[
            TextField(
              controller: _cardNumberController,
              decoration: const InputDecoration(
                labelText: 'Card Number',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _expiryController,
                    decoration: const InputDecoration(
                      labelText: 'Expiry (MM/YY)',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: TextField(
                    controller: _cvvController,
                    decoration: const InputDecoration(
                      labelText: 'CVV',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    obscureText: true,
                    keyboardType: TextInputType.number,
                  ),
                ),
              ],
            ),
          ] else if (widget.paymentMethodIndex == 1) ...[
            TextField(
              controller: _upiController,
              decoration: const InputDecoration(
                labelText: 'UPI ID (e.g. name@upi)',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ] else if (widget.paymentMethodIndex == 2) ...[
            Center(
              child: Column(
                children: [
                   Container(
                     padding: const EdgeInsets.all(16),
                     decoration: BoxDecoration(
                       color: Colors.white,
                       borderRadius: BorderRadius.circular(12),
                       border: Border.all(color: Colors.grey.shade300),
                       boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10)]
                     ),
                     child: Image.network(
                       'https://api.qrserver.com/v1/create-qr-code/?size=200x200&data=upi://pay?pa=$merchantUpiId&pn=RentalApp&am=${widget.amount}&cu=INR',
                       height: 180,
                       width: 180,
                       loadingBuilder: (context, child, loadingProgress) {
                         if (loadingProgress == null) return child;
                         return const SizedBox(height: 180, width: 180, child: Center(child: CircularProgressIndicator()));
                       },
                     ),
                   ),
                   const SizedBox(height: 16),
                   const Text('Scan with any UPI App', style: TextStyle(fontWeight: FontWeight.bold)),
                   const SizedBox(height: 8),
                   const SizedBox(height: 16),
                   const Text('Scan with any UPI App', style: TextStyle(fontWeight: FontWeight.bold)),
                   const SizedBox(height: 8),
                   const Text('Google Pay, PhonePe, Paytm, etc.', style: TextStyle(color: Colors.grey, fontSize: 12)),
                   const SizedBox(height: 24),
                   TextField(
                     controller: _utrController,
                     decoration: InputDecoration(
                       labelText: 'Enter Transaction ID (UTR)',
                       hintText: 'e.g. 123456789012',
                       border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                       contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                       isDense: true,
                     ),
                     keyboardType: TextInputType.number,
                   ),
                ],
              ),
            ),
          ] else ...[
             const Text('You will be redirected to your bank website to login.', style: TextStyle(color: Colors.grey)),
          ],
          
          const Spacer(),
          
          if (widget.paymentMethodIndex == 2)
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _submitUTR,
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF004B8D)),
                child: const Text('VERIFY PAYMENT', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            )
          else
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _submitDetails,
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF2C3E50)),
                child: const Text('PAY SECURELY', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ),
        ],
      ).animate().fadeIn(),
    );
  }

  Widget _buildBankPage() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.lock, size: 16, color: Colors.green),
              SizedBox(width: 8),
              Text('HDFC Bank Secure Pay', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ],
          ),
          const Divider(height: 32),
          
          const Text('Merchant: Rental App Inc.', style: TextStyle(fontSize: 12, color: Colors.grey)),
          const SizedBox(height: 4),
          const Text('Transaction ID: TXN_83921029', style: TextStyle(fontSize: 12, color: Colors.grey)),
          const SizedBox(height: 24),
          
          const Text('Enter One Time Password (OTP)', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          const TextField(
            decoration: InputDecoration(
              hintText: '123456',
              border: OutlineInputBorder(),
              isDense: true,
            ),
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: 8),
          const Text('OTP sent to your mobile ending in **89', style: TextStyle(fontSize: 11, color: Colors.grey)),
          
          const Spacer(),
          
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: _completePayment,
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF004B8D)),
              child: const Text('SUBMIT', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ),
          const SizedBox(height: 12),
          Center(
            child: TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel Transaction', style: TextStyle(color: Colors.grey, fontSize: 12)),
            ),
          )
        ],
      ).animate().fadeIn(),
    );
  }
}
