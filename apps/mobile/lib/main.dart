import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app.dart';
import 'core/theme/app_colors.dart';
import 'data/repository/mock_app_repository.dart';
import 'state/app_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('fr_FR', null);

  // Swap MockAppRepository() for a real HTTP-backed implementation of
  // AppRepository once the shared backend is available — nothing else in
  // this file (or in the UI layer) needs to change.
  final appState = AppState(MockAppRepository());
  runApp(_Bootstrap(appState: appState));
}

class _Bootstrap extends StatefulWidget {
  const _Bootstrap({required this.appState});

  final AppState appState;

  @override
  State<_Bootstrap> createState() => _BootstrapState();
}

class _BootstrapState extends State<_Bootstrap> {
  @override
  void initState() {
    super.initState();
    widget.appState.init();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.appState,
      builder: (context, _) {
        if (widget.appState.loading) {
          return const MaterialApp(
            debugShowCheckedModeBanner: false,
            home: Scaffold(
              backgroundColor: AppColors.slate100,
              body: Center(child: CircularProgressIndicator(color: AppColors.brand600)),
            ),
          );
        }
        return EasyExchangeApp(appState: widget.appState);
      },
    );
  }
}
