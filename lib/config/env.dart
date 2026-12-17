class AppConfig {
  static const String baseUrl = 'http://192.168.29.205:8019';
  static const String apiKey = 'abc';

  static const Duration requestTimeout = Duration(seconds: 30);

  static const String providersEndpoint = '/api/payment/providers';
  static const String createOrderEndpoint = '/api/payment/create-order';
  static String statusEndpoint(int txId) => '/api/payment/status/$txId';

  static const List<String> successUrlPatterns = [
    '/api/payment/complete',
    'PAYMENT_COMPLETE',
    '/payment/status',
  ];

  static const List<String> cancelUrlPatterns = [
    '/api/payment/cancelled',
    'PAYMENT_CANCELLED',
  ];
}
