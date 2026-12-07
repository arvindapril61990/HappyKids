import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'firebase_options.dart';
import 'sample_catalog.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const HappyKidsApp());
}

class HappyKidsApp extends StatelessWidget {
  const HappyKidsApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'HappyKids',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFF28C45)),
          scaffoldBackgroundColor: const Color(0xFFFFFBF7),
          useMaterial3: true,
          appBarTheme: const AppBarTheme(
            backgroundColor: Color(0xFFFFFBF7),
            surfaceTintColor: Colors.transparent,
          ),
        ),
        home: const AuthGate(),
      );
}

final db = FirebaseFirestore.instance;
final auth = FirebaseAuth.instance;

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: auth.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingPage();
        }
        if (snapshot.data == null) return const LoginPage();
        return RoleGate(uid: snapshot.data!.uid);
      },
    );
  }
}

class RoleGate extends StatelessWidget {
  final String uid;
  const RoleGate({super.key, required this.uid});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: db.collection('users').doc(uid).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingPage();
        }
        if (!snapshot.hasData || !snapshot.data!.exists) {
          return ProfileRepairPage(uid: uid);
        }
        final data = snapshot.data!.data()!;
        final role = data['role'] as String? ?? 'customer';
        if (role == 'admin') return const AdminHome();
        if (role == 'seller') return SellerHome(userData: data);
        return CustomerHome(userData: data);
      },
    );
  }
}

class LoadingPage extends StatelessWidget {
  const LoadingPage({super.key});
  @override
  Widget build(BuildContext context) => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final formKey = GlobalKey<FormState>();
  final name = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  String role = 'customer';
  bool creating = false;
  bool busy = false;
  String? error;

  Future<void> submit() async {
    if (!formKey.currentState!.validate()) return;
    setState(() { busy = true; error = null; });
    try {
      if (creating) {
        final credential = await auth.createUserWithEmailAndPassword(
          email: email.text.trim(),
          password: password.text,
        );
        await db.collection('users').doc(credential.user!.uid).set({
          'name': name.text.trim(),
          'email': email.text.trim(),
          'role': role, // Public registration intentionally cannot create admins.
          'createdAt': FieldValue.serverTimestamp(),
          'active': true,
        });
      } else {
        await auth.signInWithEmailAndPassword(
          email: email.text.trim(),
          password: password.text,
        );
      }
    } on FirebaseAuthException catch (e) {
      setState(() => error = e.message ?? e.code);
    } catch (e) {
      setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    name.dispose(); email.dispose(); password.dispose(); super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Form(
                key: formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Icon(Icons.toys_rounded, size: 62, color: Color(0xFFF28C45)),
                    const SizedBox(height: 10),
                    const Text('HappyKids', textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900)),
                    const Text('A little joy in every order',
                        textAlign: TextAlign.center, style: TextStyle(color: Colors.black54)),
                    const SizedBox(height: 28),
                    Text(creating ? 'Create your account' : 'Welcome back',
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                    if (creating) ...[
                      const SizedBox(height: 12),
                      TextFormField(controller: name, decoration: const InputDecoration(labelText: 'Full name', border: OutlineInputBorder()),
                        validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter your name' : null),
                      const SizedBox(height: 12),
                    ],
                    const SizedBox(height: 12),
                    TextFormField(controller: email, keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(labelText: 'Email', border: OutlineInputBorder()),
                      validator: (v) => (v == null || !v.contains('@')) ? 'Enter a valid email' : null),
                    const SizedBox(height: 12),
                    TextFormField(controller: password, obscureText: true,
                      decoration: const InputDecoration(labelText: 'Password (minimum 6 characters)', border: OutlineInputBorder()),
                      validator: (v) => (v == null || v.length < 6) ? 'Use at least 6 characters' : null),
                    if (creating) ...[
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: role,
                        decoration: const InputDecoration(labelText: 'Account type', border: OutlineInputBorder()),
                        items: const [
                          DropdownMenuItem(value: 'customer', child: Text('Customer')),
                          DropdownMenuItem(value: 'seller', child: Text('Seller')),
                        ],
                        onChanged: (v) => setState(() => role = v ?? 'customer'),
                      ),
                      const Padding(
                        padding: EdgeInsets.only(top: 8),
                        child: Text('Seller accounts may require admin approval before selling.',
                            style: TextStyle(fontSize: 12, color: Colors.black54)),
                      ),
                    ],
                    if (error != null) Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(error!, style: const TextStyle(color: Colors.red)),
                    ),
                    const SizedBox(height: 18),
                    FilledButton(
                      onPressed: busy ? null : submit,
                      child: busy ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                          : Text(creating ? 'Create account' : 'Login'),
                    ),
                    TextButton(
                      onPressed: busy ? null : () => setState(() { creating = !creating; error = null; }),
                      child: Text(creating ? 'Already registered? Login' : 'New here? Create an account'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}

class ProfileRepairPage extends StatelessWidget {
  final String uid;
  const ProfileRepairPage({super.key, required this.uid});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Complete account setup')),
    body: Center(child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Text('Your user profile is missing. Create a customer profile to continue.'),
        const SizedBox(height: 16),
        FilledButton(onPressed: () async {
          await db.collection('users').doc(uid).set({
            'name': auth.currentUser?.displayName ?? 'HappyKids user',
            'email': auth.currentUser?.email ?? '',
            'role': 'customer',
            'active': true,
            'createdAt': FieldValue.serverTimestamp(),
          });
        }, child: const Text('Create customer profile')),
        TextButton(onPressed: () => auth.signOut(), child: const Text('Logout')),
      ]),
    )),
  );
}

class CustomerHome extends StatefulWidget {
  final Map<String, dynamic> userData;
  const CustomerHome({super.key, required this.userData});
  @override
  State<CustomerHome> createState() => _CustomerHomeState();
}

class _CustomerHomeState extends State<CustomerHome> {
  final Map<String, int> cart = {};
  String search = '';
  String category = 'All';
  int get count => cart.values.fold(0, (a, b) => a + b);

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('happykids', style: TextStyle(fontWeight: FontWeight.w900)),
      actions: [
        IconButton(onPressed: () => showOrders(context, customer: true), icon: const Icon(Icons.receipt_long_outlined), tooltip: 'My orders'),
        IconButton(onPressed: () => showProfile(context, widget.userData), icon: const Icon(Icons.person_outline), tooltip: 'Profile'),
        IconButton(onPressed: () => auth.signOut(), icon: const Icon(Icons.logout), tooltip: 'Logout'),
      ],
    ),
    body: Column(children: [
      Container(
        margin: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Color(0xFFFFE9D8), Color(0xFFFFF5E9)]),
          borderRadius: BorderRadius.circular(22),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Make every celebration\nextra joyful 🎉',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
          const SizedBox(height: 6),
          const Text('Thoughtful toys, gifts and return gifts for every occasion.'),
          const SizedBox(height: 12),
          TextField(
            onChanged: (v) => setState(() => search = v.toLowerCase()),
            decoration: InputDecoration(
              hintText: 'Search products',
              prefixIcon: const Icon(Icons.search),
              filled: true, fillColor: Colors.white,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
            ),
          ),
        ]),
      ),
      SizedBox(height: 46, child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: db.collection('products').where('status', isEqualTo: 'approved').snapshots(),
        builder: (context, snap) {
          final cats = <String>{'All'};
          for (final d in snap.data?.docs ?? []) { cats.add((d.data()['category'] ?? 'Other').toString()); }
          return ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12),
            children: cats.map((c) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: ChoiceChip(label: Text(c), selected: category == c,
                onSelected: (_) => setState(() => category = c)),
            )).toList());
        },
      )),
      Expanded(child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: db.collection('products').where('status', isEqualTo: 'approved').snapshots(),
        builder: (context, snap) {
          if (snap.hasError) return Center(child: Text('Could not load products: ${snap.error}'));
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final docs = snap.data!.docs.where((d) {
            final p = d.data();
            final matchesSearch = (p['name'] ?? '').toString().toLowerCase().contains(search) ||
                (p['category'] ?? '').toString().toLowerCase().contains(search);
            return matchesSearch && (category == 'All' || p['category'] == category);
          }).toList();
          if (docs.isEmpty) return const Center(child: Text('No approved products yet. Please check back soon.'));
          return GridView.builder(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2, crossAxisSpacing: 12, mainAxisSpacing: 12, childAspectRatio: .70),
            itemCount: docs.length,
            itemBuilder: (context, i) {
              final doc = docs[i]; final p = doc.data();
              return ProductCard(product: p, onAdd: () => setState(() => cart.update(doc.id, (n) => n + 1, ifAbsent: () => 1)));
            },
          );
        },
      )),
    ]),
    floatingActionButton: count == 0 ? null : FloatingActionButton.extended(
      onPressed: () => openCheckout(context),
      icon: const Icon(Icons.shopping_bag_outlined),
      label: Text('Cart ($count)'),
    ),
  );

  Future<void> openCheckout(BuildContext context) async {
    await showModalBottomSheet(context: context, isScrollControlled: true, useSafeArea: true,
      builder: (sheetContext) => CartSheet(cart: cart, onChanged: () => setState(() {})));
  }
}

class ProductCard extends StatelessWidget {
  final Map<String, dynamic> product;
  final VoidCallback onAdd;
  const ProductCard({super.key, required this.product, required this.onAdd});

  @override
  Widget build(BuildContext context) {
    final image = product['imageUrl'] as String?;
    final price = (product['price'] as num?)?.toDouble() ?? 0;
    return Card(
      clipBehavior: Clip.antiAlias, elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: const BorderSide(color: Color(0xFFF0E5DB))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(child: Container(color: const Color(0xFFFFF0E4),
          child: image == null || image.isEmpty
              ? Center(child: Text('${product['emoji'] ?? '🎁'}', style: const TextStyle(fontSize: 58)))
              : Image.network(image, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Center(child: Text('${product['emoji'] ?? '🎁'}', style: const TextStyle(fontSize: 58)))))),
        Padding(padding: const EdgeInsets.all(10), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${product['name'] ?? 'Product'}', maxLines: 1, overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w800)),
          Text('${product['category'] ?? 'Other'}', style: const TextStyle(color: Colors.black54, fontSize: 12)),
          Row(children: [
            Expanded(child: Text('₹${price.toStringAsFixed(price.truncateToDouble() == price ? 0 : 2)}',
                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17))),
            IconButton.filledTonal(onPressed: onAdd, icon: const Icon(Icons.add), visualDensity: VisualDensity.compact),
          ]),
        ])),
      ]),
    );
  }
}

class CartSheet extends StatefulWidget {
  final Map<String, int> cart;
  final VoidCallback onChanged;
  const CartSheet({super.key, required this.cart, required this.onChanged});
  @override
  State<CartSheet> createState() => _CartSheetState();
}

class _CartSheetState extends State<CartSheet> {
  bool placing = false;
  String address = '';
  double total = 0;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.of(context).viewInsets.bottom + 20),
    child: FutureBuilder<List<QueryDocumentSnapshot<Map<String, dynamic>>>>(
      future: _loadProducts(),
      builder: (context, snap) {
        if (!snap.hasData) return const SizedBox(height: 180, child: Center(child: CircularProgressIndicator()));
        final docs = snap.data!;
        total = 0;
        for (final d in docs) { total += ((d.data()['price'] as num?)?.toDouble() ?? 0) * (widget.cart[d.id] ?? 0); }
        return ListView(shrinkWrap: true, children: [
          Row(children: [
            const Expanded(child: Text('Your cart', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900))),
            IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
          ]),
          if (docs.isEmpty) const Padding(padding: EdgeInsets.all(20), child: Text('Your cart is empty.')),
          ...docs.map((d) {
            final p = d.data(); final qty = widget.cart[d.id] ?? 0;
            return ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('${p['name']}'),
              subtitle: Text('₹${p['price']} each'),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton(onPressed: () => setState(() {
                  if (qty <= 1) { widget.cart.remove(d.id); } else { widget.cart[d.id] = qty - 1; }
                  widget.onChanged();
                }), icon: const Icon(Icons.remove_circle_outline)),
                Text('$qty'),
                IconButton(onPressed: () => setState(() { widget.cart[d.id] = qty + 1; widget.onChanged(); }),
                    icon: const Icon(Icons.add_circle_outline)),
              ]),
            );
          }),
          const Divider(),
          TextField(onChanged: (v) => address = v,
            decoration: const InputDecoration(labelText: 'Delivery address', hintText: 'House, street, city, PIN code', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text('Subtotal', style: TextStyle(fontWeight: FontWeight.w700)),
            Text('₹${total.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.w900)),
          ]),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: docs.isEmpty || placing || address.trim().length < 8 ? null : () async {
              setState(() => placing = true);
              try {
                final batch = db.batch();
                final orderRef = db.collection('orders').doc();
                final items = docs.map((d) => {
                  'productId': d.id, 'name': d.data()['name'],
                  'price': d.data()['price'], 'quantity': widget.cart[d.id],
                  'sellerId': d.data()['sellerId'],
                }).toList();
                batch.set(orderRef, {
                  'customerId': auth.currentUser!.uid,
                  'sellerIds': items.map((item) => item['sellerId']).whereType<String>().toSet().toList(),
                  'customerEmail': auth.currentUser!.email,
                  'items': items,
                  'total': total,
                  'address': address.trim(),
                  'status': 'placed',
                  'paymentStatus': 'pending',
                  'createdAt': FieldValue.serverTimestamp(),
                });
                await batch.commit();
                widget.cart.clear(); widget.onChanged();
                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Order placed successfully. Payment is not enabled yet.')));
                }
              } catch (e) {
                if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not place order: $e')));
              } finally { if (mounted) setState(() => placing = false); }
            },
            child: placing ? const CircularProgressIndicator() : const Text('Place order (pay later)'),
          ),
          const Text('Online payment is not connected in this version.', textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Colors.black54)),
        ]);
      },
    ),
  );

  Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>> _loadProducts() async {
    if (widget.cart.isEmpty) return [];
    final result = await db.collection('products').where(FieldPath.documentId, whereIn: widget.cart.keys.toList()).get();
    return result.docs;
  }
}

class SellerHome extends StatelessWidget {
  final Map<String, dynamic> userData;
  const SellerHome({super.key, required this.userData});

  @override
  Widget build(BuildContext context) {
    final uid = auth.currentUser!.uid;
    return Scaffold(
      appBar: AppBar(title: const Text('Seller dashboard'), actions: [
        IconButton(onPressed: () => showProfile(context, userData), icon: const Icon(Icons.settings_outlined)),
        IconButton(onPressed: () => auth.signOut(), icon: const Icon(Icons.logout)),
      ]),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProductEditor())),
        icon: const Icon(Icons.add), label: const Text('Add product')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text('Hello, ${userData['name'] ?? 'Seller'}', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
        const SizedBox(height: 12),
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: db.collection('products').where('sellerId', isEqualTo: uid).snapshots(),
          builder: (context, snap) {
            final docs = snap.data?.docs ?? [];
            return Row(children: [
              _StatCard(label: 'My products', value: '${docs.length}', icon: Icons.inventory_2_outlined),
              const SizedBox(width: 10),
              _StatCard(label: 'Pending review', value: '${docs.where((d) => d.data()['status'] == 'pending').length}', icon: Icons.hourglass_empty),
            ]);
          },
        ),
        const SizedBox(height: 20),
        const Text('My products', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: db.collection('products').where('sellerId', isEqualTo: uid).snapshots(),
          builder: (context, snap) {
            if (!snap.hasData) return const Center(child: CircularProgressIndicator());
            if (snap.data!.docs.isEmpty) return const Padding(padding: EdgeInsets.all(20), child: Text('You have not added products yet.'));
            return Column(children: snap.data!.docs.map((d) {
              final p = d.data();
              return Card(child: ListTile(
                leading: const CircleAvatar(child: Icon(Icons.toys_outlined)),
                title: Text('${p['name']}'),
                subtitle: Text('₹${p['price']} • ${p['status']}'),
                trailing: PopupMenuButton<String>(
                  onSelected: (v) async {
                    if (v == 'edit') {
                      Navigator.push(context, MaterialPageRoute(builder: (_) => ProductEditor(productId: d.id, existing: p)));
                    } else if (v == 'delete') {
                      await db.collection('products').doc(d.id).delete();
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'edit', child: Text('Edit')),
                    PopupMenuItem(value: 'delete', child: Text('Delete')),
                  ],
                ),
              ));
            }).toList());
          },
        ),
        const SizedBox(height: 18),
        const Text('Orders containing your products', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
        SellerOrders(uid: uid),
      ]),
    );
  }
}

class SellerOrders extends StatelessWidget {
  final String uid;
  const SellerOrders({super.key, required this.uid});
  @override
  Widget build(BuildContext context) => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
    stream: db.collection('orders').where('sellerIds', arrayContains: uid)
        .orderBy('createdAt', descending: true).snapshots(),
    builder: (context, snap) {
      if (snap.hasError) return Text('Could not load seller orders: ${snap.error}');
      if (!snap.hasData) return const Center(child: CircularProgressIndicator());
      final orders = snap.data!.docs;
      if (orders.isEmpty) return const Text('No orders yet.');
      return Column(children: orders.map((d) => OrderTile(doc: d, sellerId: uid)).toList());
    },
  );
}

class OrderTile extends StatelessWidget {
  final QueryDocumentSnapshot<Map<String, dynamic>> doc;
  final String? sellerId;
  const OrderTile({super.key, required this.doc, this.sellerId});
  @override
  Widget build(BuildContext context) {
    final o = doc.data();
    final items = (o['items'] as List<dynamic>? ?? []).where((i) => sellerId == null || i['sellerId'] == sellerId).toList();
    return Card(child: ExpansionTile(
      title: Text('Order ${doc.id.substring(0, 6)} • ${o['status'] ?? 'placed'}'),
      subtitle: Text('Total ₹${o['total'] ?? 0} • ${o['customerEmail'] ?? ''}'),
      children: [
        ...items.map((i) => ListTile(title: Text('${i['name']}'), subtitle: Text('Qty ${i['quantity']} • ₹${i['price']}'))),
        if (sellerId != null)
          Padding(padding: const EdgeInsets.all(12), child: Wrap(spacing: 8, children: [
            for (final s in ['confirmed', 'shipped', 'delivered'])
              OutlinedButton(onPressed: () => db.collection('orders').doc(doc.id).update({'status': s}),
                  child: Text(s)),
          ])),
      ],
    ));
  }
}

class ProductEditor extends StatefulWidget {
  final String? productId;
  final Map<String, dynamic>? existing;
  const ProductEditor({super.key, this.productId, this.existing});
  @override
  State<ProductEditor> createState() => _ProductEditorState();
}

class _ProductEditorState extends State<ProductEditor> {
  final name = TextEditingController();
  final category = TextEditingController();
  final price = TextEditingController();
  final description = TextEditingController();
  XFile? photo;
  bool saving = false;

  @override
  void initState() {
    super.initState();
    final p = widget.existing;
    if (p != null) {
      name.text = p['name'] ?? ''; category.text = p['category'] ?? '';
      price.text = '${p['price'] ?? ''}'; description.text = p['description'] ?? '';
    }
  }

  @override
  void dispose() { name.dispose(); category.dispose(); price.dispose(); description.dispose(); super.dispose(); }

  Future<void> save() async {
    final parsedPrice = double.tryParse(price.text.trim());
    if (name.text.trim().isEmpty || category.text.trim().isEmpty || parsedPrice == null || parsedPrice <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter product name, category and a valid price.')));
      return;
    }
    setState(() => saving = true);
    try {
      String imageUrl = widget.existing?['imageUrl'] ?? '';
      final id = widget.productId ?? db.collection('products').doc().id;
      if (photo != null) {
        final ref = FirebaseStorage.instance.ref('products/${auth.currentUser!.uid}/$id.jpg');
        await ref.putData(await photo!.readAsBytes());
        imageUrl = await ref.getDownloadURL();
      }
      await db.collection('products').doc(id).set({
        'name': name.text.trim(),
        'category': category.text.trim(),
        'price': parsedPrice,
        'description': description.text.trim(),
        'imageUrl': imageUrl,
        'sellerId': auth.currentUser!.uid,
        'status': widget.productId == null ? 'pending' : (widget.existing?['status'] ?? 'pending'),
        'updatedAt': FieldValue.serverTimestamp(),
        if (widget.productId == null) 'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      if (mounted) { Navigator.pop(context); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Product saved. New products await admin approval.'))); }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Save failed: $e')));
    } finally { if (mounted) setState(() => saving = false); }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.productId == null ? 'Add product' : 'Edit product')),
    body: ListView(padding: const EdgeInsets.all(20), children: [
      if (photo != null) Text('Selected photo: ${photo!.name}'),
      OutlinedButton.icon(onPressed: () async {
        final picked = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 80);
        if (picked != null) setState(() => photo = picked);
      }, icon: const Icon(Icons.photo_library_outlined), label: const Text('Choose product photo')),
      const SizedBox(height: 12),
      TextField(controller: name, decoration: const InputDecoration(labelText: 'Product name', border: OutlineInputBorder())),
      const SizedBox(height: 12),
      TextField(controller: category, decoration: const InputDecoration(labelText: 'Category', hintText: 'Toys, Stationery, Gifts', border: OutlineInputBorder())),
      const SizedBox(height: 12),
      TextField(controller: price, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Price (₹)', border: OutlineInputBorder())),
      const SizedBox(height: 12),
      TextField(controller: description, maxLines: 3, decoration: const InputDecoration(labelText: 'Description', border: OutlineInputBorder())),
      const SizedBox(height: 20),
      FilledButton(onPressed: saving ? null : save, child: saving ? const CircularProgressIndicator() : const Text('Save product')),
    ]),
  );
}

class AdminHome extends StatelessWidget {
  const AdminHome({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('HappyKids Admin')),
    body: DefaultTabController(length: 4, child: Column(children: [
      const TabBar(isScrollable: true, tabs: [
        Tab(text: 'Overview'), Tab(text: 'Products'), Tab(text: 'Users'), Tab(text: 'Orders'),
      ]),
      Expanded(child: TabBarView(children: [
        _AdminOverview(),
        _AdminProducts(),
        _AdminUsers(),
        _AdminOrders(),
      ])),
    ])),
    floatingActionButton: FloatingActionButton.small(onPressed: () => auth.signOut(), child: const Icon(Icons.logout)),
  );
}

class _AdminOverview extends StatelessWidget {
  @override
  Widget build(BuildContext context) => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
    stream: db.collection('orders').snapshots(),
    builder: (context, orders) => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: db.collection('users').snapshots(),
      builder: (context, users) => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: db.collection('products').snapshots(),
        builder: (context, products) => ListView(padding: const EdgeInsets.all(16), children: [
          const Text('Marketplace overview', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
          const SizedBox(height: 14),
          Wrap(spacing: 10, runSpacing: 10, children: [
            _StatCard(label: 'Orders', value: '${orders.data?.docs.length ?? 0}', icon: Icons.receipt_long),
            _StatCard(label: 'Users', value: '${users.data?.docs.length ?? 0}', icon: Icons.people),
            _StatCard(label: 'Products', value: '${products.data?.docs.length ?? 0}', icon: Icons.inventory),
            _StatCard(label: 'Pending products', value: '${products.data?.docs.where((d) => d.data()['status'] == 'pending').length ?? 0}', icon: Icons.pending_actions),
          ]),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () async {
              try {
                final count = await seedHappyKidsSampleProducts();
                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('$count sample products added to the catalogue.')),
                );
              } catch (e) {
                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Could not add sample products: $e')),
                );
              }
            },
            icon: const Icon(Icons.auto_awesome),
            label: const Text('Load 100 sample products'),
          ),
          const SizedBox(height: 8),
          const Text('Sample products are marked as sample items. They are for catalogue testing only; add real seller listings before launch.',
            style: TextStyle(color: Colors.black54)),
          const SizedBox(height: 12),
          const Text('Use the tabs to review products, users and orders.', style: TextStyle(color: Colors.black54)),
        ]),
      ),
    ),
  );
}

class _AdminProducts extends StatelessWidget {
  @override
  Widget build(BuildContext context) => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
    stream: db.collection('products').snapshots(),
    builder: (context, snap) {
      if (!snap.hasData) return const Center(child: CircularProgressIndicator());
      return ListView(children: snap.data!.docs.map((d) {
        final p = d.data();
        return Card(child: ListTile(
          title: Text('${p['name']}'),
          subtitle: Text('₹${p['price']} • ${p['status']} • Seller ${('${p['sellerId']}').substring(0, 6)}'),
          trailing: PopupMenuButton<String>(
            onSelected: (v) async {
              if (v == 'approve') await d.reference.update({'status': 'approved'});
              if (v == 'reject') await d.reference.update({'status': 'rejected'});
              if (v == 'delete') await d.reference.delete();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'approve', child: Text('Approve')),
              PopupMenuItem(value: 'reject', child: Text('Reject')),
              PopupMenuItem(value: 'delete', child: Text('Delete')),
            ],
          ),
        ));
      }).toList());
    },
  );
}

class _AdminUsers extends StatelessWidget {
  @override
  Widget build(BuildContext context) => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
    stream: db.collection('users').snapshots(),
    builder: (context, snap) {
      if (!snap.hasData) return const Center(child: CircularProgressIndicator());
      return ListView(children: snap.data!.docs.map((d) {
        final u = d.data();
        return Card(child: ListTile(
          title: Text('${u['name'] ?? 'User'}'),
          subtitle: Text('${u['email'] ?? ''} • ${u['role'] ?? 'customer'}'),
          trailing: PopupMenuButton<String>(
            onSelected: (v) async {
              if (d.id == auth.currentUser!.uid) return;
              await d.reference.update({'role': v});
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'customer', child: Text('Set customer')),
              PopupMenuItem(value: 'seller', child: Text('Set seller')),
              PopupMenuItem(value: 'admin', child: Text('Set admin')),
            ],
          ),
        ));
      }).toList());
    },
  );
}

class _AdminOrders extends StatelessWidget {
  @override
  Widget build(BuildContext context) => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
    stream: db.collection('orders').orderBy('createdAt', descending: true).snapshots(),
    builder: (context, snap) {
      if (!snap.hasData) return const Center(child: CircularProgressIndicator());
      return ListView(children: snap.data!.docs.map((d) => OrderTile(doc: d)).toList());
    },
  );
}

class _StatCard extends StatelessWidget {
  final String label, value;
  final IconData icon;
  const _StatCard({required this.label, required this.value, required this.icon});
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 155,
    child: Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, color: const Color(0xFFF28C45)),
      const SizedBox(height: 8),
      Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
      Text(label, style: const TextStyle(color: Colors.black54)),
    ]))),
  );
}

void showOrders(BuildContext context, {required bool customer}) {
  final uid = auth.currentUser!.uid;
  showModalBottomSheet(context: context, isScrollControlled: true, useSafeArea: true,
    builder: (_) => SizedBox(height: MediaQuery.of(context).size.height * .8,
      child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: db.collection('orders').where('customerId', isEqualTo: uid).orderBy('createdAt', descending: true).snapshots(),
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          if (snap.data!.docs.isEmpty) return const Center(child: Text('No orders yet.'));
          return ListView(padding: const EdgeInsets.all(16), children: [
            const Text('My orders', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            ...snap.data!.docs.map((d) => OrderTile(doc: d)),
          ]);
        },
      )),
  );
}

void showProfile(BuildContext context, Map<String, dynamic> data) {
  showModalBottomSheet(context: context, useSafeArea: true, builder: (_) => Padding(
    padding: const EdgeInsets.all(24),
    child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Account settings', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
      const SizedBox(height: 12),
      Text('Name: ${data['name'] ?? ''}'),
      Text('Email: ${data['email'] ?? auth.currentUser?.email ?? ''}'),
      Text('Role: ${data['role'] ?? 'customer'}'),
      const SizedBox(height: 16),
      OutlinedButton.icon(onPressed: () async { Navigator.pop(context); await auth.signOut(); },
        icon: const Icon(Icons.logout), label: const Text('Logout')),
    ]),
  ));
}
