import 'package:flutter/material.dart';
import '../widgets/live_information_panel.dart';

class AdminAnnouncementsPage extends StatelessWidget {
  const AdminAnnouncementsPage({super.key});
  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1100),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 40),
          children: const [
            Text('Pengumuman', style: TextStyle(color: Color(0xFF1E293B), fontSize: 24, fontWeight: FontWeight.w700)),
            SizedBox(height: 6),
            Text('Pantau kondisi jalan dan cuaca dari API. Data diperbarui otomatis oleh backend.', style: TextStyle(color: Color(0xFF64748B), fontSize: 13)),
            SizedBox(height: 20),
            LiveInformationPanel(admin: true),
          ],
        ),
      ),
    );
  }
}
