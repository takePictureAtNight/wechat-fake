import 'package:flutter/material.dart';

import 'moments_tab.dart';

/// 对应微信「发现」：入口聚合（当前主要提供朋友圈）。
class DiscoverTab extends StatelessWidget {
  const DiscoverTab({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('发现')),
      backgroundColor: const Color(0xFFEDEDED),
      body: ListView(
        children: [
          const SizedBox(height: 12),
          _card(
            child: Column(
              children: [
                _tile(
                  context,
                  icon: Icons.camera_alt_outlined,
                  iconColor: const Color(0xFFE9952F),
                  title: '朋友圈',
                  bg: Colors.white,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute<void>(builder: (_) => const MomentsTab()),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _card({required Widget child}) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: child,
      ),
    );
  }

  Widget _tile(
    BuildContext context, {
    required IconData icon,
    required Color iconColor,
    required String title,
    required Color bg,
    required VoidCallback onTap,
  }) {
    return Material(
      color: bg,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          child: Row(
            children: [
              Icon(icon, size: 26, color: iconColor),
              const SizedBox(width: 14),
              Expanded(child: Text(title, style: const TextStyle(fontSize: 17))),
              const Icon(Icons.chevron_right, color: Colors.black26),
            ],
          ),
        ),
      ),
    );
  }
}
