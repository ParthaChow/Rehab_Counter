import 'package:flutter/material.dart';
import 'package:auto_size_text/auto_size_text.dart';

import 'arm_raise_screen.dart';
import 'leg_raise_screen.dart';
import 'arm_extension_screen.dart';

class CategoryScreen extends StatelessWidget {
  const CategoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Image.asset('asset/logo.png', width: 30, height: 30),
                  const SizedBox(width: 6),
                  const Text(
                    'Rehab\nCounter',
                    style: TextStyle(
                      color: Color(0xFF7B1FA2),
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      height: 1,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // Title
              RichText(
                text: const TextSpan(
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                  children: [
                    TextSpan(
                      text: 'Type of ',
                      style: TextStyle(color: Colors.black),
                    ),
                    TextSpan(
                      text: 'Workouts',
                      style: TextStyle(color: Color(0xFF7B1FA2)),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              Expanded(
                child: GridView.count(
                  crossAxisCount: 2,
                  crossAxisSpacing: 14,
                  mainAxisSpacing: 14,
                  childAspectRatio: 0.70,
                  children: [
                    _buildGridCard(
                      context,
                      image: 'asset/Exercise1.png',
                      title:
                      'Bending knee without support while sitting',
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const LegRaiseScreen(),
                          ),
                        );
                      },
                    ),
                    _buildGridCard(
                      context,
                      image: 'asset/Exercise2.png',
                      title: 'Arms Horizontal Opening',
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                            const ArmExtensionScreen(),
                          ),
                        );
                      },
                    ),
                    _buildGridCard(
                      context,
                      image: 'asset/Exercise3.png',
                      title: 'Vertical Arm Raises',
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const ArmRaiseScreen(),
                          ),
                        );
                      },
                    ),
                    _buildGridCard(
                      context,
                      image: 'asset/Exercise5.png',
                      title: 'Lift Leg While Supine',
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const LegRaiseScreen(),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGridCard(
      BuildContext context, {
        required String image,
        required String title,
        required VoidCallback onTap,
      }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: const Color(0xFFEDE7F6),
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.12),
              blurRadius: 6,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Image.asset(
                image,
                height: 95,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),

            const SizedBox(height: 10),

            Expanded(
              child: AutoSizeText(
                title,
                maxLines: 3,
                minFontSize: 10,
                maxFontSize: 16,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),

            const SizedBox(height: 6),

            Align(
              alignment: Alignment.bottomRight,
              child: Container(
                width: 34,
                height: 34,
                decoration: const BoxDecoration(
                  color: Color(0xFFD1C4E9),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.arrow_forward,
                  size: 18,
                  color: Color(0xFF7B1FA2),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}