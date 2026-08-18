import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/constants/app_colors.dart';
import '../../models/item_model.dart';
import '../../services/firestore_service.dart';
import '../../services/fcm_service.dart';
import '../../services/storage_service.dart';

const _categories = [
  'Bikes',
  'Cars',
  'Bicycles',
  'Electronics',
  'Tools',
  'Furniture',
  'Sports',
  'Other',
];

const _brands = [
  'Toyota',
  'Honda',
  'Yamaha',
  'Sony',
  'Samsung',
  'Apple',
  'Bosch',
  'Other',
];

class AddItemScreen extends StatefulWidget {
  const AddItemScreen({super.key});

  @override
  State<AddItemScreen> createState() => _AddItemScreenState();
}

class _AddItemScreenState extends State<AddItemScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descController = TextEditingController();
  final _priceController = TextEditingController();
  final _depositController = TextEditingController();
  final _locationController = TextEditingController();
  final _conditionController = TextEditingController();

  String? _selectedCategory;
  String? _selectedBrand;
  DateTime? _availableFrom;
  DateTime? _availableUntil;
  XFile? _pickedImage;
  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    _priceController.dispose();
    _depositController.dispose();
    _locationController.dispose();
    _conditionController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final img = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
      maxWidth: 1024,
    );
    if (img != null) setState(() => _pickedImage = img);
  }

  Future<void> _pickDate({required bool isStart}) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(
            primary: AppColors.primary,
            onPrimary: Colors.white,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() {
        if (isStart) {
          _availableFrom = picked;
        } else {
          _availableUntil = picked;
        }
      });
    }
  }

  String _formatDate(DateTime? date) {
    if (date == null) return '';
    return '${date.day.toString().padLeft(2, '0')} ${_monthName(date.month)} ${date.year}';
  }

  String _monthName(int m) {
    const months = [
      'Jan','Feb','Mar','Apr','May','Jun',
      'Jul','Aug','Sep','Oct','Nov','Dec'
    ];
    return months[m - 1];
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_pickedImage == null) {
      _showSnackBar('Please select an image for the item.', isError: true);
      return;
    }

    setState(() => _isLoading = true);

    try {
      final imageUrl =
          await StorageService.instance.uploadItemImage(_pickedImage!);
      final fcmToken = FcmService.instance.fcmToken ?? '';
      final user = FirebaseAuth.instance.currentUser;
      final item = RentalItem(
        id: '',
        name: _nameController.text.trim(),
        description: _descController.text.trim(),
        pricePerDay: double.tryParse(_priceController.text.trim()) ?? 0,
        imageUrl: imageUrl,
        available: true,
        ownerId: user?.uid ?? 'demo_user',
        ownerName: user?.displayName ?? user?.email?.split('@').first ?? 'Owner',
        ownerFcmToken: fcmToken,
        category: _selectedCategory ?? 'Other',
        createdAt: DateTime.now(),
      );

      await FirestoreService.instance.addItem(item);

      if (mounted) {
        _showSnackBar('Product listed successfully! 🎉');
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        _showSnackBar('Failed to list item: $e', isError: true);
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showSnackBar(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: isError ? AppColors.error : AppColors.success,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        automaticallyImplyLeading: false,
        title: Text(
          'Add Product',
          style: GoogleFonts.inter(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ─── Image Picker ─────────────────────────────────────────────
              _buildImagePicker(),
              const SizedBox(height: 28),

              // ─── Product Name ──────────────────────────────────────────────
              _buildLabel('Product Name'),
              const SizedBox(height: 8),
              _buildTextField(
                controller: _nameController,
                hint: 'Enter Product Name',
                validator: (v) =>
                    v == null || v.isEmpty ? 'Enter product name' : null,
              ),
              const SizedBox(height: 20),

              // ─── Category ─────────────────────────────────────────────────
              _buildLabel('Category'),
              const SizedBox(height: 8),
              _buildDropdownField(
                hint: 'Select Category',
                value: _selectedCategory,
                items: _categories,
                onChanged: (v) => setState(() => _selectedCategory = v),
              ),
              const SizedBox(height: 20),

              // ─── Brand ────────────────────────────────────────────────────
              _buildLabel('Brand'),
              const SizedBox(height: 8),
              _buildDropdownField(
                hint: 'Select Brand',
                value: _selectedBrand,
                items: _brands,
                onChanged: (v) => setState(() => _selectedBrand = v),
              ),
              const SizedBox(height: 20),

              // ─── Description ──────────────────────────────────────────────
              _buildLabel('Description'),
              const SizedBox(height: 8),
              _buildTextField(
                controller: _descController,
                hint: 'Enter Details',
                maxLines: 3,
              ),
              const SizedBox(height: 20),

              // ─── Rental Price ─────────────────────────────────────────────
              _buildLabel('Rental Price'),
              const SizedBox(height: 8),
              _buildTextField(
                controller: _priceController,
                hint: '₹ Enter amount / day',
                keyboardType: TextInputType.number,
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Enter a price';
                  final n = double.tryParse(v);
                  if (n == null || n <= 0) return 'Enter valid price';
                  return null;
                },
              ),
              const SizedBox(height: 20),

              // ─── Security Deposit ─────────────────────────────────────────
              _buildLabel('Security Deposit'),
              const SizedBox(height: 8),
              _buildTextField(
                controller: _depositController,
                hint: '₹ Enter Security Deposit',
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 20),

              // ─── Available From ───────────────────────────────────────────
              _buildLabel('Available From'),
              const SizedBox(height: 8),
              _buildDateField(
                hint: 'Select Start Date',
                value: _formatDate(_availableFrom),
                onTap: () => _pickDate(isStart: true),
              ),
              const SizedBox(height: 20),

              // ─── Available Until ──────────────────────────────────────────
              _buildLabel('Available Until'),
              const SizedBox(height: 8),
              _buildDateField(
                hint: 'Select End Date',
                value: _formatDate(_availableUntil),
                onTap: () => _pickDate(isStart: false),
              ),
              const SizedBox(height: 20),

              // ─── Pickup Location City ─────────────────────────────────────
              _buildLabel('Pickup Location City'),
              const SizedBox(height: 8),
              _buildTextField(
                controller: _locationController,
                hint: 'Enter pickup city',
                suffixIcon: const Icon(
                  Icons.location_on_outlined,
                  color: AppColors.textHint,
                  size: 20,
                ),
              ),
              const SizedBox(height: 20),

              // ─── Condition ────────────────────────────────────────────────
              _buildLabel('Condition'),
              const SizedBox(height: 8),
              _buildTextField(
                controller: _conditionController,
                hint: 'Enter Condition',
              ),
              const SizedBox(height: 32),

              // ─── Save Button ──────────────────────────────────────────────
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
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
                          'Save',
                          style: GoogleFonts.inter(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
              ),
              SizedBox(
                  height: MediaQuery.of(context).padding.bottom + 16),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Helpers ──────────────────────────────────────────────────────────────

  Widget _buildImagePicker() {
    return GestureDetector(
      onTap: _pickImage,
      child: Container(
        height: 160,
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: const Color(0xFFCBCBCB),
            width: 1.5,
            style: BorderStyle.solid,
          ),
        ),
        child: _pickedImage != null
            ? ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: kIsWeb
                    ? Image.network(_pickedImage!.path, fit: BoxFit.cover)
                    : Image.file(File(_pickedImage!.path), fit: BoxFit.cover),
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Custom dashed-border icon using Stack
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: AppColors.textSecondary,
                        width: 1.5,
                      ),
                    ),
                    child: const Icon(
                      Icons.add_photo_alternate_outlined,
                      size: 26,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Upload your image here',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '500 MB max image size',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: AppColors.textHint,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: GoogleFonts.inter(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    int maxLines = 1,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
    Widget? suffixIcon,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      validator: validator,
      style: GoogleFonts.inter(fontSize: 14, color: AppColors.textPrimary),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.inter(
          fontSize: 14,
          color: AppColors.textHint,
        ),
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: Colors.white,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide:
              const BorderSide(color: AppColors.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide:
              const BorderSide(color: AppColors.error, width: 1.5),
        ),
      ),
    );
  }

  Widget _buildDropdownField({
    required String hint,
    required String? value,
    required List<String> items,
    required void Function(String?) onChanged,
  }) {
    return Container(
      height: 50,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE0E0E0)),
      ),
      child: DropdownButtonFormField<String>(
        initialValue: value,
        hint: Text(
          hint,
          style: GoogleFonts.inter(
            fontSize: 14,
            color: AppColors.textHint,
          ),
        ),
        icon: const Icon(
          Icons.arrow_forward_ios_rounded,
          size: 14,
          color: AppColors.textSecondary,
        ),
        isExpanded: true,
        decoration: const InputDecoration(
          contentPadding:
              EdgeInsets.symmetric(horizontal: 16, vertical: 0),
          border: InputBorder.none,
        ),
        style: GoogleFonts.inter(
          fontSize: 14,
          color: AppColors.textPrimary,
        ),
        onChanged: onChanged,
        items: items
            .map((e) => DropdownMenuItem(value: e, child: Text(e)))
            .toList(),
      ),
    );
  }

  Widget _buildDateField({
    required String hint,
    required String value,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 50,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFE0E0E0)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              value.isEmpty ? hint : value,
              style: GoogleFonts.inter(
                fontSize: 14,
                color:
                    value.isEmpty ? AppColors.textHint : AppColors.textPrimary,
              ),
            ),
            const Icon(
              Icons.calendar_today_outlined,
              size: 18,
              color: AppColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}
