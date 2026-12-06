enum SaleKind {
  inventory,
  common,
}

class SaleLineDraft {
  const SaleLineDraft({
    required this.description,
    required this.quantity,
    required this.unitPriceCents,
    this.productId,
    required this.kind,
  }) : assert(quantity > 0),
       assert(unitPriceCents >= 0);

  final String description;
  final int quantity;
  final int unitPriceCents;
  final String? productId;
  final SaleKind kind;

  int get lineTotalCents => quantity * unitPriceCents;

  bool get tracksInventory => kind == SaleKind.inventory;
}
