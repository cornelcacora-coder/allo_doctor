import 'package:flutter/material.dart';
import '/components/universal_chat_sheet.dart';

/// Écran d'inbox de messagerie pour le livreur.
class LivreurChatInboxWidget extends StatelessWidget {
  const LivreurChatInboxWidget({super.key});

  static const String routeName = 'LivreurChatInbox';
  static const String routePath = '/livreurChatInbox';

  @override
  Widget build(BuildContext context) {
    return const UniversalChatInbox(title: 'Messagerie', expectedRole: 'livreur');
  }
}

