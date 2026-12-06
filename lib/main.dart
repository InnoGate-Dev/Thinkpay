
import 'package:DayOne/ui/pages/finance/finacedashboard.dart';
import 'package:DayOne/ui/pages/finance/creditcardDetails.dart';
import 'package:DayOne/ui/pages/finance/creditcardList.dart';
import 'package:DayOne/ui/pages/loan/loan_hub_page.dart';
import 'package:DayOne/ui/pages/profile/ChangePassword.dart';

import '../../core/constant/app_colors.dart';
import '../../core/constant/theme_provider.dart';
import 'package:DayOne/ui/component/navbar.dart';
import 'package:DayOne/ui/pages/Splash_screen.dart';
import 'package:DayOne/ui/pages/auth/forgetpass.dart';
import 'package:DayOne/ui/pages/auth/login.dart';
import 'package:DayOne/ui/pages/auth/signup.dart';
import 'package:DayOne/model/news_model.dart';
import 'package:DayOne/ui/pages/community/communityUpdate.dart';
import 'package:DayOne/ui/pages/community/create_community.dart';
import 'package:DayOne/ui/pages/community/community_profile.dart';
import 'package:DayOne/ui/pages/community/community_dashboard.dart';
import 'package:DayOne/ui/pages/news/news-details.dart';
import 'package:DayOne/ui/pages/news/news.dart';
import 'package:DayOne/ui/pages/profile/EditProfile.dart';
import 'package:DayOne/ui/pages/profile/Profile.dart';
import 'package:DayOne/ui/pages/security/security.dart';
import 'package:DayOne/ui/pages/policy/policy_viewer_page.dart';
import 'package:DayOne/ui/pages/startupScreen.dart';
import 'package:DayOne/ui/pages/onboarding/onboarding_flow.dart';
import 'package:DayOne/ui/pages/support/support.dart';
import 'package:DayOne/ui/pages/Notification/Notification.dart';
import 'package:DayOne/ui/pages/transections/Trasections.dart';

import 'package:flutter/material.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';

import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

import 'package:google_sign_in/google_sign_in.dart';

import 'services/notification_service.dart';

// Replace with your Web OAuth Client ID from Google Cloud Console.
const String googleWebClientId =
    '499963627211-shdh7t8m7eeniggc050ed16nf556pdpm.apps.googleusercontent.com.apps.googleusercontent.com';

void main() async {
  WidgetsBinding widgetsBinding =
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    debugPrint('Firebase initialized successfully');
  } catch (e) {
    debugPrint('Firebase initialization error: $e');
  }

  // Initialize Google Sign-In
  try {
    await GoogleSignIn.instance.initialize(
      serverClientId: googleWebClientId,
    );
    debugPrint('Google Sign-In initialized successfully');
  } catch (e) {
    debugPrint('Google Sign-In initialization error: $e');
  }

  FlutterNativeSplash.preserve(
    widgetsBinding: widgetsBinding,
  );

  runApp(const DayOne());

  // Initialize notifications after the first frame.
  WidgetsBinding.instance.addPostFrameCallback((_) async {
    try {
      await NotificationService().initNotifications();
    } catch (e) {
      debugPrint('Notification initialization error: $e');
    }
  });
}

class DayOne extends StatelessWidget {
  const DayOne({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ThemeNotifier(),
      builder: (context, _) {
        return MaterialApp(
          title: 'DayOne',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: ThemeNotifier().mode,
          home: const SplashScreen(),
          routes: routes,
        );
      },
    );
  }
}

final routes = <String, WidgetBuilder>{
  '/startup': (context) => StartupScreen(),
  '/onboarding': (context) => const OnboardingFlow(),
  '/signup': (context) => const SignUp(),
  '/login': (context) => const Login(),
  '/forgetpass': (context) => const ForgotPassword(),
  '/home': (context) => const AppShell(initialIndex: 0),
  '/notification': (context) => NotificationPage(),
  '/budget': (context) => const AppShell(initialIndex: 1),
  '/goal': (context) => const AppShell(initialIndex: 4),
  '/profile': (context) => const Profile(),
  '/editprofile': (context) => const EditProfilePage(),
  '/security': (context) => const SecurityPage(),
  '/support': (context) => const SupportPage(),
  '/transaction': (context) => Transection(),
  '/news': (context) => const NewsPage(),
  '/loan': (context) => LoanHubPage(),
  '/chgpassword' : (context) => const ChangePasswordPage(),
  '/news-details': (context) => NewsDetailsPage(
    news: ModalRoute.of(context)!.settings.arguments as NewsModel,
  ),
  '/finance-dashboard': (context) => const FinanceDashboardPage(),
  '/community-update': (context) => CommunityUpdatePage(),
  '/create-community': (context) => const CreateCommunityPage(),
  '/community-profile': (context) => const CommunityProfilePage(),
  '/community-profile-owner': (context) =>
  const CommunityProfilePage(isOwner: true),
  '/community-dashboard': (context) => const CommunityDashboardPage(),
  '/credit-card-details': (context) => AddCreditCardScreen(),
  '/credit-card-list': (context) => CreditCardListScreen(),
  '/privacy-policy': (context) => const PolicyViewerPage(
    title: 'Privacy Policy',
    assetPath: 'lib/assets/policyAgreement/privacy_policy.html',
  ),
  '/terms-and-conditions': (context) => const PolicyViewerPage(
    title: 'Terms of Service',
    assetPath: 'lib/assets/policyAgreement/terms_and_conditions.html',
  ),
  '/faq': (context) => const PolicyViewerPage(
    title: 'Frequently Asked Questions',
    assetPath: 'lib/assets/policyAgreement/faq.html',
  ),
  '/user-guide': (context) => const PolicyViewerPage(
    title: 'User Guide',
    assetPath: 'lib/assets/policyAgreement/user_guide.html',
  ),
};
