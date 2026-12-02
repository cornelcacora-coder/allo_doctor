import 'package:flutter/material.dart';
import '/components/universal_chat_sheet.dart';
import '/flutter_flow/app_i18n.dart';

/// Écran d'inbox de messagerie pour le médecin.
class DoctorChatInboxWidget extends StatelessWidget {
  const DoctorChatInboxWidget({super.key});

  static const String routeName = 'DoctorChatInbox';
  static const String routePath = '/doctorChatInbox';

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppI18n.instance,
      builder: (context, _) => UniversalChatInbox(
        title: AppI18n.instance.t('my_messages'),
        expectedRole: 'medecin',
      ),
    );
  }
}
