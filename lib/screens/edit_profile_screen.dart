import 'package:flutter/material.dart';

import '../data/demo_store.dart';
import '../widgets/brand_ui.dart';
import '../widgets/reference_ui.dart';
import '../widgets/shopping_ui.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key, required this.store});
  final DemoStore store;
  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.store.displayName),
      _email = TextEditingController(text: widget.store.email),
      _phone = TextEditingController(text: widget.store.phone),
      _address = TextEditingController(text: widget.store.address);
  late String? _photo = widget.store.profileImage;
  @override
  void dispose() {
    for (final c in [_name, _email, _phone, _address]) {
      c.dispose();
    }
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    widget.store.updateProfile(
      name: _name.text.trim(),
      contactEmail: _email.text.trim(),
      contactPhone: _phone.text.trim(),
      deliveryAddress: _address.text.trim(),
    );
    widget.store.setProfileImage(_photo);
    Navigator.maybePop(context);
  }

  void _gallery() => showModalBottomSheet<void>(
    context: context,
    builder: (c) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const EditorialHeading('Choose a photo', size: 26),
            const SizedBox(height: 14),
            const Text(
              'Choose from available photos. No gallery permission or upload is requested.',
              style: TextStyle(fontSize: 11),
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 110,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: widget.store.products
                    .map(
                      (p) => GestureDetector(
                        onTap: () {
                          setState(() => _photo = p.image);
                          Navigator.pop(c);
                        },
                        child: Padding(
                          padding: const EdgeInsets.only(right: 12),
                          child: SizedBox(
                            width: 80,
                            child: FashionImage(p.image),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
          ],
        ),
      ),
    ),
  );
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: referenceAppBar('Edit profile'),
    bottomNavigationBar: ReferenceFooter(
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: _save,
          child: const Text('Save changes'),
        ),
      ),
    ),
    body: ShoppingBody(
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 12),
            Center(
              child: Stack(
                children: [
                  CircleAvatar(
                    radius: 46,
                    backgroundColor: AndazColors.line,
                    backgroundImage: _photo == null
                        ? null
                        : AssetImage(_photo!),
                    child: _photo == null
                        ? const Icon(
                            Icons.person_outline,
                            size: 38,
                            color: AndazColors.bronze,
                          )
                        : null,
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: CircleAvatar(
                      radius: 15,
                      backgroundColor: AndazColors.ink,
                      child: IconButton(
                        padding: EdgeInsets.zero,
                        tooltip: 'Choose photo',
                        onPressed: _gallery,
                        icon: const Icon(
                          Icons.camera_alt_outlined,
                          size: 16,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: () => previewMessage(
                    context,
                    'Camera capture is not connected. Gallery offers available photos.',
                  ),
                  icon: const Icon(Icons.camera_alt_outlined, size: 16),
                  label: const Text('Camera', style: TextStyle(fontSize: 11)),
                ),
                OutlinedButton.icon(
                  onPressed: _gallery,
                  icon: const Icon(Icons.photo_library_outlined, size: 16),
                  label: const Text('Gallery', style: TextStyle(fontSize: 11)),
                ),
                TextButton(
                  onPressed: () => setState(() => _photo = null),
                  child: const Text('Remove', style: TextStyle(fontSize: 11)),
                ),
              ],
            ),
            if (_photo != null)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text(
                  'Photo selected · No upload was performed',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 10, color: AndazColors.muted),
                ),
              ),
            const SizedBox(height: 18),
            const ReferenceLabel('Full name'),
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(hintText: 'Display name'),
              validator: (v) => v == null || v.trim().isEmpty
                  ? 'Please enter your name'
                  : null,
            ),
            const ReferenceLabel('Email address'),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(hintText: 'you@example.com'),
              validator: (v) =>
                  RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                      .hasMatch(v?.trim() ?? '')
                  ? null
                  : 'Please enter a valid email',
            ),
            const ReferenceLabel('Phone number'),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(hintText: 'Optional'),
              validator: (v) =>
                  v == null ||
                      v.trim().isEmpty ||
                      RegExp(r'^\+?[0-9 ()-]{7,20}$').hasMatch(v.trim())
                  ? null
                  : 'Please enter a valid phone number',
            ),
            const ReferenceLabel('Address note'),
            TextFormField(
              controller: _address,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'Optional address note',
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Manage delivery addresses separately in Saved addresses. Changes remain in this session.',
              style: TextStyle(
                fontSize: 11,
                height: 1.8,
                color: AndazColors.muted,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
