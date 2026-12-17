import 'dart:async';
import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../models/payment_response_model.dart';
import 'payment_screen.dart';

class SuccessScreen extends StatefulWidget {
  final int transactionId;
  final String reference;
  final double amount;
  final String currency;
  final String providerCode;

  const SuccessScreen({
    super.key,
    required this.transactionId,
    required this.reference,
    required this.amount,
    required this.currency,
    required this.providerCode,
  });

  @override
  State<SuccessScreen> createState() => _SuccessScreenState();
}

class _SuccessScreenState extends State<SuccessScreen>
    with SingleTickerProviderStateMixin {
  final ApiService _apiService = ApiService();

  TransactionStatus? _status;
  bool _loadingStatus = false;
  String? _statusError;
  Timer? _pollTimer;

  late AnimationController _animController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _scaleAnimation = CurvedAnimation(
      parent: _animController,
      curve: Curves.elasticOut,
    );
    _animController.forward();
    _checkStatus();
    _startPolling();
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _animController.dispose();
    super.dispose();
  }

  void _startPolling() {
    _pollTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (_status != null &&
          (_status!.isDone || _status!.isError || _status!.isCancelled)) {
        _pollTimer?.cancel();
        return;
      }
      _checkStatus();
    });
  }

  Future<void> _checkStatus() async {
    setState(() {
      _loadingStatus = true;
      _statusError = null;
    });

    try {
      final status = await _apiService.checkStatus(widget.transactionId);
      if (mounted) {
        setState(() {
          _status = status;
          _loadingStatus = false;
        });
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _statusError = e.message;
          _loadingStatus = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _statusError = 'Error: $e';
          _loadingStatus = false;
        });
      }
    }
  }

  void _goToNewPayment() {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const PaymentScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final state = _status?.state ?? 'pending';
    final isDone = state == 'paid' || state == 'authorized';
    final isError = state == 'error' || state == 'cancel';

    Color statusColor;
    IconData statusIcon;
    String statusTitle;
    String statusSubtitle;

    if (isDone) {
      statusColor = const Color(0xFF16a34a);
      statusIcon = Icons.check_circle_rounded;
      statusTitle = 'Payment Successful';
      statusSubtitle = 'Your transaction has been confirmed';
    } else if (isError) {
      statusColor = colorScheme.error;
      statusIcon = Icons.error_rounded;
      statusTitle = 'Payment Failed';
      statusSubtitle = _status?.stateMessage ?? 'Something went wrong';
    } else {
      statusColor = const Color(0xFFf59e0b);
      statusIcon = Icons.hourglass_top_rounded;
      statusTitle = 'Payment Processing';
      statusSubtitle = 'Please wait while we confirm your payment';
    }

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const SizedBox(height: 40),

              // Animated status icon
              ScaleTransition(
                scale: _scaleAnimation,
                child: Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(statusIcon, size: 56, color: statusColor),
                ),
              ),
              const SizedBox(height: 24),

              Text(
                statusTitle,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: statusColor,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                statusSubtitle,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
              ),
              const SizedBox(height: 32),

              // Transaction details card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    _detailRow(
                      'Amount',
                      '${widget.currency} ${widget.amount.toStringAsFixed(2)}',
                      bold: true,
                    ),
                    _divider(),
                    _detailRow('Reference', widget.reference),
                    _divider(),
                    _detailRow('Transaction ID', '#${widget.transactionId}'),
                    _divider(),
                    _detailRow('Provider', widget.providerCode.toUpperCase()),
                    _divider(),
                    _detailRow(
                      'Status',
                      _status?.displayState ?? 'Checking...',
                      valueColor: statusColor,
                    ),
                    if (_status?.providerReference.isNotEmpty == true) ...[
                      _divider(),
                      _detailRow('Provider Ref', _status!.providerReference),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Refresh status button
              OutlinedButton.icon(
                onPressed: _loadingStatus ? null : _checkStatus,
                icon: _loadingStatus
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh),
                label: Text(_loadingStatus ? 'Checking...' : 'Refresh Status'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),

              if (_statusError != null) ...[
                const SizedBox(height: 8),
                Text(
                  _statusError!,
                  style: TextStyle(color: colorScheme.error, fontSize: 12),
                ),
              ],

              const SizedBox(height: 16),

              // New payment button
              ElevatedButton.icon(
                onPressed: _goToNewPayment,
                icon: const Icon(Icons.add),
                label: const Text('New Payment'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: colorScheme.primary,
                  foregroundColor: colorScheme.onPrimary,
                  minimumSize: const Size(double.infinity, 52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _detailRow(
    String label,
    String value, {
    bool bold = false,
    Color? valueColor,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
          ),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                fontSize: 14,
                fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
                color: valueColor ?? Colors.black87,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _divider() {
    return Divider(height: 1, color: Colors.grey.shade200);
  }
}
