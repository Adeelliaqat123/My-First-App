import '../widgets/store_dialogs.dart';

import 'package:flutter/material.dart';

import '../data/demo_order.dart';
import '../data/demo_store.dart';
import '../widgets/brand_ui.dart';
import '../widgets/reference_ui.dart';
import '../widgets/shopping_ui.dart';
import '../widgets/order_ui.dart';
import 'order_confirmation_screen.dart';
import 'shop_screen.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key, required this.store});
  final DemoStore store;
  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(
    text:
        (widget.store.defaultDelivery ?? widget.store.lastDelivery)?.name ??
        widget.store.displayName,
  );
  late final _email = TextEditingController(
    text:
        (widget.store.defaultDelivery ?? widget.store.lastDelivery)?.email ??
        widget.store.email,
  );
  late final _phone = TextEditingController(
    text:
        (widget.store.defaultDelivery ?? widget.store.lastDelivery)?.phone ??
        widget.store.phone,
  );
  late final _line = TextEditingController(
    text:
        (widget.store.defaultDelivery ?? widget.store.lastDelivery)?.line ??
        widget.store.address,
  );
  late final _city = TextEditingController(
    text:
        (widget.store.defaultDelivery ?? widget.store.lastDelivery)?.city ?? '',
  );
  late final _postal = TextEditingController(
    text:
        (widget.store.defaultDelivery ?? widget.store.lastDelivery)
            ?.postalCode ??
        '',
  );
  late String? _province =
      (widget.store.defaultDelivery ?? widget.store.lastDelivery)?.province;
  bool _creating = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _line.dispose();
    _city.dispose();
    _postal.dispose();
    super.dispose();
  }

  Future<void> _chooseAddress() async {
    final address = await showSavedAddresses(
      context,
      widget.store,
      selectMode: true,
    );
    if (address == null || !mounted) return;
    _name.text = address.name;
    _email.text = address.email;
    _phone.text = address.phone;
    _line.text = address.line;
    _city.text = address.city;
    _postal.text = address.postalCode;
    setState(() => _province = address.province);
  }

  void _submit() {
    if (_creating || !_form.currentState!.validate()) return;
    setState(() {
      _creating = true;
      _error = null;
    });
    FocusScope.of(context).unfocus();
    try {
      final order = widget.store.createDemoOrder(
        DemoDeliveryAddress(
          name: _name.text.trim(),
          email: _email.text.trim(),
          phone: _phone.text.trim(),
          line: _line.text.trim(),
          city: _city.text.trim(),
          province: _province!,
          postalCode: _postal.text.trim(),
        ),
        express: _express,
      );
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) =>
              OrderConfirmationScreen(store: widget.store, order: order),
        ),
      );
    } on StateError {
      setState(() {
        _creating = false;
        _error = 'Your bag is empty. Add a style before continuing.';
      });
    } on ArgumentError {
      setState(() {
        _creating = false;
        _error = 'Please check your delivery details.';
      });
    }
  }

  Widget _field(
    String label,
    TextEditingController controller, {
    TextInputType? keyboard,
    int maxLength = 100,
    int maxLines = 1,
    String? hint,
    String? Function(String?)? validator,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: TextFormField(
      controller: controller,
      keyboardType: keyboard,
      maxLength: maxLength,
      maxLines: maxLines,
      textInputAction: TextInputAction.next,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        counterText: '',
      ),
      validator:
          validator ??
          (value) => value == null || value.trim().isEmpty
              ? 'Please enter ${label.toLowerCase()}'
              : null,
    ),
  );

  late int _step =
      (widget.store.defaultDelivery ?? widget.store.lastDelivery)?.isValid ==
          true
      ? 1
      : 0;
  bool _express = false;
  int get _shipping => widget.store.shipping + (_express ? 250 : 0);
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.store,
    builder: (context, _) => Scaffold(
      appBar: referenceAppBar('Checkout'),
      bottomNavigationBar: widget.store.cart.isEmpty
          ? null
          : ReferenceFooter(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Total (${widget.store.itemCount} items)',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AndazColors.muted,
                          ),
                        ),
                      ),
                      Text(
                        formatPrice(widget.store.subtotal + _shipping),
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 22,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton(
                    onPressed: _creating
                        ? null
                        : () {
                            if (!_form.currentState!.validate()) {
                              setState(() => _step = 0);
                              return;
                            }
                            if (_step < 2) {
                              setState(() => _step++);
                            } else {
                              _submit();
                            }
                          },
                    child: Text(_step < 2 ? 'Continue' : 'Place order'),
                  ),
                ],
              ),
            ),
      body: ShoppingBody(
        child: widget.store.cart.isEmpty && !_creating
            ? EmptyShoppingState(
                icon: Icons.shopping_bag_outlined,
                title: 'Your bag comes first',
                message: 'Choose a style before checkout.',
                action: 'Explore styles',
                onAction: () =>
                    openScreen(context, ShopScreen(store: widget.store)),
              )
            : Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: List.generate(
                        3,
                        (i) => Expanded(
                          child: InkWell(
                            onTap: () {
                              if (i == 0 || _form.currentState!.validate()) {
                                setState(() => _step = i);
                              }
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Column(
                                children: [
                                  CircleAvatar(
                                    radius: 14,
                                    backgroundColor: _step == i
                                        ? context.andazInk
                                        : context.andazLine,
                                    child: Text(
                                      '${i + 1}',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: _step == i
                                            ? context.andazSurface
                                            : AndazColors.muted,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 7),
                                  Text(
                                    ['Delivery', 'Payment', 'Review'][i],
                                    style: const TextStyle(fontSize: 11),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Offstage(
                      offstage: _step != 0,
                      child: ReferencePanel(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                const Expanded(
                                  child: EditorialHeading(
                                    'Delivery address',
                                    size: 25,
                                  ),
                                ),
                                TextButton(
                                  onPressed: _chooseAddress,
                                  child: const Text(
                                    'Saved',
                                    style: TextStyle(fontSize: 11),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            _field('Recipient name', _name, maxLength: 60),
                            _field(
                              'Email address',
                              _email,
                              keyboard: TextInputType.emailAddress,
                              validator: (v) =>
                                  RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                                      .hasMatch(v?.trim() ?? '')
                                  ? null
                                  : 'Please enter a valid email',
                            ),
                            _field(
                              'Mobile number',
                              _phone,
                              keyboard: TextInputType.phone,
                              maxLength: 20,
                              validator: (v) =>
                                  RegExp(r'^(?:\+92|0)3\d{9}$').hasMatch(
                                    (v ?? '').replaceAll(
                                      RegExp(r'[\s()-]'),
                                      '',
                                    ),
                                  )
                                  ? null
                                  : 'Use 03XXXXXXXXX or +923XXXXXXXXX',
                            ),
                            _field(
                              'Street address',
                              _line,
                              maxLines: 2,
                              maxLength: 250,
                              validator: (v) => (v?.trim().length ?? 0) >= 5
                                  ? null
                                  : 'Please enter a complete street address',
                            ),
                            _field('City', _city, maxLength: 60),
                            DropdownButtonFormField<String>(
                              key: ValueKey(_province),
                              initialValue: _province,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Province / territory',
                              ),
                              items:
                                  [
                                        'Punjab',
                                        'Sindh',
                                        'Khyber Pakhtunkhwa',
                                        'Balochistan',
                                        'Islamabad',
                                        'Azad Jammu & Kashmir',
                                        'Gilgit-Baltistan',
                                      ]
                                      .map(
                                        (v) => DropdownMenuItem(
                                          value: v,
                                          child: Text(
                                            v,
                                            style: const TextStyle(
                                              fontSize: 12,
                                            ),
                                          ),
                                        ),
                                      )
                                      .toList(),
                              onChanged: (v) => _province = v,
                              validator: (v) => v == null
                                  ? 'Select a province or territory'
                                  : null,
                            ),
                            const SizedBox(height: 16),
                            _field(
                              'Postal code (optional)',
                              _postal,
                              keyboard: TextInputType.number,
                              maxLength: 5,
                              validator: (v) =>
                                  v == null ||
                                      v.isEmpty ||
                                      RegExp(r'^\d{5}$').hasMatch(v)
                                  ? null
                                  : 'Use a 5-digit postal code',
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (_step > 0)
                      ReferencePanel(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              color: AndazColors.bronze,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _name.text,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 7),
                                  Text(
                                    '${_line.text}\n${_city.text}, $_province\n${_phone.text}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      height: 1.7,
                                      color: AndazColors.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            TextButton(
                              onPressed: () => setState(() => _step = 0),
                              child: const Text(
                                'Change',
                                style: TextStyle(fontSize: 11),
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 18),
                    const ReferenceLabel('Delivery option'),
                    _deliveryOption(
                      'Standard',
                      'Illustrative: 3–5 working days',
                      widget.store.shipping,
                      false,
                    ),
                    const SizedBox(height: 10),
                    _deliveryOption(
                      'Express',
                      'Illustrative: 1–2 working days',
                      widget.store.shipping + 250,
                      true,
                    ),
                    const ReferenceLabel('Payment method'),
                    ReferencePanel(
                      child: Row(
                        children: [
                          const Icon(
                            Icons.radio_button_checked,
                            color: AndazColors.bronze,
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Text(
                              'Cash on Delivery',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const Icon(Icons.payments_outlined),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    ReferencePanel(
                      child: InkWell(
                        onTap: () => previewMessage(
                          context,
                          'Online payments are not connected. Cash on Delivery is the available payment method.',
                        ),
                        child: const Row(
                          children: [
                            Icon(
                              Icons.radio_button_unchecked,
                              color: AndazColors.muted,
                            ),
                            SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Debit / credit card\nUnavailable · No online payment',
                                style: TextStyle(
                                  fontSize: 12,
                                  height: 1.8,
                                  color: AndazColors.muted,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (_step == 2) ...[
                      const ReferenceLabel('Order summary'),
                      ReferencePanel(
                        child: Column(
                          children: [
                            ...widget.store.cart.map(
                              (i) =>
                                  OrderItemRow(item: DemoOrderItem.fromCart(i)),
                            ),
                            OrderTotals(
                              subtotal: widget.store.subtotal,
                              shipping: _shipping,
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    const DemoOrderNotice(),
                    if (_error != null)
                      Text(
                        _error!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                  ],
                ),
              ),
      ),
    ),
  );
  Widget _deliveryOption(
    String title,
    String subtitle,
    int fee,
    bool express,
  ) => Material(
    color: _express == express
        ? AndazColors.gold.withValues(alpha: .10)
        : context.andazSurface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: BorderSide(
        color: _express == express ? context.andazInk : context.andazLine,
      ),
    ),
    child: InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => setState(() => _express = express),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(
              _express == express
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
              color: _express == express ? context.andazInk : AndazColors.muted,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 10,
                      color: AndazColors.muted,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              formatPrice(fee),
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    ),
  );
}
