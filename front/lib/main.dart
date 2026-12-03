import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'api/api_client.dart';
import 'api/auth_api.dart';
import 'api/inventory_api.dart';
import 'controllers/auth_controller.dart';
import 'controllers/connection_controller.dart';
import 'controllers/inventory_controller.dart';
import 'l10n/app_text.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ConnectionController.instance.load();
  const url = String.fromEnvironment('SUPABASE_URL');
  const key = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
  AuthApi? auth;
  if (url.isNotEmpty && key.isNotEmpty && !key.startsWith('sb_secret_')) {
    await Supabase.initialize(url: url, publishableKey: key);
    auth = AuthApi(Supabase.instance.client);
  }
  runApp(SvezhoApp(authApi: auth));
}

class SvezhoApp extends StatefulWidget {
  final AuthApi? authApi;
  const SvezhoApp({super.key, this.authApi});
  @override
  State<SvezhoApp> createState() => _SvezhoAppState();
}

class _SvezhoAppState extends State<SvezhoApp> {
  AuthController? auth;
  ApiClient? client;
  InventoryController? inventory;
  final navigatorKey = GlobalKey<NavigatorState>();
  bool wasSignedIn = false;
  @override
  void initState() {
    super.initState();
    if (widget.authApi != null) {
      auth = AuthController(widget.authApi!);
      wasSignedIn = auth!.signedIn;
      client = ApiClient(token: () => widget.authApi!.accessToken);
      if (wasSignedIn) inventory = InventoryController(InventoryApi(client!));
      auth!.addListener(authChanged);
    }
  }

  void authChanged() {
    final signedIn = auth!.signedIn;
    if (wasSignedIn != signedIn) {
      navigatorKey.currentState?.popUntil((route) => route.isFirst);
      inventory?.dispose();
      inventory = signedIn ? InventoryController(InventoryApi(client!)) : null;
      wasSignedIn = signedIn;
    }
    setState(() {});
  }

  @override
  void dispose() {
    auth?.removeListener(authChanged);
    auth?.dispose();
    inventory?.dispose();
    client?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    navigatorKey: navigatorKey,
    title: T.appName,
    debugShowCheckedModeBanner: false,
    theme: appTheme(),
    locale: const Locale('ru'),
    supportedLocales: const [Locale('ru')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    home: auth?.signedIn == true && inventory != null
        ? HomeScreen(auth: auth!, inventory: inventory!)
        : LoginScreen(controller: auth),
  );
}
