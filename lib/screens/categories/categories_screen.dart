import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/constants/app_colors.dart';

class CategoriesScreen extends StatelessWidget {
  const CategoriesScreen({super.key});

  static final List<Map<String, dynamic>> _sections = [
    {
      'title': 'Vehicles',
      'items': [
        {'name': 'Bike', 'image': 'assets/images/bike.png', 'icon': Icons.two_wheeler_rounded},
        {'name': 'Car', 'image': 'assets/images/car.png', 'icon': Icons.directions_car_rounded},
        {'name': 'Bicycle', 'image': 'assets/images/bicycle.png', 'icon': Icons.pedal_bike_rounded},
      ]
    },
    {
      'title': 'Electronics & Gadgets',
      'items': [
        {'name': 'Laptop', 'image': 'assets/images/camera.png', 'icon': Icons.laptop_chromebook_rounded},
        {'name': 'Alarms', 'image': 'assets/images/camera.png', 'icon': Icons.security_rounded},
        {'name': 'DoorBell', 'image': 'assets/images/camera.png', 'icon': Icons.doorbell_rounded},
      ]
    },
    {
      'title': 'Home Appliances',
      'items': [
        {'name': 'Refrigerator', 'image': 'assets/images/camera.png', 'icon': Icons.kitchen_rounded},
        {'name': 'Washing Mac...', 'image': 'assets/images/camera.png', 'icon': Icons.local_laundry_service_rounded},
        {'name': 'Coffeemaker', 'image': 'assets/images/camera.png', 'icon': Icons.coffee_maker_rounded},
      ]
    },
    {
      'title': 'Sports Equipment',
      'items': [
        {'name': 'Bicycle', 'image': 'assets/images/bicycle.png', 'icon': Icons.sports_tennis_rounded},
        {'name': 'Fitness Gear', 'image': 'assets/images/bike.png', 'icon': Icons.fitness_center_rounded},
        {'name': 'Camping', 'image': 'assets/images/car.png', 'icon': Icons.terrain_rounded},
      ]
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.textPrimary, size: 20),
          onPressed: () => context.pop(),
        ),
        title: Text(
          'Categories',
          style: GoogleFonts.inter(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        centerTitle: true,
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () async {
          await Future.delayed(const Duration(milliseconds: 300));
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(left: 20, right: 20, top: 10, bottom: 40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: _sections.map((section) => _buildSection(context, section)).toList(),
          ),
        ),
      ),
    );
  }

  Widget _buildSection(BuildContext context, Map<String, dynamic> section) {
    final title = section['title'] as String;
    final items = section['items'] as List<Map<String, dynamic>>;

    return Padding(
      padding: const EdgeInsets.only(bottom: 26),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: GoogleFonts.inter(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                'See all',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondary,
                  decoration: TextDecoration.underline,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            child: Row(
              children: items.map((item) => _buildCategoryCard(context, item)).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryCard(BuildContext context, Map<String, dynamic> item) {
    final name = item['name'] as String;
    final imagePath = item['image'] as String;
    final iconData = item['icon'] as IconData;

    return Padding(
      padding: const EdgeInsets.only(right: 14),
      child: GestureDetector(
        onTap: () => context.pop(),
        child: Column(
          children: [
            Container(
              width: 96,
              height: 90,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFF7F5F0),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Center(
                child: Image.asset(
                  imagePath,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => Icon(
                    iconData,
                    size: 38,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              name,
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
