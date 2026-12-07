import 'package:flutter/material.dart';

/// AppLayout menjaga UI pada lebar maksimum yang konsisten di berbagai perangkat (mobile vs laptop/web)
/// tanpa meregangkan pada layar besar. Pada layar kecil, konten menggunakan lebar penuh.
class AppLayout extends StatelessWidget {
  final Widget child;
  final double maxWidth;
  const AppLayout({super.key, required this.child, this.maxWidth = 430});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Jika layar lebih lebar dari maxWidth, pusatkan dan batasi.
        if (constraints.maxWidth > maxWidth) {
          return Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: maxWidth,
              ),
              // Gunakan Align untuk memastikan kotak terbatas tidak melebar secara vertikal tidak perlu.
              child: child,
            ),
          );
        }
        // Pada layar sempit, cukup kembalikan child.
        return child;
      },
    );
  }
}
