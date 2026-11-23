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
import 'models/product.dart';
import 'constants.dart';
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
      builder: (_, snapshot) => snapshot.connectionState == ConnectionState.done
          ? AppSessionScope(auth: auth)
          : const MaterialApp(
              debugShowCheckedModeBanner: false,
              home: Scaffold(
                backgroundColor: CampnesiaColors.background,
                body: Center(
                    child: CircularProgressIndicator(
                        color: CampnesiaColors.primary)),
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
          update: (_, session, state) => state!..setSessionUser(session.user,
              sessionRevision: session.sessionRevision),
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
  AuthController? _auth;
  int? _handledExpiry;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = Provider.of<AuthController>(context);
    if (identical(auth, _auth)) return;
    _auth?.removeListener(_onAuthChanged);
    _auth = auth;
    _handledExpiry = null;
    auth.addListener(_onAuthChanged);
    _onAuthChanged();
  }

  void _onAuthChanged() {
    final auth = _auth!;
    final generation = auth.expiredSessionGeneration;
    if (generation == null || generation == _handledExpiry || auth.isSignedIn) {
      return;
    }
    _handledExpiry = generation;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !identical(auth, _auth) || auth.isSignedIn ||
          auth.expiredSessionGeneration != generation) {
        return;
      }
      _navigatorKey.currentState?.pushNamedAndRemoveUntil(
          SignInScreen.routeName, (_) => false);
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  @override
  void dispose() {
    _auth?.removeListener(_onAuthChanged);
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
          color: CampnesiaColors.panel,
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
