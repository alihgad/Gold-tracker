import 'features/security/presentation/unlock.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'features/ledger/presentation/ledger_startup.dart';

void main() => runApp(
  ProviderScope(
    child: GoldApp(
      builder: (_, child) => PrivacyGate(child: LedgerStartup(child: child!)),
    ),
  ),
);
