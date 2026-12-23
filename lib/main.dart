import 'package:provider/provider.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import '/mobile/deliverer/kitunga_deliverer_pages.dart'
    show KitungaDelivererCourses, KitungaDelivererMap;
import '/mobile/components/messaging/kitunga_messages.dart'
    show KitungaConversationsPage;
import '/mobile/seller/kitunga_seller_home.dart' show KitungaSellerCatalogTab;

import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:firebase_core/firebase_core.dart';
import 'auth/firebase_auth/firebase_user_provider.dart';
import 'auth/firebase_auth/auth_util.dart';

import 'backend/firebase/firebase_config.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import 'flutter_flow/flutter_flow_util.dart';
import 'package:google_fonts/google_fonts.dart';
import 'flutter_flow/nav/nav.dart';
import 'flutter_flow/nav/kitunga_web_frame.dart';
import 'index.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:rxdart/rxdart.dart';
import '/backend/backend.dart';
import '/partner/partner_home_widget.dart';
import '/sales/sales_home_widget.dart';
import '/backend/acquisition.dart';
import '/backend/kitunga_notifications.dart'
    show KitungaNotificationStore, kitungaMessengerKey;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  GoRouter.optionURLReflectsImperativeAPIs = true;
  usePathUrlStrategy();

  await initFirebase();
  // Module commercial : code reçu à l'installation (sans attendre).
  KitungaAcquisition.start();

  // Données de formatage des dates en français (voir dateTimeFormat).
  await initializeDateFormatting('fr');

  await FlutterFlowTheme.initialize();

  final appState = FFAppState(); // Initialize FFAppState
  await appState.initializePersistedState();

  runApp(ChangeNotifierProvider(
    create: (context) => appState,
    child: MyApp(),
  ));
}

class MyApp extends StatefulWidget {
  // This widget is the root of your application.
  @override
  State<MyApp> createState() => _MyAppState();

  static _MyAppState of(BuildContext context) =>
      context.findAncestorStateOfType<_MyAppState>()!;
}

class MyAppScrollBehavior extends MaterialScrollBehavior {
  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
      };
}

class _MyAppState extends State<MyApp> {
  // Mode clair par défaut ; le mode sombre s'active depuis le menu latéral
  // et le choix est mémorisé.
  ThemeMode _themeMode = FlutterFlowTheme.themeMode == ThemeMode.system
      ? ThemeMode.light
      : FlutterFlowTheme.themeMode;

  late AppStateNotifier _appStateNotifier;
  late GoRouter _router;
  String getRoute([RouteMatch? routeMatch]) {
    final RouteMatch lastMatch =
        routeMatch ?? _router.routerDelegate.currentConfiguration.last;
    final RouteMatchList matchList = lastMatch is ImperativeRouteMatch
        ? lastMatch.matches
        : _router.routerDelegate.currentConfiguration;
    return matchList.uri.path;
  }

  List<String> getRouteStack() =>
      _router.routerDelegate.currentConfiguration.matches
          .map((e) => getRoute(e))
          .toList();
  late Stream<BaseAuthUser> userStream;

  final authUserSub = authenticatedUserStream.listen((_) {});

  @override
  void initState() {
    super.initState();

    _appStateNotifier = AppStateNotifier.instance;
    _router = createRouter(_appStateNotifier);
    userStream = kitungaFirebaseUserStream()
      ..listen((user) {
        _appStateNotifier.update(user);
        // Notifications push : jeton enregistré dès la connexion, quel que
        // soit l'écran (et non plus seulement à l'ouverture d'un accueil).
        if (user.loggedIn) {
          KitungaNotificationStore.instance.startPush();
        } else {
          KitungaNotificationStore.instance.resetPush();
        }
      });
    jwtTokenStream.listen((_) {});
    Future.delayed(
      Duration(milliseconds: 1000),
      () => _appStateNotifier.stopShowingSplashImage(),
    );
  }

  @override
  void dispose() {
    authUserSub.cancel();

    super.dispose();
  }

  void setThemeMode(ThemeMode mode) => safeSetState(() {
        _themeMode = mode;
        FlutterFlowTheme.saveThemeMode(mode);
      });

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: kitungaMessengerKey,
      title: 'Kitunga | Marketplace',
      scrollBehavior: MyAppScrollBehavior(),
      localizationsDelegates: [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      locale: const Locale('fr'),
      supportedLocales: const [Locale('fr', ''), Locale('en', '')],
      // Poppins partout (boîtes de dialogue, messages, champs, boutons…).
      theme: ThemeData(
        brightness: Brightness.light,
        useMaterial3: false,
        fontFamily: GoogleFonts.poppins().fontFamily,
      ),
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        useMaterial3: false,
        fontFamily: GoogleFonts.poppins().fontFamily,
      ),
      themeMode: _themeMode,
      routerConfig: _router,
      // Poppins est plus large qu'Inter : textes un peu réduits partout,
      // en gardant le réglage de taille choisi sur le téléphone (plafonné
      // pour que les écrans restent lisibles).
      builder: (context, child) {
        final mq = MediaQuery.of(context);
        final user = (mq.textScaler.scale(100) / 100).clamp(0.8, 1.3);
        return MediaQuery(
          data: mq.copyWith(textScaler: TextScaler.linear(user * 0.92)),
          // Site web : contenu centré à largeur lisible sur grand écran.
          child: ListenableBuilder(
            listenable: _router.routerDelegate,
            builder: (context, _) => KitungaWebFrame(
              path: _router.routerDelegate.currentConfiguration.uri.path,
              child: child!,
            ),
          ),
        );
      },
    );
  }
}

class NavBarPage extends StatefulWidget {
  NavBarPage({
    Key? key,
    this.initialPage,
    this.page,
    this.disableResizeToAvoidBottomInset = false,
  }) : super(key: key);

  final String? initialPage;
  final Widget? page;
  final bool disableResizeToAvoidBottomInset;

  @override
  _NavBarPageState createState() => _NavBarPageState();
}

/// This is the private State class that goes with NavBarPage.
class _NavBarPageState extends State<NavBarPage> {
  String _currentPageName = 'Home';
  late Widget? _currentPage;

  // Rôle relu dans Firestore : un compte Commercial a son propre accueil.
  late final Stream<String> _role = FirebaseAuth.instance
      .authStateChanges()
      .switchMap<String>((user) => user == null
          ? Stream.value('')
          : UserRecord.getDocument(UserRecord.collection.doc(user.uid))
              .map((u) => u.role)
              .handleError((_) {}));

  @override
  void initState() {
    super.initState();
    _currentPageName = widget.initialPage ?? _currentPageName;
    _currentPage = widget.page;
  }

  /// Pastille du nombre d'articles (onglet Panier), mise à jour en direct.
  Widget _withBadge(Widget icon, bool cartBadge) => !cartBadge
      ? icon
      : ListenableBuilder(
          listenable: FFAppState(),
          builder: (context, _) {
            final count = FFAppState().cartitems.length;
            if (count <= 0) return icon;
            return Stack(clipBehavior: Clip.none, children: [
              icon,
              Positioned(
                top: -6.0,
                right: -10.0,
                child: Container(
                  constraints: BoxConstraints(minWidth: 17.0),
                  height: 17.0,
                  padding: EdgeInsets.symmetric(horizontal: 4.0),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Color(0xFF1E242B),
                    borderRadius: BorderRadius.circular(9.0),
                    border: Border.all(color: Colors.white, width: 1.5),
                  ),
                  child: Text(count > 99 ? '99+' : '$count',
                      style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w600)),
                ),
              ),
            ]);
          });

  /// Ordinateur et grande tablette : navigation en haut de la page.
  Widget _buildDesktopBar(BuildContext context,
      List<(String, String, IconData, IconData)> items, int currentIndex) {
    final theme = FlutterFlowTheme.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: dark ? const Color(0xFF101418) : theme.secondaryBackground,
      elevation: 2,
      shadowColor: Colors.black26,
      child: SizedBox(
        height: 64,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Row(children: [
            InkWell(
              onTap: () => safeSetState(() {
                _currentPage = null;
                _currentPageName = 'Home';
              }),
              child: Row(children: [
                Image.asset('assets/logo/kitunga_logo.png',
                    width: 36, height: 36, fit: BoxFit.contain),
                const SizedBox(width: 10),
                Text('KITUNGA',
                    style: GoogleFonts.poppins(
                        color: const Color(0xFFE51A1A),
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6)),
              ]),
            ),
            const Spacer(),
            for (var i = 0; i < items.length; i++)
              Padding(
                padding: const EdgeInsets.only(left: 6),
                child: _desktopNavItem(
                  label: items[i].$2,
                  icon: i == currentIndex ? items[i].$3 : items[i].$4,
                  selected: i == currentIndex,
                  cartBadge: items[i].$1 == 'Cart',
                  dark: dark,
                  onTap: () => safeSetState(() {
                    _currentPage = null;
                    _currentPageName = items[i].$1;
                  }),
                ),
              ),
          ]),
        ),
      ),
    );
  }

  Widget _desktopNavItem({
    required String label,
    required IconData icon,
    required bool selected,
    required bool cartBadge,
    required bool dark,
    required VoidCallback onTap,
  }) {
    const red = Color(0xFFE51A1A);
    final ink = dark ? Colors.white : const Color(0xFF1E242B);
    return Material(
      color: selected ? red : Colors.transparent,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            _withBadge(
                Icon(icon, size: 20, color: selected ? Colors.white : ink),
                cartBadge),
            const SizedBox(width: 8),
            Text(label,
                style: GoogleFonts.poppins(
                    color: selected ? Colors.white : ink,
                    fontSize: 13.5,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500)),
          ]),
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required BuildContext context,
    required int index,
    required int currentIndex,
    required String label,
    required IconData activeIcon,
    required IconData inactiveIcon,
    required VoidCallback onTap,
    bool cartBadge = false,
  }) {
    final isSelected = index == currentIndex;
    return InkWell(
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (isSelected)
            Container(
              padding: EdgeInsets.symmetric(horizontal: 20.0, vertical: 5.0),
              decoration: BoxDecoration(
                color: Color(0xFFE51A1A),
                borderRadius: BorderRadius.circular(20.0),
              ),
              child: _withBadge(
                  Icon(
                    activeIcon,
                    color: Colors.white,
                    size: 20.0,
                  ),
                  cartBadge),
            )
          else
            Container(
              height: 30.0,
              alignment: Alignment.center,
              child: _withBadge(
                  Icon(
                    inactiveIcon,
                    color: Color(0xFF1E242B),
                    size: 22.0,
                  ),
                  cartBadge),
            ),
          SizedBox(height: 2.0),
          Text(
            label,
            style: GoogleFonts.poppins(
              color: isSelected ? Color(0xFFE51A1A) : Color(0xFF1E242B),
              fontSize: 11.0,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
          SizedBox(height: 2.0),
          if (isSelected)
            Container(
              width: 30.0,
              height: 2.0,
              decoration: BoxDecoration(
                color: Color(0xFFE51A1A),
                borderRadius: BorderRadius.circular(2.0),
              ),
            )
          else
            SizedBox(height: 2.0),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<String>(
      stream: _role,
      builder: (context, snapshot) => snapshot.data == 'Commercial'
          ? const SalesHomeWidget()
          : snapshot.data == 'Partner'
              ? const PartnerHomeWidget()
              : _buildTabs(context,
                  deliverer: snapshot.data == 'Deliver',
                  seller: snapshot.data == 'Seller'),
    );
  }

  Widget _buildTabs(BuildContext context,
      {bool deliverer = false, bool seller = false}) {
    // Livreur : Accueil, Mes courses, Carte, Messages, Profil.
    // Vendeur : Accueil, Commandes, Catalogue, Messages, Profil.
    final items = seller
        ? const [
            ('Home', 'Accueil', Icons.home_rounded, Icons.home_outlined),
            ('Order', 'Commandes', Icons.receipt_long_rounded,
                Icons.receipt_long_outlined),
            ('Catalog', 'Catalogue', Icons.inventory_2_rounded,
                Icons.inventory_2_outlined),
            ('Messages', 'Messages', Icons.forum_rounded,
                Icons.forum_outlined),
            ('Profile', 'Profil', Icons.person_rounded,
                Icons.person_outline_rounded),
          ]
        : deliverer
        ? const [
            ('Home', 'Accueil', Icons.home_rounded, Icons.home_outlined),
            ('Order', 'Courses', Icons.two_wheeler_rounded,
                Icons.two_wheeler_outlined),
            ('Map', 'Carte', Icons.map_rounded, Icons.map_outlined),
            ('Messages', 'Messages', Icons.forum_rounded,
                Icons.forum_outlined),
            ('Profile', 'Profil', Icons.person_rounded,
                Icons.person_outline_rounded),
          ]
        : const [
            ('Home', 'Accueil', Icons.home_rounded, Icons.home_outlined),
            ('Order', 'Commandes', Icons.shopping_bag_rounded,
                Icons.shopping_bag_outlined),
            ('Cart', 'Panier', Icons.shopping_cart_rounded,
                Icons.shopping_cart_outlined),
            ('Profile', 'Profil', Icons.person_rounded,
                Icons.person_outline_rounded),
          ];
    final tabs = <String, Widget>{
      'Home': HomeWidget(),
      'Order': deliverer ? const KitungaDelivererCourses() : OrderWidget(),
      if (deliverer) 'Map': const KitungaDelivererMap(),
      if (deliverer || seller) 'Messages': const KitungaConversationsPage(),
      if (seller) 'Catalog': const KitungaSellerCatalogTab(),
      if (!deliverer && !seller) 'Cart': const CartLastWidget(asTab: true),
      'Profile': ProfileWidget(),
    };
    final keys = items.map((i) => i.$1).toList();
    final currentIndex = keys.indexOf(_currentPageName);

    final wide = kitungaWide(context);
    final page = _currentPage ?? tabs[_currentPageName] ?? tabs['Home']!;
    return Scaffold(
      resizeToAvoidBottomInset: !widget.disableResizeToAvoidBottomInset,
      body: wide
          ? Column(children: [
              _buildDesktopBar(context, items, currentIndex),
              Expanded(child: page),
            ])
          : page,
      bottomNavigationBar: Visibility(
        visible: !wide,
        child: Container(
          decoration: BoxDecoration(
            color: FlutterFlowTheme.of(context).secondaryBackground,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24.0)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.06),
                blurRadius: 16.0,
                offset: Offset(0, -4),
              ),
            ],
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.symmetric(
                  horizontal: deliverer || seller ? 6.0 : 12.0, vertical: 6.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  for (var i = 0; i < items.length; i++) ...[
                    _buildNavItem(
                      context: context,
                      index: i,
                      currentIndex: currentIndex,
                      label: items[i].$2,
                      activeIcon: items[i].$3,
                      inactiveIcon: items[i].$4,
                      cartBadge: items[i].$1 == 'Cart',
                      onTap: () => safeSetState(() {
                        _currentPage = null;
                        _currentPageName = items[i].$1;
                      }),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
