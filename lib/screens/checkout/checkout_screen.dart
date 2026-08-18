import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/constants/app_colors.dart';
import '../../models/item_model.dart';
import '../../models/booking_model.dart';
import '../../services/auth_service.dart';
import '../../services/firestore_service.dart';
import '../../services/fcm_service.dart';

class CheckoutScreen extends StatefulWidget {
  final RentalItem item;
  final DateTime pickupDate;
  final DateTime returnDate;
  final double totalAmount;
  final double rentalCharge;
  final int days;

  const CheckoutScreen({
    super.key,
    required this.item,
    required this.pickupDate,
    required this.returnDate,
    required this.totalAmount,
    required this.rentalCharge,
    required this.days,
  });

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  String _selectedPayment = 'PhonePe';
  bool _isLoading = false;

  final _serviceFee = 100.0;
  final _securityDeposit = 5000.0;

  String _formatShort(DateTime d) {
    final months = [
      'Jan','Feb','Mar','Apr','May','Jun',
      'Jul','Aug','Sep','Oct','Nov','Dec'
    ];
    return '${d.day} ${months[d.month - 1]}';
  }

  Future<void> _onPay() async {
    setState(() => _isLoading = true);
    try {
      final user = AuthService.instance.currentUser;
      final renterName = user?.displayName ?? user?.email?.split('@').first ?? 'Renter';
      final renterId = user?.uid ?? 'demo_renter';

      final booking = Booking(
        id: '',
        itemId: widget.item.id,
        itemName: widget.item.name,
        renterId: renterId,
        renterName: renterName,
        startDate: widget.pickupDate,
        endDate: widget.returnDate,
        totalPrice: widget.totalAmount,
        createdAt: DateTime.now(),
      );

      final result = await FirestoreService.instance.createBooking(booking);
      if (!result.isSuccess) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(result.errorMessage ?? 'Failed to create booking'),
              backgroundColor: AppColors.error,
            ),
          );
        }
        return;
      }

      final bookingId = result.bookingId ?? widget.item.id;
      debugPrint('[CHECKOUT WORKFLOW] Booking created successfully (ID: $bookingId). Triggering notification workflow...');

      // Create booking notification document in booking_notifications collection
      await FcmService.instance.createBookingNotification(
        ownerId: widget.item.ownerId,
        renterName: renterName,
        itemName: widget.item.name,
        bookingId: bookingId,
      );

      if (mounted) {
        context.go('/booking-confirmed');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Payment failed: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: AppColors.textPrimary,
            size: 20,
          ),
          onPressed: () => context.pop(),
        ),
        title: Text(
          'Checkout',
          style: GoogleFonts.inter(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 120),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Pickup Location ──────────────────────────────────────────────
            _sectionTitle('Pickup Location'),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE0E0E0)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Aarav Sharma, 221B Residency Road,\nVellore, 560001',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                        height: 1.5,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.edit_outlined,
                    size: 18,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // ── Rental Summary ───────────────────────────────────────────────
            _sectionTitle('Rental Summary'),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE0E0E0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.item.name,
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _summaryRow(
                    Icons.calendar_month_outlined,
                    '${_formatShort(widget.pickupDate)} - ${_formatShort(widget.returnDate)}',
                  ),
                  const SizedBox(height: 6),
                  _summaryRow(
                    Icons.access_time_outlined,
                    '${widget.days} Days',
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '₹${widget.item.pricePerDay.toStringAsFixed(0)}/day',
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // ── Payment Method ───────────────────────────────────────────────
            _sectionTitle('Payment Method'),
            const SizedBox(height: 10),
            _buildPaymentOption('PhonePe', _phonepeIcon()),
            _buildPaymentOption('Google Pay', _gpayIcon()),
            _buildPaymentOption('Apply Pay', _applePayIcon()),
            _buildPaymentOption('Cash on delivery', null),
            const SizedBox(height: 24),

            // ── Payment Details ──────────────────────────────────────────────
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFF8F9FB),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Payment Details',
                    style: GoogleFonts.inter(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  _detailRow('Rental Charge',
                      '₹${widget.rentalCharge.toStringAsFixed(0)}'),
                  const SizedBox(height: 8),
                  _detailRow('Service Fee',
                      '₹${_serviceFee.toStringAsFixed(0)}'),
                  const SizedBox(height: 8),
                  _detailRow('Security Deposit',
                      '₹${_securityDeposit.toStringAsFixed(0)}'),
                  const SizedBox(height: 12),
                  const Divider(color: Color(0xFFE0E0E0)),
                  const SizedBox(height: 12),
                  _detailRow(
                    'Total Amount',
                    '₹${widget.totalAmount.toStringAsFixed(0)}',
                    isBold: true,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),

      // ── Pay Button ─────────────────────────────────────────────────────────
      bottomNavigationBar: Container(
        padding: EdgeInsets.fromLTRB(
          20, 12, 20, MediaQuery.of(context).padding.bottom + 12,
        ),
        color: Colors.white,
        child: ElevatedButton(
          onPressed: _isLoading ? null : _onPay,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            minimumSize: const Size.fromHeight(52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(28),
            ),
            elevation: 0,
          ),
          child: _isLoading
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : Text(
                  'Pay ₹${widget.totalAmount.toStringAsFixed(0)}',
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: GoogleFonts.inter(
        fontSize: 17,
        fontWeight: FontWeight.w700,
        color: AppColors.textPrimary,
      ),
    );
  }

  Widget _summaryRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 15, color: AppColors.textSecondary),
        const SizedBox(width: 6),
        Text(
          text,
          style: GoogleFonts.inter(
            fontSize: 13,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildPaymentOption(String name, Widget? icon) {
    final selected = _selectedPayment == name;
    return GestureDetector(
      onTap: () => setState(() => _selectedPayment = name),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? AppColors.primary : const Color(0xFFBBBBBB),
                  width: 2,
                ),
              ),
              child: selected
                  ? Center(
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: const BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                        ),
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                name,
                style: GoogleFonts.inter(
                  fontSize: 15,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            if (icon != null) icon,
          ],
        ),
      ),
    );
  }

  Widget _detailRow(String label, String value, {bool isBold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: isBold ? FontWeight.w700 : FontWeight.w400,
            color: AppColors.textPrimary,
          ),
        ),
        Text(
          value,
          style: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: isBold ? FontWeight.w700 : FontWeight.w500,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }

  Widget _phonepeIcon() {
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: const Color(0xFF6739B7),
        borderRadius: BorderRadius.circular(6),
      ),
      child: const Center(
        child: Text(
          'P',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
      ),
    );
  }

  Widget _gpayIcon() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: const BoxDecoration(
            color: Colors.blue,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 2),
        Container(
          width: 10,
          height: 10,
          decoration: const BoxDecoration(
            color: Colors.red,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 2),
        Container(
          width: 10,
          height: 10,
          decoration: const BoxDecoration(
            color: Colors.yellow,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 2),
        Container(
          width: 10,
          height: 10,
          decoration: const BoxDecoration(
            color: Colors.green,
            shape: BoxShape.circle,
          ),
        ),
      ],
    );
  }

  Widget _applePayIcon() {
    return const Icon(Icons.apple, size: 26, color: Colors.black);
  }
}
