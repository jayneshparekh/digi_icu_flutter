class AppConstants {
  AppConstants._();

  static const String baseUrl = 'https://www.mhclinic.net/MHC/';
  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 15);

  // Preference Keys
  static const String prefIsLogin = 'is_login';
  static const String prefAuthorizationToken = 'authorization_token';
  static const String prefUserId = 'user_id';
  static const String prefLoginType = 'login_type';
  static const String prefUserName = 'user_name';
  static const String prefUserMhcId = 'user_mhc_id';
  static const String prefUserGender = 'gender';
  static const String prefUserAge = 'age';
  static const String prefUserMobileNumber = 'mobile_no';
  static const String prefUserEmail = 'mhc_email';
  static const String prefScreeningId = 'screening_id';
  static const String prefFirstTimeAppointment = 'first_time_appointment';
  static const String prefLeaderId = 'leader_id';
  static const String prefUserHeight = 'height';
  static const String prefUserWeight = 'weight';
  static const String doctorRegSec2Pending = 'section_2';
  static const String doctorRegSec3Pending = 'section_3';
  static const String prefSelectedPatientId = 'selected_patient_id';
  static const String prefSelectedPatientName = 'selected_patient_name';
  static const String prefSelectedPatientAge = 'selected_patient_age';
  static const String prefSelectedPatientGender = 'selected_patient_gender';
  static const String prefSelectedPatientType = 'selected_patient_type';
  static const String prefSelectedLeaderId = 'selected_leader_id';
  static const String prefSelectedDoctorId = 'selected_doctor_id';
  static const String prefAddress = 'address';
  static const String prefInstituteName = 'institute_name';


  // Orientation settings
  static const String prefUserOrientation = 'user_orientation';

  // Patient image uploads URL
  static const String patientImageUrl = '${baseUrl}uploads/patient_images/';

  // Patient report uploads URL
  static const String patientReportUrl = '${baseUrl}uploads/patient_reports/';

  // Doctor profile images URL
  static const String doctorImageUrl = '${baseUrl}uploads/doctor_images/';

  // QR code images URL
  static const String qrCodeUrl = '${baseUrl}uploads/qr_codes/';

  // Emergency constants
  static const String emergencyDoctorId = 'emergency.doc';

  // Firebase & notification constants
  static const String prefFcmToken = 'fcm_token';
  static const String notificationChannelId = 'digi_icu_high_importance_channel';
  static const String notificationChannelName = 'Digi ICU Notifications';
  static const String notificationChannelDescription =
      'High importance notifications for clinical updates and alerts.';
}
