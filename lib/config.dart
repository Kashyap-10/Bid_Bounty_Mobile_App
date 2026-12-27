class AppConfig {
  static const appwriteEndpoint = String.fromEnvironment(
    'APPWRITE_ENDPOINT',
    defaultValue: 'https://sgp.cloud.appwrite.io/v1',
  );
  static const appwriteProjectId = String.fromEnvironment(
    'APPWRITE_PROJECT_ID',
    defaultValue: '6b30d9c9002eecbe93ec',
  );
  static const databaseId = String.fromEnvironment(
    'APPWRITE_DATABASE_ID',
    defaultValue: '6b30dac500330c6df72c',
  );
  static const phoneOtpFunctionId = String.fromEnvironment(
    'PHONE_OTP_FUNCTION_ID',
    defaultValue: 'phone-otp-auth',
  );
  static const auctionWsUrl = String.fromEnvironment(
    'AUCTION_WS_URL',
    defaultValue: 'ws://localhost:8080',
  );
}
