import 'package:flutter/material.dart';

import 'moments_tab.dart';

class DiscoverTab extends StatelessWidget {
  const DiscoverTab({super.key});

  @override
  Widget build(BuildContext context) {
    return const MomentsTab(showAppBar: false);
  }
}
