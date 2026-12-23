import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

/// Menampilkan pengumuman aktif dari admin. Jika kosong, tidak tampil apa-apa.
class AnnouncementBanner extends StatelessWidget {
  const AnnouncementBanner({super.key});

  static const Color _ink = Color(0xFF24213D);
  static const Color _muted = Color(0xFF89869F);

  Color _color(String c) {
    switch (c) {
      case 'jalan':
        return const Color(0xFFC98A0B);
      case 'perjalanan':
        return const Color(0xFF5688F5);
      default:
        return const Color(0xFF7965E8);
    }
  }

  IconData _icon(String c) {
    switch (c) {
      case 'jalan':
        return Icons.warning_amber_rounded;
      case 'perjalanan':
        return Icons.directions_bus_rounded;
      default:
        return Icons.campaign_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('announcements')
          .where('isActive', isEqualTo: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const SizedBox.shrink();

        final docs = [...snapshot.data!.docs]..sort((a, b) {
            final ta = a.data()['createdAt'];
            final tb = b.data()['createdAt'];
            if (ta is Timestamp && tb is Timestamp) return tb.compareTo(ta);
            return 0;
          });

        if (docs.isEmpty) return const SizedBox.shrink();

        return Column(
          children: [
            for (final doc in docs.take(3))
              Builder(builder: (context) {
                final d = doc.data();
                final cat = (d['category'] ?? 'umum').toString();
                final color = _color(cat);

                return Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.09),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: color.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(_icon(cat), color: color, size: 22),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              (d['title'] ?? '').toString(),
                              style: const TextStyle(
                                color: _ink,
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              (d['message'] ?? '').toString(),
                              style: const TextStyle(
                                color: _muted,
                                fontSize: 12,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }),
          ],
        );
      },
    );
  }
}
