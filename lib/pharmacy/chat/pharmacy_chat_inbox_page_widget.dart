import 'package:flutter/material.dart';
import '/components/universal_chat_sheet.dart';
import '/flutter_flow/app_i18n.dart';

/// Écran d'inbox de messagerie pour la pharmacie.
class PharmacyChatInboxPageWidget extends StatelessWidget {
  const PharmacyChatInboxPageWidget({super.key});

  static const String routeName = 'PharmacyChatInboxPage';
  static const String routePath = '/pharmacyChatInbox';

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppI18n.instance,
      builder: (context, _) => UniversalChatInbox(
        title: AppI18n.instance.t('ph_msg_title'),
        expectedRole: 'pharmacie',
      ),
    );
  }
}

