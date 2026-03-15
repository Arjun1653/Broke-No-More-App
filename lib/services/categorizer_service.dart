import '../models/expense.dart';

class CategorizerService {
  static final CategorizerService instance = CategorizerService._();
  CategorizerService._();

  /// Main entry — rule-based for now, fast and offline
  /// Can be swapped with on-device LLM later
  String categorize(String description, double amount) {
    final d = description.toLowerCase().trim();
    if (d.isEmpty) return 'Other';

    // Food
    if (_match(d, [
      'swiggy', 'zomato', 'food', 'eat', 'lunch', 'dinner', 'breakfast',
      'restaurant', 'cafe', 'hotel', 'dhaba', 'canteen', 'mess', 'thali',
      'pizza', 'burger', 'biryani', 'chai', 'tea', 'coffee', 'milk',
      'groceries', 'grocery', 'vegetables', 'sabzi', 'fruits', 'dmart',
      'bigbasket', 'blinkit', 'zepto', 'dunzo', 'instamart', 'snacks',
      'biscuit', 'chips', 'maggi', 'noodles', 'ice cream', 'lassi',
      'juice', 'bakery', 'bread', 'egg', 'chicken', 'mutton', 'fish',
      'paneer', 'dal', 'rice', 'roti', 'paratha', 'dosa', 'idli',
      'milkshake', 'shake', 'mcdonalds', 'kfc', 'dominos', 'subway',
      'mcd', 'starbucks', 'ccd', 'barista',
    ])) return 'Food';

    // Transport
    if (_match(d, [
      'uber', 'ola', 'rapido', 'metro', 'bus', 'auto', 'rickshaw',
      'petrol', 'fuel', 'diesel', 'cng', 'bunk', 'pump', 'filling',
      'train', 'irctc', 'flight', 'airline', 'airport', 'cab', 'taxi',
      'toll', 'parking', 'fastag', 'bike', 'activa', 'scooty',
      'transport', 'travel', 'redbus', 'makemytrip', 'indigo', 'spicejet',
      'honda', 'service', 'mechanic', 'puncture', 'tyre', 'oil change',
    ])) return 'Transport';

    // Shopping
    if (_match(d, [
      'amazon', 'flipkart', 'myntra', 'ajio', 'nykaa', 'meesho',
      'shopping', 'shop', 'store', 'mall', 'market', 'bazaar',
      'clothes', 'clothing', 'shirt', 'tshirt', 'jeans', 'pant',
      'shoes', 'footwear', 'sandal', 'slipper', 'sneaker',
      'bag', 'wallet', 'watch', 'glasses', 'accessories',
      'electronics', 'mobile', 'phone', 'laptop', 'earphone',
      'headphone', 'charger', 'cable', 'gadget', 'appliance',
      'decathlon', 'croma', 'reliance digital', 'vijay sales',
      'book', 'stationery', 'pen', 'notebook',
    ])) return 'Shopping';

    // Entertainment
    if (_match(d, [
      'netflix', 'prime', 'hotstar', 'disney', 'zee5', 'sonyliv',
      'spotify', 'gaana', 'jiosaavn', 'youtube premium',
      'movie', 'cinema', 'pvr', 'inox', 'bookmyshow',
      'concert', 'show', 'event', 'game', 'gaming', 'steam',
      'playstation', 'xbox', 'ludo', 'chess', 'cricket match',
      'amusement', 'theme park', 'zoo', 'museum',
    ])) return 'Entertainment';

    // Health
    if (_match(d, [
      'doctor', 'hospital', 'clinic', 'pharmacy', 'medicine', 'medical',
      'pharma', 'apollo', 'medplus', 'netmeds', '1mg', 'practo',
      'gym', 'fitness', 'yoga', 'zumba', 'cult', 'healthify',
      'protein', 'supplement', 'vitamin', 'tablet', 'syrup',
      'dentist', 'dental', 'eye', 'optician', 'lab test', 'blood test',
      'xray', 'scan', 'surgery', 'health', 'wellness',
    ])) return 'Health';

    // Utilities
    if (_match(d, [
      'electricity', 'electric', 'light bill', 'power bill',
      'water', 'gas', 'lpg', 'cylinder', 'indane', 'hp gas', 'bharatgas',
      'internet', 'wifi', 'broadband', 'jio fiber', 'airtel fiber',
      'mobile recharge', 'recharge', 'prepaid', 'postpaid', 'dth',
      'tata sky', 'dish tv', 'airtel tv', 'maintenance', 'society',
      'utility', 'bill payment',
    ])) return 'Utilities';

    // Rent
    if (_match(d, [
      'rent', 'pg', 'hostel', 'house', 'flat', 'apartment',
      'landlord', 'owner', 'accommodation', 'room', 'deposit',
    ])) return 'Rent';

    // Subscriptions
    if (_match(d, [
      'subscription', 'monthly', 'annual', 'yearly', 'premium',
      'membership', 'plan', 'icloud', 'google one', 'dropbox',
      'adobe', 'microsoft', 'office 365', 'canva',
    ])) return 'Subscriptions';

    // Amount-based hints
    if (amount >= 5000 && amount <= 30000) {
      if (_match(d, ['transfer', 'send', 'sent'])) return 'Other';
    }

    return 'Other';
  }

  bool _match(String text, List<String> keywords) {
    return keywords.any((k) => text.contains(k));
  }

  String getCategoryIcon(String category) {
    return kCategoryIcons[category] ?? '💸';
  }
}
