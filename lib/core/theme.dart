import 'package:flutter/material.dart';

const _seatColors = [
  Color(0xFF4C78A8),
  Color(0xFFB0793A),
  Color(0xFF5B8C5A),
  Color(0xFF9C5B7D),
  Color(0xFF6B6FA8),
  Color(0xFFA8554C),
  Color(0xFF3F8C8C),
  Color(0xFF8A8444),
];

/// The muted marker colour of the player in [seat].
Color seatColor(int seat) => _seatColors[seat % _seatColors.length];
