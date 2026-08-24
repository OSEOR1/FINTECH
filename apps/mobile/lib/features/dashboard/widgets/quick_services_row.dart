import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/icon_tile.dart';
import '../../../state/app_state.dart';

class QuickServicesRow extends StatelessWidget {
  const QuickServicesRow({super.key});

  @override
  Widget build(BuildContext context) {
    final services = context.watch<AppState>().quickServices;

    return Row(
      children: services.map((s) {
        return Expanded(
          child: InkWell(
            onTap: () => context.push(s.id == 'ceet' ? '/factures' : '/recharge?method=${Uri.encodeComponent(s.name)}'),
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                children: [
                  CodeTile(code: s.code, colorKey: s.colorKey, size: 48),
                  const SizedBox(height: 6),
                  Text(s.name, textAlign: TextAlign.center, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
