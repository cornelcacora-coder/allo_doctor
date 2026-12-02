import 'package:flutter/material.dart';
import '/components/universal_chat_sheet.dart';

/// Écran d'inbox de messagerie pour la clinique.
class CliniqueChatInboxWidget extends StatelessWidget {
  const CliniqueChatInboxWidget({super.key});

  static const String routeName = 'CliniqueChatInbox';
  static const String routePath = '/cliniqueChatInbox';

  @override
  Widget build(BuildContext context) {
    return const UniversalChatInbox(title: 'Messagerie', expectedRole: 'clinique');
  }
}

