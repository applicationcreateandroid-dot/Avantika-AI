import 'package:flutter/material.dart';

class AvantikaAvatar extends StatelessWidget {
  const AvantikaAvatar({super.key, this.size = 42});
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    padding: EdgeInsets.all(size * .055),
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: const LinearGradient(
        colors: [Color(0xFFFF3155), Color(0xFFE14BFF), Color(0xFF438BFF)],
      ),
      boxShadow: [
        BoxShadow(
          color: const Color(0xFFE14BFF).withOpacity(.30),
          blurRadius: size * .38,
          spreadRadius: 1,
        ),
      ],
    ),
    child: ClipOval(
      child: Image.asset(
        'assets/avantika_profile.jpg',
        width: size,
        height: size,
        fit: BoxFit.cover,
        filterQuality: FilterQuality.medium,
      ),
    ),
  );
}
