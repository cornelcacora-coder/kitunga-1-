import '/noc/admin_guard.dart';
import '/noc/admin_login/admin_login_widget.dart';
import '/noc/sales/sales_admin_widget.dart';
import '/noc/ops/admin_ops_widget.dart';
import '/noc/admin/admin_categories_widget.dart';
import '/noc/admin/admin_banners_widget.dart';
import '/noc/admin/admin_delivery_pricing_widget.dart';
import '/noc/support/support_workspace.dart';
import '/noc/admin/admin_finance_widget.dart';
import '/noc/admin/admin_supervision_widget.dart';
import '/noc/messages/staff_inbox.dart';
import '/noc/admin/admin_clients_widget.dart';
import '/noc/admin/admin_dashboard_widget.dart';
import '/noc/admin/admin_monitoring_widgets.dart';
import '/noc/admin/admin_orders_widget.dart';
import '/noc/admin/admin_partners_widget.dart';
import '/noc/admin/admin_products_widget.dart';
import '/noc/admin/admin_shell.dart' show AdminPaths;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'web_admin_only.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:page_transition/page_transition.dart';
import 'package:provider/provider.dart';
import '/backend/backend.dart';
import '/backend/schema/structs/index.dart';

import '/auth/base_auth_user_provider.dart';

import '/main.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/lat_lng.dart';
import '/flutter_flow/place.dart';
import '/flutter_flow/flutter_flow_util.dart';
import 'serialization_util.dart';

import '/index.dart';
import '/mobile/components/kitunga_logo/kitunga_logo_widget.dart';

export 'package:go_router/go_router.dart';
export 'serialization_util.dart';

const kTransitionInfoKey = '__transition_info__';

GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

class AppStateNotifier extends ChangeNotifier {
  AppStateNotifier._();

  static AppStateNotifier? _instance;
  static AppStateNotifier get instance => _instance ??= AppStateNotifier._();

  BaseAuthUser? initialUser;
  BaseAuthUser? user;
  bool showSplashImage = true;
  String? _redirectLocation;

  /// Determines whether the app will refresh and build again when a sign
  /// in or sign out happens. This is useful when the app is launched or
  /// on an unexpected logout. However, this must be turned off when we
  /// intend to sign in/out and then navigate or perform any actions after.
  /// Otherwise, this will trigger a refresh and interrupt the action(s).
  bool notifyOnAuthChange = true;

  bool get loading => user == null || showSplashImage;
  bool get loggedIn => user?.loggedIn ?? false;
  bool get initiallyLoggedIn => initialUser?.loggedIn ?? false;
  bool get shouldRedirect => loggedIn && _redirectLocation != null;

  String getRedirectLocation() => _redirectLocation!;
  bool hasRedirect() => _redirectLocation != null;
  void setRedirectLocationIfUnset(String loc) => _redirectLocation ??= loc;
  void clearRedirectLocation() => _redirectLocation = null;

  /// Mark as not needing to notify on a sign in / out when we intend
  /// to perform subsequent actions (such as navigation) afterwards.
  void updateNotifyOnAuthChange(bool notify) => notifyOnAuthChange = notify;

  void update(BaseAuthUser newUser) {
    final shouldUpdate =
        user?.uid == null || newUser.uid == null || user?.uid != newUser.uid;
    initialUser ??= newUser;
    user = newUser;
    // Refresh the app on auth change unless explicitly marked otherwise.
    // No need to update unless the user has changed.
    if (notifyOnAuthChange && shouldUpdate) {
      notifyListeners();
    }
    // Once again mark the notifier as needing to update on auth change
    // (in order to catch sign in / out events).
    updateNotifyOnAuthChange(true);
  }

  void stopShowingSplashImage() {
    showSplashImage = false;
    notifyListeners();
  }
}

GoRouter createRouter(AppStateNotifier appStateNotifier) => GoRouter(
      initialLocation: '/',
      debugLogDiagnostics: true,
      refreshListenable: appStateNotifier,
      navigatorKey: appNavigatorKey,
      errorBuilder: (context, state) => kIsWeb && !kWebMobilePreview
          ? AdminLoginWidget()
          : appStateNotifier.loggedIn
              ? NavBarPage()
              : IntroWidget(),
      // Web : administration seulement (voir web_admin_only.dart), sauf en
      // aperçu local de l'application mobile.
      redirect: kIsWeb && !kWebMobilePreview
          ? (context, state) => webAdminRedirect(state.uri)
          : null,
      routes: [
        FFRoute(
          name: '_initialize',
          path: '/',
          builder: (context, _) =>
              appStateNotifier.loggedIn ? NavBarPage() : IntroWidget(),
        ),
        FFRoute(
          name: LoginWidget.routeName,
          path: LoginWidget.routePath,
          builder: (context, params) => LoginWidget(),
        ),
        FFRoute(
          name: IntroWidget.routeName,
          path: IntroWidget.routePath,
          builder: (context, params) => IntroWidget(),
        ),
        FFRoute(
          name: AdminLoginWidget.routeName,
          path: AdminLoginWidget.routePath,
          builder: (context, params) => AdminLoginWidget(),
        ),
        FFRoute(
          name: SalesAdminWidget.routeName,
          path: SalesAdminWidget.routePath,
          builder: (context, params) =>
              KitungaAdminGuard(
                  roles: const ['Admin', 'Partner'],
                  child: SalesAdminWidget()),
        ),
        FFRoute(
          name: PartnersAdminWidget.routeName,
          path: PartnersAdminWidget.routePath,
          builder: (context, params) =>
              KitungaAdminGuard(child: PartnersAdminWidget()),
        ),
        FFRoute(
          name: AdminOpsWidget.routeName,
          path: AdminOpsWidget.routePath,
          builder: (context, params) =>
              KitungaAdminGuard(child: AdminOpsWidget()),
        ),
        // Catalogue et partenaires (administration).
        FFRoute(
          name: AdminCategoriesWidget.routeName,
          path: AdminCategoriesWidget.routePath,
          builder: (context, params) =>
              KitungaAdminGuard(child: AdminCategoriesWidget()),
        ),
        FFRoute(
          name: AdminMessagesWidget.routeName,
          path: AdminMessagesWidget.routePath,
          builder: (context, params) =>
              KitungaAdminGuard(child: AdminMessagesWidget()),
        ),
        FFRoute(
          name: AdminSupervisionWidget.routeName,
          path: AdminSupervisionWidget.routePath,
          builder: (context, params) =>
              KitungaAdminGuard(child: AdminSupervisionWidget()),
        ),
        FFRoute(
          name: AdminFinanceWidget.routeName,
          path: AdminFinanceWidget.routePath,
          builder: (context, params) =>
              KitungaAdminGuard(child: AdminFinanceWidget()),
        ),
        // Espace du support client : agents « Support » et admins.
        FFRoute(
          name: SupportWorkspaceWidget.routeName,
          path: SupportWorkspaceWidget.routePath,
          builder: (context, params) => KitungaAdminGuard(
              roles: const ['Admin', 'Support'],
              child: SupportWorkspaceWidget()),
        ),
        FFRoute(
          name: AdminDeliveryPricingWidget.routeName,
          path: AdminDeliveryPricingWidget.routePath,
          builder: (context, params) =>
              KitungaAdminGuard(child: AdminDeliveryPricingWidget()),
        ),
        FFRoute(
          name: AdminBannersWidget.routeName,
          path: AdminBannersWidget.routePath,
          builder: (context, params) =>
              KitungaAdminGuard(child: AdminBannersWidget()),
        ),
        FFRoute(
          name: AdminProductsWidget.routeName,
          path: AdminProductsWidget.routePath,
          builder: (context, params) => KitungaAdminGuard(
              child: AdminProductsWidget(
                  sellerUid: params.getParam('commerce', ParamType.String),
                  missingImage:
                      params.getParam('sansImage', ParamType.String) == '1')),
        ),
        FFRoute(
          name: AdminPartnersWidget.sellersRouteName,
          path: AdminPaths.sellers,
          builder: (context, params) => KitungaAdminGuard(
              child: AdminPartnersWidget(
                  role: 'Seller',
                  category: params.getParam('categorie', ParamType.String))),
        ),
        FFRoute(
          name: AdminPartnersWidget.deliversRouteName,
          path: AdminPaths.delivers,
          builder: (context, params) => KitungaAdminGuard(
              child: AdminPartnersWidget(role: 'Deliver')),
        ),
        FFRoute(
          name: AdminOrdersWidget.routeName,
          path: AdminOrdersWidget.routePath,
          builder: (context, params) => KitungaAdminGuard(
              child: AdminOrdersWidget(
                  tab: params.getParam('statut', ParamType.String))),
        ),
        FFRoute(
          name: AdminOrdersWidget.deliveriesRouteName,
          path: AdminOrdersWidget.deliveriesRoutePath,
          builder: (context, params) => KitungaAdminGuard(
              child: AdminOrdersWidget(mode: AdminOrdersMode.deliveries)),
        ),
        FFRoute(
          name: AdminAlertsWidget.routeName,
          path: AdminAlertsWidget.routePath,
          builder: (context, params) =>
              KitungaAdminGuard(child: AdminAlertsWidget()),
        ),
        FFRoute(
          name: AdminZonesWidget.routeName,
          path: AdminZonesWidget.routePath,
          builder: (context, params) =>
              KitungaAdminGuard(child: AdminZonesWidget()),
        ),
        FFRoute(
          name: AdminClientsWidget.routeName,
          path: AdminClientsWidget.routePath,
          builder: (context, params) =>
              KitungaAdminGuard(child: AdminClientsWidget()),
        ),
        FFRoute(
          name: SignWidget.routeName,
          path: SignWidget.routePath,
          builder: (context, params) {
            final accessibility = params.getParam<String>(
              'accessibility',
              ParamType.String,
            );
            final page = SignWidget(accessibility: accessibility);
            // Le formulaire « partenaire » est réservé aux administrateurs.
            return accessibility == 'Admin'
                ? KitungaAdminGuard(child: page)
                : page;
          },
        ),
        FFRoute(
          name: ForgotPasswordWidget.routeName,
          path: ForgotPasswordWidget.routePath,
          builder: (context, params) => ForgotPasswordWidget(),
        ),
        FFRoute(
          name: VerifyCodeWidget.routeName,
          path: VerifyCodeWidget.routePath,
          builder: (context, params) => VerifyCodeWidget(),
        ),
        FFRoute(
          name: ResetPasswordWidget.routeName,
          path: ResetPasswordWidget.routePath,
          builder: (context, params) => ResetPasswordWidget(),
        ),
        FFRoute(
          name: HomeWidget.routeName,
          path: HomeWidget.routePath,
          builder: (context, params) => params.isEmpty
              ? NavBarPage(initialPage: 'Home')
              : HomeWidget(
                  deliveryProof: params.getParam(
                    'deliveryProof',
                    ParamType.String,
                  ),
                ),
        ),
        FFRoute(
          name: ShopPageWidget.routeName,
          path: ShopPageWidget.routePath,
          builder: (context, params) => ShopPageWidget(),
        ),
        FFRoute(
          name: ModelWidget.routeName,
          path: ModelWidget.routePath,
          builder: (context, params) => ModelWidget(),
        ),
        FFRoute(
          name: ShopsWidget.routeName,
          path: ShopsWidget.routePath,
          builder: (context, params) => ShopsWidget(
            tag: params.getParam(
              'tag',
              ParamType.String,
            ),
          ),
        ),
        FFRoute(
          name: ProductViewWidget.routeName,
          path: ProductViewWidget.routePath,
          builder: (context, params) => ProductViewWidget(
            productRef: params.getParam(
              'productRef',
              ParamType.DocumentReference,
              isList: false,
              collectionNamePath: ['Product'],
            ),
            sellerRef: params.getParam(
              'sellerRef',
              ParamType.DocumentReference,
              isList: false,
              collectionNamePath: ['User'],
            ),
            isSameSeller: params.getParam(
              'isSameSeller',
              ParamType.bool,
            ),
          ),
        ),
        FFRoute(
          name: OrderTrackWidget.routeName,
          path: OrderTrackWidget.routePath,
          builder: (context, params) => OrderTrackWidget(
            orderRef: params.getParam(
              'orderRef',
              ParamType.DocumentReference,
              isList: false,
              collectionNamePath: ['Orders'],
            ),
          ),
        ),
        FFRoute(
          name: OrderViewWidget.routeName,
          path: OrderViewWidget.routePath,
          builder: (context, params) => OrderViewWidget(
            orderRef: params.getParam(
              'orderRef',
              ParamType.String,
            ),
            order: params.getParam(
              'order',
              ParamType.DocumentReference,
              isList: false,
              collectionNamePath: ['Orders'],
            ),
          ),
        ),
        FFRoute(
          name: OrderWidget.routeName,
          path: OrderWidget.routePath,
          builder: (context, params) =>
              params.isEmpty ? NavBarPage(initialPage: 'Order') : OrderWidget(),
        ),
        FFRoute(
          name: WalletWidget.routeName,
          path: WalletWidget.routePath,
          builder: (context, params) => WalletWidget(),
        ),
        FFRoute(
          name: ProfileWidget.routeName,
          path: ProfileWidget.routePath,
          builder: (context, params) => params.isEmpty
              ? NavBarPage(initialPage: 'Profile')
              : ProfileWidget(),
        ),
        FFRoute(
          name: SecurityWidget.routeName,
          path: SecurityWidget.routePath,
          builder: (context, params) => SecurityWidget(),
        ),
        FFRoute(
          name: SettingsWidget.routeName,
          path: SettingsWidget.routePath,
          builder: (context, params) => SettingsWidget(),
        ),
        FFRoute(
          name: PrivacyPolicyWidget.routeName,
          path: PrivacyPolicyWidget.routePath,
          builder: (context, params) => PrivacyPolicyWidget(),
        ),
        FFRoute(
          name: TermsConditionsWidget.routeName,
          path: TermsConditionsWidget.routePath,
          builder: (context, params) => TermsConditionsWidget(),
        ),
        FFRoute(
          name: MyProfileWidget.routeName,
          path: MyProfileWidget.routePath,
          builder: (context, params) => MyProfileWidget(),
        ),
        FFRoute(
          name: OnboardingWidget.routeName,
          path: OnboardingWidget.routePath,
          builder: (context, params) => OnboardingWidget(),
        ),
        FFRoute(
          name: ShopDetailPageWidget.routeName,
          path: ShopDetailPageWidget.routePath,
          builder: (context, params) => ShopDetailPageWidget(
            userRef: params.getParam(
              'userRef',
              ParamType.DocumentReference,
              isList: false,
              collectionNamePath: ['User'],
            ),
            isSameSeller: params.getParam(
              'isSameSeller',
              ParamType.bool,
            ),
          ),
        ),
        FFRoute(
          name: ForgotPasswordLinkWidget.routeName,
          path: ForgotPasswordLinkWidget.routePath,
          builder: (context, params) => ForgotPasswordLinkWidget(),
        ),
        FFRoute(
          name: AddProductWidget.routeName,
          path: AddProductWidget.routePath,
          builder: (context, params) => AddProductWidget(),
        ),
        FFRoute(
          name: VerifyRegisterLinkWidget.routeName,
          path: VerifyRegisterLinkWidget.routePath,
          builder: (context, params) => VerifyRegisterLinkWidget(),
        ),
        FFRoute(
          name: AddProfileWidget.routeName,
          path: AddProfileWidget.routePath,
          builder: (context, params) => AddProfileWidget(
            role: params.getParam(
              'role',
              ParamType.String,
            ),
            partnerRef: params.getParam(
              'partnerRef',
              ParamType.DocumentReference,
              isList: false,
              collectionNamePath: ['User'],
            ),
          ),
        ),
        FFRoute(
          name: AddDeliveryAddressWidget.routeName,
          path: AddDeliveryAddressWidget.routePath,
          builder: (context, params) => AddDeliveryAddressWidget(),
        ),
        FFRoute(
          name: ModelCopyWidget.routeName,
          path: ModelCopyWidget.routePath,
          builder: (context, params) => ModelCopyWidget(),
        ),
        FFRoute(
          name: TemplateCopyWidget.routeName,
          path: TemplateCopyWidget.routePath,
          builder: (context, params) => TemplateCopyWidget(),
        ),
        FFRoute(
          name: AdminDashboardWidget.routeName,
          path: AdminDashboardWidget.routePath,
          builder: (context, params) =>
              // Nouveau tableau de bord (l'ancien écran FlutterFlow reste dans le code).
              KitungaAdminGuard(child: AdminDashboardWidget()),
        ),
        FFRoute(
          name: AddPhoneNumberWidget.routeName,
          path: AddPhoneNumberWidget.routePath,
          builder: (context, params) => AddPhoneNumberWidget(),
        ),
        FFRoute(
          name: OrderViewSellerDeliverWidget.routeName,
          path: OrderViewSellerDeliverWidget.routePath,
          builder: (context, params) => OrderViewSellerDeliverWidget(
            orderRefer: params.getParam(
              'orderRefer',
              ParamType.String,
            ),
            deliveryZone: params.getParam(
              'deliveryZone',
              ParamType.String,
            ),
            statu: params.getParam(
              'statu',
              ParamType.String,
            ),
            amount: params.getParam(
              'amount',
              ParamType.String,
            ),
          ),
        ),
        FFRoute(
          name: CartLastWidget.routeName,
          path: CartLastWidget.routePath,
          asyncParams: {
            'cartRef': getDoc(['Cart'], CartRecord.fromSnapshot),
          },
          builder: (context, params) => CartLastWidget(
            deliveryAddress: params.getParam(
              'deliveryAddress',
              ParamType.String,
            ),
            sellerRef: params.getParam(
              'sellerRef',
              ParamType.DocumentReference,
              isList: false,
              collectionNamePath: ['User'],
            ),
            cartRef: params.getParam(
              'cartRef',
              ParamType.Document,
            ),
            airtelNumber: params.getParam(
              'airtelNumber',
              ParamType.String,
            ),
            mtnNumber: params.getParam(
              'mtnNumber',
              ParamType.String,
            ),
            orderitem: params.getParam(
              'orderitem',
              ParamType.DocumentReference,
              isList: false,
              collectionNamePath: ['OrderItems'],
            ),
          ),
        ),
        FFRoute(
          name: EditProfileWidget.routeName,
          path: EditProfileWidget.routePath,
          builder: (context, params) => EditProfileWidget(),
        ),
        FFRoute(
          name: TestnetPageWidget.routeName,
          path: TestnetPageWidget.routePath,
          builder: (context, params) => TestnetPageWidget(),
        )
      ].map((r) => r.toRoute(appStateNotifier)).toList(),
    );

extension NavParamExtensions on Map<String, String?> {
  Map<String, String> get withoutNulls => Map.fromEntries(
        entries
            .where((e) => e.value != null)
            .map((e) => MapEntry(e.key, e.value!)),
      );
}

extension NavigationExtensions on BuildContext {
  void goNamedAuth(
    String name,
    bool mounted, {
    Map<String, String> pathParameters = const <String, String>{},
    Map<String, String> queryParameters = const <String, String>{},
    Object? extra,
    bool ignoreRedirect = false,
  }) =>
      !mounted || GoRouter.of(this).shouldRedirect(ignoreRedirect)
          ? null
          : goNamed(
              name,
              pathParameters: pathParameters,
              queryParameters: queryParameters,
              extra: extra,
            );

  void pushNamedAuth(
    String name,
    bool mounted, {
    Map<String, String> pathParameters = const <String, String>{},
    Map<String, String> queryParameters = const <String, String>{},
    Object? extra,
    bool ignoreRedirect = false,
  }) =>
      !mounted || GoRouter.of(this).shouldRedirect(ignoreRedirect)
          ? null
          : pushNamed(
              name,
              pathParameters: pathParameters,
              queryParameters: queryParameters,
              extra: extra,
            );

  void safePop() {
    // If there is only one route on the stack, navigate to the initial
    // page instead of popping.
    if (canPop()) {
      pop();
    } else {
      go('/');
    }
  }
}

extension GoRouterExtensions on GoRouter {
  AppStateNotifier get appState => AppStateNotifier.instance;
  void prepareAuthEvent([bool ignoreRedirect = false]) =>
      appState.hasRedirect() && !ignoreRedirect
          ? null
          : appState.updateNotifyOnAuthChange(false);
  bool shouldRedirect(bool ignoreRedirect) =>
      !ignoreRedirect && appState.hasRedirect();
  void clearRedirectLocation() => appState.clearRedirectLocation();
  void setRedirectLocationIfUnset(String location) =>
      appState.updateNotifyOnAuthChange(false);
}

extension _GoRouterStateExtensions on GoRouterState {
  Map<String, dynamic> get extraMap =>
      extra != null ? extra as Map<String, dynamic> : {};
  Map<String, dynamic> get allParams => <String, dynamic>{}
    ..addAll(pathParameters)
    ..addAll(uri.queryParameters)
    ..addAll(extraMap);
  TransitionInfo get transitionInfo => extraMap.containsKey(kTransitionInfoKey)
      ? extraMap[kTransitionInfoKey] as TransitionInfo
      : TransitionInfo.appDefault();
}

class FFParameters {
  FFParameters(this.state, [this.asyncParams = const {}]);

  final GoRouterState state;
  final Map<String, Future<dynamic> Function(String)> asyncParams;

  Map<String, dynamic> futureParamValues = {};

  // Parameters are empty if the params map is empty or if the only parameter
  // present is the special extra parameter reserved for the transition info.
  bool get isEmpty =>
      state.allParams.isEmpty ||
      (state.allParams.length == 1 &&
          state.extraMap.containsKey(kTransitionInfoKey));
  bool isAsyncParam(MapEntry<String, dynamic> param) =>
      asyncParams.containsKey(param.key) && param.value is String;
  bool get hasFutures => state.allParams.entries.any(isAsyncParam);
  Future<bool> completeFutures() => Future.wait(
        state.allParams.entries.where(isAsyncParam).map(
          (param) async {
            final doc = await asyncParams[param.key]!(param.value)
                .onError((_, __) => null);
            if (doc != null) {
              futureParamValues[param.key] = doc;
              return true;
            }
            return false;
          },
        ),
      ).onError((_, __) => [false]).then((v) => v.every((e) => e));

  dynamic getParam<T>(
    String paramName,
    ParamType type, {
    bool isList = false,
    List<String>? collectionNamePath,
    StructBuilder<T>? structBuilder,
  }) {
    if (futureParamValues.containsKey(paramName)) {
      return futureParamValues[paramName];
    }
    if (!state.allParams.containsKey(paramName)) {
      return null;
    }
    final param = state.allParams[paramName];
    // Got parameter from `extras`, so just directly return it.
    if (param is! String) {
      return param;
    }
    // Return serialized value.
    return deserializeParam<T>(
      param,
      type,
      isList,
      collectionNamePath: collectionNamePath,
      structBuilder: structBuilder,
    );
  }
}

class FFRoute {
  const FFRoute({
    required this.name,
    required this.path,
    required this.builder,
    this.requireAuth = false,
    this.asyncParams = const {},
    this.routes = const [],
  });

  final String name;
  final String path;
  final bool requireAuth;
  final Map<String, Future<dynamic> Function(String)> asyncParams;
  final Widget Function(BuildContext, FFParameters) builder;
  final List<GoRoute> routes;

  GoRoute toRoute(AppStateNotifier appStateNotifier) => GoRoute(
        name: name,
        path: path,
        redirect: (context, state) {
          if (appStateNotifier.shouldRedirect) {
            final redirectLocation = appStateNotifier.getRedirectLocation();
            appStateNotifier.clearRedirectLocation();
            return redirectLocation;
          }

          if (requireAuth && !appStateNotifier.loggedIn) {
            appStateNotifier.setRedirectLocationIfUnset(state.uri.toString());
            return '/intro';
          }
          return null;
        },
        pageBuilder: (context, state) {
          fixStatusBarOniOS16AndBelow(context);
          final ffParams = FFParameters(state, asyncParams);
          final page = ffParams.hasFutures
              ? FutureBuilder(
                  future: ffParams.completeFutures(),
                  builder: (context, _) => builder(context, ffParams),
                )
              : builder(context, ffParams);
          final child = appStateNotifier.loading
              // Écran de chargement : fond blanc (et non transparent, qui
              // laissait apparaître du noir au lancement).
              ? Container(
                  color: Colors.white,
                  alignment: Alignment.center,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      KitungaLogo(size: 130.0),
                      SizedBox(height: 32.0),
                      SizedBox(
                        width: 24.0,
                        height: 24.0,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Color(0xFFE30613),
                        ),
                      ),
                    ],
                  ),
                )
              : page;

          final transitionInfo = state.transitionInfo;
          return transitionInfo.hasTransition
              ? CustomTransitionPage(
                  key: state.pageKey,
                  name: state.name,
                  child: child,
                  transitionDuration: transitionInfo.duration,
                  transitionsBuilder:
                      (context, animation, secondaryAnimation, child) =>
                          PageTransition(
                    type: transitionInfo.transitionType,
                    duration: transitionInfo.duration,
                    reverseDuration: transitionInfo.duration,
                    alignment: transitionInfo.alignment,
                    child: child,
                  ).buildTransitions(
                    context,
                    animation,
                    secondaryAnimation,
                    child,
                  ),
                )
              : MaterialPage(
                  key: state.pageKey, name: state.name, child: child);
        },
        routes: routes,
      );
}

class TransitionInfo {
  const TransitionInfo({
    required this.hasTransition,
    this.transitionType = PageTransitionType.fade,
    this.duration = const Duration(milliseconds: 300),
    this.alignment,
  });

  final bool hasTransition;
  final PageTransitionType transitionType;
  final Duration duration;
  final Alignment? alignment;

  static TransitionInfo appDefault() => TransitionInfo(hasTransition: false);
}

class RootPageContext {
  const RootPageContext(this.isRootPage, [this.errorRoute]);
  final bool isRootPage;
  final String? errorRoute;

  static bool isInactiveRootPage(BuildContext context) {
    final rootPageContext = context.read<RootPageContext?>();
    final isRootPage = rootPageContext?.isRootPage ?? false;
    final location = GoRouterState.of(context).uri.toString();
    return isRootPage &&
        location != '/' &&
        location != rootPageContext?.errorRoute;
  }

  static Widget wrap(Widget child, {String? errorRoute}) => Provider.value(
        value: RootPageContext(true, errorRoute),
        child: child,
      );
}

extension GoRouterLocationExtension on GoRouter {
  String getCurrentLocation() {
    final RouteMatch lastMatch = routerDelegate.currentConfiguration.last;
    final RouteMatchList matchList = lastMatch is ImperativeRouteMatch
        ? lastMatch.matches
        : routerDelegate.currentConfiguration;
    return matchList.uri.toString();
  }
}
