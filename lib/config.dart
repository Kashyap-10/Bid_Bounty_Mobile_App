class AppConfig {
  static const appwriteEndpoint = String.fromEnvironment(
    'APPWRITE_ENDPOINT',
    defaultValue: 'https://cloud.appwrite.io/v1',
  );
  static const appwriteProjectId = String.fromEnvironment(
    'APPWRITE_PROJECT_ID',
    defaultValue: 'your_project_id',
  );
  static const databaseId = String.fromEnvironment(
    'APPWRITE_DATABASE_ID',
    defaultValue: 'auction_db',
  );
  static const auctionWsUrl = String.fromEnvironment(
    'AUCTION_WS_URL',
    defaultValue: 'ws://localhost:8080',
  );
}
