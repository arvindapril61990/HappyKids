import 'package:flutter/material.dart';

void main() => runApp(const HappyKidsApp());

class HappyKidsApp extends StatelessWidget {
  const HappyKidsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'happykids',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFF28C45)),
        scaffoldBackgroundColor: const Color(0xFFFFFBF7),
        useMaterial3: true,
      ),
      home: const ShopHome(),
    );
  }
}

class Toy {
  final String name;
  final String category;
  final int price;
  final String emoji;
  const Toy(this.name, this.category, this.price, this.emoji);
}

const toys = <Toy>[
  Toy('Mini Toy Car', 'Vehicles', 10, '🚗'),
  Toy('Colour Pencil Set', 'Stationery', 20, '✏️'),
  Toy('Building Blocks', 'Learning Toys', 50, '🧱'),
  Toy('Gift Toy Set', 'Gift Sets', 100, '🎁'),
  Toy('Animal Figure', 'Learning Toys', 20, '🦁'),
  Toy('Mini Puzzle', 'Learning Toys', 50, '🧩'),
];

class ShopHome extends StatefulWidget {
  const ShopHome({super.key});

  @override
  State<ShopHome> createState() => _ShopHomeState();
}

class _ShopHomeState extends State<ShopHome> {
  final Map<Toy, int> cart = {};
  String selectedPrice = 'All';
  String pinCode = '';
  String eventName = '';
  String recipientName = '';
  DateTime? eventDate;
  bool giftPacking = false;

  List<Toy> get visibleToys => toys.where((toy) {
    if (selectedPrice == 'All') return true;
    return toy.price == int.parse(selectedPrice);
  }).toList();

  int get itemCount => cart.values.fold(0, (a, b) => a + b);
  int get subtotal => cart.entries.fold(0, (sum, e) => sum + e.key.price * e.value);

  void add(Toy toy) => setState(() => cart.update(toy, (n) => n + 1, ifAbsent: () => 1));
  void remove(Toy toy) => setState(() {
    final count = cart[toy] ?? 0;
    if (count <= 1) {
      cart.remove(toy);
    } else {
      cart[toy] = count - 1;
    }
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('happykids', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          IconButton(
            tooltip: 'Cart',
            onPressed: openCart,
            icon: Badge(label: Text('$itemCount'), child: const Icon(Icons.shopping_bag_outlined)),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: _hero()),
          SliverToBoxAdapter(child: _priceFilters()),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            sliver: SliverGrid(
              delegate: SliverChildBuilderDelegate(
                (context, index) => _toyCard(visibleToys[index]),
                childCount: visibleToys.length,
              ),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2, crossAxisSpacing: 12, mainAxisSpacing: 12,
                childAspectRatio: .76,
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: itemCount == 0 ? null : FloatingActionButton.extended(
        onPressed: openCart,
        icon: const Icon(Icons.shopping_bag_outlined),
        label: Text('Cart ($itemCount) • ₹$subtotal'),
      ),
    );
  }

  Widget _hero() => Container(
    margin: const EdgeInsets.all(16),
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      gradient: const LinearGradient(colors: [Color(0xFFFFE9D8), Color(0xFFFFF5E9)]),
      borderRadius: BorderRadius.circular(24),
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Make every celebration\nextra joyful 🎉',
        style: TextStyle(fontSize: 25, height: 1.15, fontWeight: FontWeight.w800)),
      const SizedBox(height: 8),
      const Text('Return gifts for birthdays, school events & more.'),
      const SizedBox(height: 14),
      TextField(
        decoration: InputDecoration(
          hintText: 'Enter delivery PIN code',
          prefixIcon: const Icon(Icons.location_on_outlined),
          filled: true, fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        ),
        keyboardType: TextInputType.number,
        maxLength: 6,
        onChanged: (v) => pinCode = v,
      ),
      const Text('Delivery availability and charges will be checked at checkout.',
        style: TextStyle(fontSize: 11, color: Colors.black54)),
    ]),
  );

  Widget _priceFilters() => SizedBox(
    height: 58,
    child: ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      scrollDirection: Axis.horizontal,
      children: ['All', '10', '20', '50', '100'].map((price) {
        final selected = selectedPrice == price;
        return Padding(
          padding: const EdgeInsets.only(right: 8),
          child: ChoiceChip(
            label: Text(price == 'All' ? 'All prices' : '₹$price'),
            selected: selected,
            onSelected: (_) => setState(() => selectedPrice = price),
          ),
        );
      }).toList(),
    ),
  );

  Widget _toyCard(Toy toy) => Card(
    clipBehavior: Clip.antiAlias,
    elevation: 0,
    shape: RoundedRectangleBorder(
      side: const BorderSide(color: Color(0xFFF0E5DB)),
      borderRadius: BorderRadius.circular(18),
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Expanded(
        child: Container(
          color: const Color(0xFFFFF0E4),
          child: Center(child: Text(toy.emoji, style: const TextStyle(fontSize: 58))),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(11, 9, 11, 10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(toy.name, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w700)),
          Text(toy.category, style: const TextStyle(color: Colors.black54, fontSize: 12)),
          const SizedBox(height: 5),
          Row(children: [
            Expanded(child: Text('₹${toy.price}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
            IconButton.filledTonal(
              visualDensity: VisualDensity.compact,
              onPressed: () => add(toy),
              icon: const Icon(Icons.add, size: 19),
            ),
          ]),
        ]),
      ),
    ]),
  );

  void openCart() {
    showModalBottomSheet(
      context: context, isScrollControlled: true, useSafeArea: true,
      builder: (context) => StatefulBuilder(builder: (context, setSheet) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: ListView(shrinkWrap: true, children: [
            Row(children: [
              const Expanded(child: Text('Your return-gift cart', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800))),
              IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
            ]),
            if (cart.isEmpty) const Padding(
              padding: EdgeInsets.all(24), child: Text('Your cart is empty. Add some toys to get started.'),
            ),
            ...cart.entries.map((entry) => ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(backgroundColor: const Color(0xFFFFF0E4), child: Text(entry.key.emoji)),
              title: Text(entry.key.name),
              subtitle: Text('₹${entry.key.price} each'),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton(onPressed: () { remove(entry.key); setSheet(() {}); }, icon: const Icon(Icons.remove_circle_outline)),
                Text('${entry.value}'),
                IconButton(onPressed: () { add(entry.key); setSheet(() {}); }, icon: const Icon(Icons.add_circle_outline)),
              ]),
            )),
            const Divider(),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Add gift packing'),
              subtitle: const Text('Packing price will be confirmed before payment'),
              value: giftPacking,
              onChanged: (v) { setState(() => giftPacking = v); setSheet(() {}); },
            ),
            TextField(
              decoration: const InputDecoration(labelText: 'Event / function name', hintText: 'e.g. Aarav’s birthday'),
              onChanged: (v) => eventName = v,
            ),
            TextField(
              decoration: const InputDecoration(labelText: 'Name for gift tag (optional)'),
              onChanged: (v) => recipientName = v,
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: DateTime.now().add(const Duration(days: 7)),
                  firstDate: DateTime.now(),
                  lastDate: DateTime.now().add(const Duration(days: 365)),
                );
                if (picked != null) setState(() => eventDate = picked);
                setSheet(() {});
              },
              icon: const Icon(Icons.calendar_month),
              label: Text(eventDate == null ? 'Choose event date' : 'Event date: ${eventDate!.day}/${eventDate!.month}/${eventDate!.year}'),
            ),
            const SizedBox(height: 12),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              const Text('Product subtotal', style: TextStyle(fontWeight: FontWeight.w600)),
              Text('₹$subtotal', style: const TextStyle(fontWeight: FontWeight.w800)),
            ]),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: cart.isEmpty ? null : () {
                Navigator.pop(context);
                showDialog(context: this.context, builder: (context) => AlertDialog(
                  title: const Text('Prototype checkout'),
                  content: const Text('This starter app demonstrates the shopping flow. Live orders, online payments, seller accounts, and courier booking must be connected before launch.'),
                  actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK'))],
                ));
              },
              child: const Text('Continue to checkout'),
            ),
          ]),
        );
      }),
    );
  }
}
