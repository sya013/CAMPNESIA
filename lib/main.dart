import 'dart:ui' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:shop_app/screens/splash/splash_screen.dart';

import 'auth/auth_controller.dart';
import 'auth/api/api_auth_repository.dart';
import 'auth/demo/demo_account.dart';
import 'auth/demo/demo_auth_repository.dart';
import 'auth/demo/demo_session_store.dart';
import 'helper/global_state.dart';
import 'helper/product_api_service.dart';
import 'helper/rental_repository.dart';
import 'models/Product.dart';
import 'routes.dart';
import 'screens/init_screen.dart';
import 'screens/sign_in/sign_in_screen.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final auth = AuthController(
    DemoAccount.enabled
        ? DemoAuthRepository(PreferencesDemoSessionStore())
        : ApiAuthRepository(),
  );
  runApp(
    FutureBuilder<void>(
      future: auth.initialize(),
      builder: (context, snapshot) =>
          snapshot.connectionState == ConnectionState.done
              ? AppSessionScope(auth: auth)
              : MaterialApp(
                  debugShowCheckedModeBanner: false,
                  theme: AppTheme.lightTheme(context),
                  home: const Scaffold(
                    body: Center(child: CircularProgressIndicator()),
                  ),
                ),
    ),
  );
}

/// Shared app composition, also used by the authentication integration tests.
class AppSessionScope extends StatelessWidget {
  const AppSessionScope(
      {super.key,
      required this.auth,
      this.productApiService,
      this.initialProducts});
  final AuthController auth;
  final ProductApiService? productApiService;
  final Iterable<Product>? initialProducts;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: auth),
        ChangeNotifierProxyProvider<AuthController, GlobalState>(
          create: (_) {
            final state = GlobalState(
                rentalRepository: auth.repository is RentalRepository
                    ? auth.repository as RentalRepository
                    : null,
                productApiService: productApiService,
                initialProducts: initialProducts ??
                    (DemoAccount.enabled ? demoProducts : const []));
            if (!DemoAccount.enabled || productApiService != null) {
              state.loadProducts();
            }
            return state;
          },
          update: (_, session, state) => state!..setSessionUser(session.user),
        ),
      ],
      child: const MyApp(),
    );
  }
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();
  late final AuthController _auth;
  int _handledExpiry = 0;

  @override
  void initState() {
    super.initState();
    _auth = context.read<AuthController>();
    _auth.addListener(_sessionChanged);
    _sessionChanged();
  }

  void _sessionChanged() {
    if (_handledExpiry == _auth.expiryVersion) return;
    _handledExpiry = _auth.expiryVersion;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _auth.isSignedIn) return;
      // Reset cart synchronously too, before the next protected route builds.
      context.read<GlobalState>().setSessionUser(null);
      _navigatorKey.currentState
          ?.pushNamedAndRemoveUntil(SignInScreen.routeName, (_) => false);
    });
  }

  @override
  void dispose() {
    _auth.removeListener(_sessionChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final signedIn = context.read<AuthController>().isSignedIn;
    return MaterialApp(
      navigatorKey: _navigatorKey,
      debugShowCheckedModeBanner: false,
      title: 'CAMPNESIA',
      locale: const Locale('id', 'ID'),
      supportedLocales: const [Locale('id', 'ID')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: AppTheme.lightTheme(context),
      scrollBehavior: const MaterialScrollBehavior().copyWith(dragDevices: {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
        PointerDeviceKind.stylus,
        PointerDeviceKind.invertedStylus,
      }),
      builder: (context, child) => LayoutBuilder(builder: (context, bounds) {
        final size =
            Size(bounds.maxWidth.clamp(0, 430).toDouble(), bounds.maxHeight);
        return ColoredBox(
          color: Theme.of(context).colorScheme.surfaceContainerLow,
          child: Align(
            alignment: Alignment.topCenter,
            child: SizedBox(
              width: size.width,
              child: MediaQuery(
                data: MediaQuery.of(context).copyWith(size: size),
                child: Theme(
                    data: AppTheme.commerceTheme(context),
                    child: child ?? const SizedBox.shrink()),
              ),
            ),
          ),
        );
      }),
      initialRoute: signedIn ? InitScreen.routeName : SplashScreen.routeName,
      onGenerateInitialRoutes: (name) => generateInitialRoutes(
        name,
        isSignedIn: signedIn,
      ),
      routes: routes,
    );
  }
}
