import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../models/provider_model.dart';
import 'webview_screen.dart';
import 'success_screen.dart';

class PaymentScreen extends StatefulWidget {
  const PaymentScreen({super.key});

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _amountController = TextEditingController();

  final ApiService _apiService = ApiService();

  List<PaymentProvider> _providers = [];
  PaymentProvider? _selectedProvider;
  bool _loadingProviders = true;
  bool _processingPayment = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _fetchProviders();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _fetchProviders() async {
    setState(() {
      _loadingProviders = true;
      _errorMessage = null;
    });

    try {
      final providers = await _apiService.fetchProviders();
      setState(() {
        _providers = providers;
        _loadingProviders = false;
        if (providers.isNotEmpty) {
          _selectedProvider = providers.first;
        }
      });
    } on ApiException catch (e) {
      setState(() {
        _loadingProviders = false;
        _errorMessage = e.message;
      });
    } catch (e) {
      setState(() {
        _loadingProviders = false;
        _errorMessage = 'Failed to load providers: $e';
      });
    }
  }

  Future<void> _handlePay() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedProvider == null) {
      _showSnackBar('Please select a payment provider');
      return;
    }

    setState(() {
      _processingPayment = true;
      _errorMessage = null;
    });

    try {
      final response = await _apiService.createOrder(
        customerName: _nameController.text.trim(),
        customerEmail: _emailController.text.trim(),
        amount: double.parse(_amountController.text.trim()),
        currency: 'INR',
        providerCode: _selectedProvider!.code,
      );

      if (!mounted) return;

      final result = await Navigator.push<String>(
        context,
        MaterialPageRoute(
          builder: (_) => WebViewScreen(paymentResponse: response),
        ),
      );

      if (!mounted) return;

      if (result == 'success') {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => SuccessScreen(
              transactionId: response.transactionId,
              reference: response.reference,
              amount: double.parse(_amountController.text.trim()),
              currency: 'INR',
              providerCode: _selectedProvider!.code,
            ),
          ),
        );
      } else if (result == 'cancelled') {
        _showSnackBar('Payment was cancelled');
      } else {
        _showSnackBar('Payment flow interrupted');
      }
    } on ApiException catch (e) {
      setState(() => _errorMessage = e.message);
    } catch (e) {
      setState(() => _errorMessage = 'Error: $e');
    } finally {
      if (mounted) {
        setState(() => _processingPayment = false);
      }
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Payment'),
        centerTitle: true,
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        colorScheme.primary,
                        colorScheme.primary.withValues(alpha: 0.8),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.payment_rounded,
                        size: 48,
                        color: colorScheme.onPrimary,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Secure Payment',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Enter your details to proceed',
                        style: TextStyle(
                          fontSize: 14,
                          color: colorScheme.onPrimary.withValues(alpha: 0.8),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Error banner
                if (_errorMessage != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: colorScheme.errorContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.error_outline,
                          color: colorScheme.onErrorContainer,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _errorMessage!,
                            style: TextStyle(
                              color: colorScheme.onErrorContainer,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, size: 18),
                          onPressed: () => setState(() => _errorMessage = null),
                          color: colorScheme.onErrorContainer,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // Customer Name
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Customer Name',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                  textCapitalization: TextCapitalization.words,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Name is required';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Email
                TextFormField(
                  controller: _emailController,
                  decoration: const InputDecoration(
                    labelText: 'Email Address',
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                  keyboardType: TextInputType.emailAddress,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Email is required';
                    }
                    if (!RegExp(r'^[^@]+@[^@]+\.[^@]+$').hasMatch(value)) {
                      return 'Enter a valid email';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Amount
                TextFormField(
                  controller: _amountController,
                  decoration: const InputDecoration(
                    labelText: 'Amount (INR)',
                    prefixIcon: Icon(Icons.currency_rupee),
                  ),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Amount is required';
                    }
                    final num = double.tryParse(value.trim());
                    if (num == null || num <= 0) {
                      return 'Enter a valid amount greater than 0';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Provider dropdown
                _buildProviderDropdown(colorScheme),
                const SizedBox(height: 28),

                // Pay button
                ElevatedButton(
                  onPressed: _processingPayment ? null : _handlePay,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colorScheme.primary,
                    foregroundColor: colorScheme.onPrimary,
                  ),
                  child: _processingPayment
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Pay Now'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProviderDropdown(ColorScheme colorScheme) {
    if (_loadingProviders) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(12),
          color: Colors.grey.shade50,
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              height: 18,
              width: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: 12),
            Text('Loading providers...'),
          ],
        ),
      );
    }

    if (_providers.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          border: Border.all(color: colorScheme.error),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(Icons.warning_amber, color: colorScheme.error),
            const SizedBox(width: 8),
            const Expanded(child: Text('No payment providers available')),
            TextButton(onPressed: _fetchProviders, child: const Text('Retry')),
          ],
        ),
      );
    }

    return DropdownButtonFormField<PaymentProvider>(
      initialValue: _selectedProvider,
      decoration: const InputDecoration(
        labelText: 'Payment Provider',
        prefixIcon: Icon(Icons.account_balance_wallet_outlined),
      ),
      items: _providers.map((provider) {
        return DropdownMenuItem<PaymentProvider>(
          value: provider,
          child: Text(provider.displayName),
        );
      }).toList(),
      onChanged: (value) => setState(() => _selectedProvider = value),
      validator: (value) {
        if (value == null) return 'Please select a provider';
        return null;
      },
    );
  }
}
