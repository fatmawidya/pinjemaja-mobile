import 'package:flutter/widgets.dart';

const kMaxContentWidth = 600.0;

/// Padding horizontal: 16 di HP, dan di tablet konten dibatasi 600 px di tengah.
double sidePadding(BuildContext context) {
  final w = MediaQuery.sizeOf(context).width;
  return w > kMaxContentWidth ? (w - kMaxContentWidth) / 2 : 16;
}
