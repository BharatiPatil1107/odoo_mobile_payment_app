class PaymentProvider {
  final int id;
  final String name;
  final String code;
  final String state;
  final int companyId;
  final List<PaymentMethod> paymentMethods;

  PaymentProvider({
    required this.id,
    required this.name,
    required this.code,
    required this.state,
    required this.companyId,
    required this.paymentMethods,
  });

  factory PaymentProvider.fromJson(Map<String, dynamic> json) {
    final methods = (json['payment_methods'] as List<dynamic>?)
            ?.map((e) => PaymentMethod.fromJson(e))
            .toList() ??
        [];

    return PaymentProvider(
      id: json['id'] ?? 0,
      name: json['name'] ?? '',
      code: json['code'] ?? '',
      state: json['state'] ?? '',
      companyId: json['company_id'] ?? 0,
      paymentMethods: methods,
    );
  }

  String get displayName {
    final suffix = state == 'test' ? ' (Test)' : '';
    return '$name$suffix';
  }
}

class PaymentMethod {
  final int id;
  final String name;
  final String code;

  PaymentMethod({
    required this.id,
    required this.name,
    required this.code,
  });

  factory PaymentMethod.fromJson(Map<String, dynamic> json) {
    return PaymentMethod(
      id: json['id'] ?? 0,
      name: json['name'] ?? '',
      code: json['code'] ?? '',
    );
  }
}
