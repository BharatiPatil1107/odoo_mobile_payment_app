class PaymentResponse {
  final int saleOrderId;
  final String saleOrderName;
  final int? invoiceId;
  final int transactionId;
  final String reference;
  final String providerCode;
  final String paymentUrl;
  final String paymentPageUrl;
  final String formMethod;
  final Map<String, dynamic> formFields;
  final Map<String, dynamic> processingValues;

  PaymentResponse({
    required this.saleOrderId,
    required this.saleOrderName,
    required this.invoiceId,
    required this.transactionId,
    required this.reference,
    required this.providerCode,
    required this.paymentUrl,
    required this.paymentPageUrl,
    required this.formMethod,
    required this.formFields,
    required this.processingValues,
  });

  factory PaymentResponse.fromJson(Map<String, dynamic> json) {
    return PaymentResponse(
      saleOrderId: json['sale_order_id'] ?? 0,
      saleOrderName: json['sale_order_name'] ?? '',
      invoiceId: json['invoice_id'],
      transactionId: json['transaction_id'] ?? 0,
      reference: json['reference'] ?? '',
      providerCode: json['provider_code'] ?? '',
      paymentUrl: json['payment_url'] ?? '',
      paymentPageUrl: json['payment_page_url'] ?? '',
      formMethod: json['form_method'] ?? 'POST',
      formFields: Map<String, dynamic>.from(json['form_fields'] ?? {}),
      processingValues:
          Map<String, dynamic>.from(json['processing_values'] ?? {}),
    );
  }

  bool get hasFormFields => formFields.isNotEmpty && paymentUrl.isNotEmpty;
}

class TransactionStatus {
  final int transactionId;
  final String reference;
  final String state;
  final String stateMessage;
  final String providerReference;
  final double amount;
  final String currency;

  TransactionStatus({
    required this.transactionId,
    required this.reference,
    required this.state,
    required this.stateMessage,
    required this.providerReference,
    required this.amount,
    required this.currency,
  });

  factory TransactionStatus.fromJson(Map<String, dynamic> json) {
    return TransactionStatus(
      transactionId: json['transaction_id'] ?? 0,
      reference: json['reference'] ?? '',
      state: json['state'] ?? 'draft',
      stateMessage: json['state_message'] ?? '',
      providerReference: json['provider_reference'] ?? '',
      amount: (json['amount'] ?? 0).toDouble(),
      currency: json['currency'] ?? '',
    );
  }

  bool get isDone => state == 'done';
  bool get isPending => state == 'pending';
  bool get isAuthorized => state == 'authorized';
  bool get isCancelled => state == 'cancel';
  bool get isError => state == 'error';
  bool get isDraft => state == 'draft';

  String get displayState {
    switch (state) {
      case 'draft':
        return 'Draft';
      case 'pending':
        return 'Pending';
      case 'authorized':
        return 'Authorized';
      case 'done':
        return 'Confirmed';
      case 'cancel':
        return 'Cancelled';
      case 'error':
        return 'Error';
      default:
        return state;
    }
  }
}
