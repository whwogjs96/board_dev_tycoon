import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../viewmodels/game/game_state_viewmodel.dart';
import 'resource_display_widget.dart';

class ResourceDisplaySection extends StatelessWidget {
  const ResourceDisplaySection({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<GameStateViewModel>(
      builder: (context, gameState, child) {
        return Column(
          children: [
            ResourceDisplayWidget(
              iconData: Icons.monetization_on,
              label: gameState.formattedMoney,
              valueText: gameState.formattedMoneyChange,
            ),
            ResourceDisplayWidget(
              iconData: Icons.keyboard,
              label: gameState.formattedCode,
              valueText: gameState.formattedCodeChange,
            ),
            const Divider(),
          ],
        );
      },
    );
  }
} 