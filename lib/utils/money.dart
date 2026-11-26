/// Whole-rupee prices avoid floating-point rounding in totals.
String money(int rupees) =>
    'Rs ${rupees.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')}';
