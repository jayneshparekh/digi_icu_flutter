import 'package:digi_icu_flutter/core/theme/app_colors.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:get/get.dart';
import 'controllers/doctor_dashboard_controller.dart';
import 'controllers/login_controller.dart';
import 'controllers/manage_patients_controller.dart';
import 'controllers/patient_list_controller.dart';
import 'controllers/patient_signup_controller.dart';
import 'controllers/patient_dashboard_controller.dart';
import 'controllers/splash_controller.dart';
import 'controllers/appointment_controller.dart';
import 'controllers/package_category_controller.dart';
import 'controllers/take_appointment_controller.dart';
import 'controllers/primary_care_controller.dart';
import 'controllers/clinical_form_controller.dart';
import 'core/bindings/initial_binding.dart';
import 'core/theme/app_theme.dart';
import 'core/localization/app_translations.dart';
import 'views/screens/doctor_dashboard_screen.dart';
import 'views/screens/login_screen.dart';
import 'views/screens/manage_patients_screen.dart';
import 'views/screens/patient_dashboard_screen.dart';
import 'views/screens/patient_list_screen.dart';
import 'views/screens/patient_signup_screen.dart';
import 'views/screens/splash_screen.dart';
import 'views/screens/package_category_screen.dart';
import 'views/screens/appointment_screen.dart';
import 'views/screens/take_appointment_screen.dart';
import 'views/screens/primary_care_screen.dart';
import 'views/screens/clinical_form_screen.dart';
import 'views/screens/medical_form_screen.dart';
import 'controllers/medical_form_controller.dart';
import 'controllers/serving_patient_controller.dart';
import 'controllers/serving_patient_form_tab_controller.dart';
import 'views/screens/serving_patient_screen.dart';
import 'views/screens/diagnosis_screen.dart';
import 'controllers/diagnosis_controller.dart';
import 'views/screens/add_prescription_screen.dart';
import 'controllers/add_prescription_controller.dart';
import 'views/screens/check_chest_pain_screen.dart';
import 'controllers/check_chest_pain_controller.dart';
import 'views/screens/chest_pain_other_questions_screen.dart';
import 'controllers/chest_pain_other_questions_controller.dart';
import 'views/screens/ambulance_service_request_screen.dart';
import 'controllers/ambulance_service_request_controller.dart';
import 'views/screens/my_ipd_patient_list_screen.dart';
import 'controllers/my_ipd_patient_list_controller.dart';
import 'views/screens/discharge_summary_screen.dart';
import 'controllers/discharge_summary_controller.dart';
import 'views/screens/admit_patient_request_screen.dart';
import 'controllers/admit_patient_request_controller.dart';
import 'views/screens/discharge_request_screen.dart';
import 'controllers/discharge_request_controller.dart';
import 'views/screens/leader_dashboard_screen.dart';
import 'controllers/leader_dashboard_controller.dart';
import 'firebase_options.dart';
import 'services/firebase_notification_service.dart';
import 'services/storage_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize StorageService singleton once at startup
  final storageService = await StorageService().init();
  Get.put<StorageService>(storageService, permanent: true);

  // Initialize Firebase and push notification service
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  final notificationService = FirebaseNotificationService();
  Get.put<FirebaseNotificationService>(notificationService, permanent: true);
  try {
    await notificationService.init();
  } catch (e) {
    debugPrint('FirebaseNotificationService init failed: $e');
  }

  // Force standard overlays to prevent immersive/full screen behavior
  SystemChrome.setEnabledSystemUIMode(
    SystemUiMode.manual,
    overlays: SystemUiOverlay.values,
  );

  // Set the status bar color to teal globally
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: AppColors.teal, // Teal status bar
      statusBarIconBrightness: Brightness.light, // Light icons for status bar
      systemNavigationBarColor: AppColors.white, // Navigation bar color
      systemNavigationBarIconBrightness:
          Brightness.dark, // Dark icons for nav bar
    ),
  );

  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Re-assert system bars every time the app comes back to the foreground.
  /// The OS can reset the system UI mode on resume, keyboard events, or
  /// when certain platform views are presented.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      SystemChrome.setEnabledSystemUIMode(
        SystemUiMode.manual,
        overlays: SystemUiOverlay.values,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'Digi ICU',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system,
      translations: AppTranslations(),
      locale: const Locale('en', 'US'),
      fallbackLocale: const Locale('en', 'US'),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        FlutterQuillLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('en', 'US'),
        Locale('hi', 'IN'),
        Locale('gu', 'IN'),
        Locale('mr', 'IN'),
      ],
      initialBinding: InitialBinding(),
      initialRoute: '/',
      getPages: [
        GetPage(
          name: '/',
          page: () => const SplashScreen(),
          binding: BindingsBuilder(() {
            Get.put(SplashController());
          }),
        ),
        GetPage(
          name: '/login',
          page: () => const LoginScreen(),
          binding: BindingsBuilder(() {
            Get.lazyPut(() => LoginController());
          }),
        ),
        GetPage(
          name: '/doctor-dashboard',
          page: () => const DoctorDashboardScreen(),
          binding: BindingsBuilder(() {
            Get.lazyPut(() => DoctorDashboardController());
          }),
        ),
        GetPage(
          name: '/patient-list',
          page: () => const PatientListScreen(),
          binding: BindingsBuilder(() {
            Get.lazyPut(() => PatientListController());
          }),
        ),
        GetPage(
          name: '/serving-patient',
          page: () => const ServingPatientScreen(),
          binding: BindingsBuilder(() {
            Get.lazyPut(() => ServingPatientController());
            Get.lazyPut(() => ServingPatientFormTabController());
          }),
        ),
        GetPage(
          name: '/manage-patients',
          page: () => const ManagePatientsScreen(),
          binding: BindingsBuilder(() {
            Get.lazyPut(() => ManagePatientsController());
          }),
        ),
        GetPage(
          name: '/patient-signup',
          page: () => const PatientSignUpScreen(),
          binding: BindingsBuilder(() {
            Get.lazyPut(() => PatientSignUpController());
          }),
        ),
        GetPage(
          name: '/patient-dashboard',
          page: () => const PatientDashboardScreen(),
          binding: BindingsBuilder(() {
            Get.lazyPut(() => PatientDashboardController());
          }),
        ),
        GetPage(
          name: '/leader-dashboard',
          page: () => const LeaderDashboardScreen(),
          binding: BindingsBuilder(() {
            Get.lazyPut(() => LeaderDashboardController());
          }),
        ),
        GetPage(
          name: '/appointment',
          page: () => const AppointmentScreen(),
          binding: BindingsBuilder(() {
            Get.lazyPut(() => AppointmentController());
          }),
        ),
        GetPage(
          name: '/package-categories',
          page: () => const PackageCategoryScreen(),
          binding: BindingsBuilder(() {
            Get.lazyPut(() => PackageCategoryController());
          }),
        ),
        GetPage(
          name: '/take-appointment',
          page: () => const TakeAppointmentScreen(),
          binding: BindingsBuilder(() {
            Get.lazyPut(() => TakeAppointmentController());
          }),
        ),
        GetPage(
          name: '/primary-care',
          page: () => const PrimaryCareScreen(),
          binding: BindingsBuilder(() {
            Get.lazyPut(() => PrimaryCareController());
          }),
        ),
        GetPage(
          name: '/clinical-form',
          page: () => const ClinicalFormScreen(),
          binding: BindingsBuilder(() {
            Get.lazyPut(() => ClinicalFormController());
          }),
        ),
        GetPage(
          name: '/medical-form',
          page: () => const MedicalFormScreen(),
          binding: BindingsBuilder(() {
            Get.lazyPut(() => MedicalFormController());
          }),
        ),
        GetPage(
          name: '/diagnosis',
          page: () => const DiagnosisScreen(),
          binding: BindingsBuilder(() {
            Get.lazyPut(() => DiagnosisController());
          }),
        ),
        GetPage(
          name: '/add-prescription',
          page: () => const AddPrescriptionScreen(),
          binding: BindingsBuilder(() {
            Get.lazyPut(() => AddPrescriptionController());
          }),
        ),
        GetPage(
          name: '/check-chest-pain',
          page: () => const CheckChestPainScreen(),
          binding: BindingsBuilder(() {
            Get.lazyPut(() => CheckChestPainController());
          }),
        ),
        GetPage(
          name: '/chest-pain-other-questions',
          page: () => const ChestPainOtherQuestionsScreen(),
          binding: BindingsBuilder(() {
            Get.lazyPut(() => ChestPainOtherQuestionsController());
          }),
        ),
        GetPage(
          name: '/ambulance-service-request',
          page: () => const AmbulanceServiceRequestScreen(),
          binding: BindingsBuilder(() {
            Get.lazyPut(() => AmbulanceServiceRequestController());
          }),
        ),
        GetPage(
          name: '/ipd-patient-list',
          page: () => const MyIpdPatientListScreen(),
          binding: BindingsBuilder(() {
            Get.lazyPut(() => MyIpdPatientListController());
          }),
        ),
        GetPage(
          name: '/discharge-summary',
          page: () => const DischargeSummaryScreen(),
          binding: BindingsBuilder(() {
            Get.lazyPut(() => DischargeSummaryController());
          }),
        ),
        GetPage(
          name: '/admit-patient-request',
          page: () => const AdmitPatientRequestScreen(),
          binding: BindingsBuilder(() {
            Get.lazyPut(() => AdmitPatientRequestController());
          }),
        ),
        GetPage(
          name: '/discharge-request',
          page: () => const DischargeRequestScreen(),
          binding: BindingsBuilder(() {
            Get.lazyPut(() => DischargeRequestController());
          }),
        ),
      ],
    );
  }
}
