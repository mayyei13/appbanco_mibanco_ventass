import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'core/utils/desktop_sqlite_init.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart'
    hide ChangeNotifierProvider;
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'modules/m05_cliente_desertor/viewmodel/cliente_desertor_viewmodel.dart';
import 'navigation/app_router.dart';
import 'ui/theme/app_theme.dart';
import 'view/dashboard_administrador_view.dart';
import 'view/dashboard_super_operador_view.dart';
import 'view/dashboard_supervisor_view.dart';
import 'viewmodel/auth_oficial_viewmodel.dart';
import 'viewmodel/mi_cartera_viewmodel.dart';
import 'vistas_web/dashboard_web.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  initDesktopSqlite();

  // Inicialización con las nuevas credenciales de Supabase
  await Supabase.initialize(
    url: 'https://smkixgfxydhwjouxqujw.supabase.co',
    anonKey:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InNta2l4Z2Z4eWRod2pvdXhxdWp3Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODE1NzY2MzAsImV4cCI6MjA5NzE1MjYzMH0.eNmc_Ed_FZVpoACsD6jiQwRxJBmo1wRtHnE35JJyAa8',
  );

  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) {
            final authVM = AuthOficialViewModel();
            if (!kIsWeb) {
              authVM.verificarSesionActiva();
            }
            return authVM;
          },
        ),
        ChangeNotifierProvider(create: (_) => MiCarteraViewModel()),
        ChangeNotifierProvider(create: (_) => ClienteDesertorViewModel()),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Portal Oficial de Credito',
        theme: AppTheme.lightTheme,
        home: kIsWeb ? const WebAuthGate() : null,
        initialRoute: kIsWeb ? null : AppRouter.splash,
        routes: kIsWeb
            ? <String, WidgetBuilder>{}
            : {
                ...AppRouter.routes,
                '/dashboard_super_operador': (_) =>
                    const DashboardSuperOperadorView(),
                '/dashboard_supervisor': (_) => const DashboardSupervisorView(),
                '/dashboard_administrador': (_) =>
                    const DashboardAdministradorView(),
              },
      ),
    );
  }
}