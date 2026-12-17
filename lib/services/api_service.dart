import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/env.dart';
import '../models/provider_model.dart';
import '../models/payment_response_model.dart';

class ApiService {
  final String baseUrl;
  final String apiKey;

  ApiService({
    this.baseUrl = AppConfig.baseUrl,
    this.apiKey = AppConfig.apiKey,
  });

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        'X-API-KEY': apiKey,
      };

  // ------------------------------------------------------------------
  // Fetch enabled payment providers
  // ------------------------------------------------------------------

  Future<List<PaymentProvider>> fetchProviders() async {
    final uri = Uri.parse('$baseUrl${AppConfig.providersEndpoint}');

    final response = await http
        .get(uri, headers: {'Content-Type': 'application/json'})
        .timeout(AppConfig.requestTimeout);

    if (response.statusCode != 200) {
      throw ApiException(
        'Failed to fetch providers',
        statusCode: response.statusCode,
        body: response.body,
      );
    }

    final Map<String, dynamic> json = jsonDecode(response.body);

    if (json['status'] != 'success') {
      throw ApiException(json['message'] ?? 'Unknown error');
    }

    final List<dynamic> data = json['data'] ?? [];
    return data.map((e) => PaymentProvider.fromJson(e)).toList();
  }

  // ------------------------------------------------------------------
  // Create payment order
  // ------------------------------------------------------------------

  Future<PaymentResponse> createOrder({
    required String customerName,
    required String customerEmail,
    required double amount,
    required String currency,
    required String providerCode,
  }) async {
    final uri = Uri.parse('$baseUrl${AppConfig.createOrderEndpoint}');

    final body = jsonEncode({
      'customer_name': customerName,
      'customer_email': customerEmail,
      'amount': amount,
      'currency': currency,
      'provider_code': providerCode,
    });

    final response = await http
        .post(uri, headers: _headers, body: body)
        .timeout(AppConfig.requestTimeout);

    if (response.statusCode == 401) {
      throw ApiException('Invalid API key', statusCode: 401);
    }

    if (response.statusCode != 200) {
      final Map<String, dynamic> json = jsonDecode(response.body);
      throw ApiException(
        json['message'] ?? 'Failed to create order',
        statusCode: response.statusCode,
        body: response.body,
      );
    }

    final Map<String, dynamic> json = jsonDecode(response.body);

    if (json['status'] != 'success') {
      throw ApiException(json['message'] ?? 'Unknown error');
    }

    return PaymentResponse.fromJson(json['data']);
  }

  // ------------------------------------------------------------------
  // Check transaction status
  // ------------------------------------------------------------------

  Future<TransactionStatus> checkStatus(int transactionId) async {
    final uri = Uri.parse(
      '$baseUrl${AppConfig.statusEndpoint(transactionId)}',
    );

    final response = await http
        .get(uri, headers: {'Content-Type': 'application/json'})
        .timeout(AppConfig.requestTimeout);

    if (response.statusCode != 200) {
      throw ApiException(
        'Failed to check status',
        statusCode: response.statusCode,
        body: response.body,
      );
    }

    final Map<String, dynamic> json = jsonDecode(response.body);

    if (json['status'] != 'success') {
      throw ApiException(json['message'] ?? 'Unknown error');
    }

    return TransactionStatus.fromJson(json['data']);
  }
}

// ====================================================================
// Exception
// ====================================================================

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final String? body;

  ApiException(this.message, {this.statusCode, this.body});

  @override
  String toString() =>
      'ApiException($statusCode): $message${body != null ? '\n$body' : ''}';
}
