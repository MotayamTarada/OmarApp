import 'package:flutter/material.dart';

import '../../core/formatting.dart';
import '../../core/l10n/l10n.dart';
import '../../core/money.dart';
import '../shared/billing_widgets.dart' show lineUnitLabel;

/// Units and item types of offer and invoice lines (offer_items / invoice_items).
const lineUnits = ['m2', 'm', 'stueck', 'std', 'pauschal'];
const lineTypes = ['leistung', 'material', 'sonstiges'];

/// One editable line. Owns its text controllers.
class LineDraft {
  LineDraft({String description = '', String quantity = '1', String price = '', this.unit = 'stueck', this.type = 'leistung', this.serviceId})
      : description = TextEditingController(text: description),
        quantity = TextEditingController(text: quantity),
        price = TextEditingController(text: price);

  final TextEditingController description;
  final TextEditingController quantity;
  final TextEditingController price;
  String unit;
  String type;
  int? serviceId;
  final Key key = UniqueKey();

  int? get quantityHundredths => OfferMath.parseHundredths(quantity.text);
  int? get priceCents => OfferMath.parseHundredths(price.text);
  int get lineTotal {
    final q = quantityHundredths;
    final p = priceCents;
    return q == null || p == null ? 0 : OfferMath.lineTotal(q, p);
  }

  void dispose() {
    description.dispose();
    quantity.dispose();
    price.dispose();
  }
}


/// Client-side checks with the server's rules (OfferValidator), keyed like its errors.
Map<String, String> lineDraftErrors(AppLocalizations l10n, List<LineDraft> items) {
  final errors = <String, String>{};
  if (items.isEmpty) errors['items'] = l10n.builderNeedItem;
  for (var i = 0; i < items.length; i++) {
    final item = items[i];
    if (item.description.text.trim().isEmpty) errors['items.$i.description'] = l10n.validationRequired;
    final q = item.quantityHundredths;
    if (q == null) {
      errors['items.$i.quantity'] = l10n.builderInvalidNumber;
    } else if (q <= 0) {
      errors['items.$i.quantity'] = l10n.builderPositive;
    }
    if (item.priceCents == null) errors['items.$i.unit_price'] = l10n.builderInvalidNumber;
  }
  return errors;
}

/// The API body of valid lines.
List<Map<String, Object?>> lineDraftsJson(List<LineDraft> items) => [
      for (final item in items)
        {
          'description': item.description.text.trim(),
          'quantity': item.quantityHundredths! / 100,
          'unit': item.unit,
          'unit_price': item.priceCents! / 100,
          'item_type': item.type,
          'service_id': ?item.serviceId,
        },
    ];

class LineItemEditor extends StatelessWidget {
  const LineItemEditor({
    super.key,
    required this.index,
    required this.item,
    required this.services,
    required this.units,
    required this.types,
    required this.errors,
    required this.onChanged,
    required this.onRemove,
  });

  final int index;
  final LineDraft item;
  final Map<int, String> services;
  final List<String> units;
  final List<String> types;
  final Map<String, String> errors;
  final VoidCallback onChanged;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final typeLabels = {'leistung': l10n.builderTypeService, 'material': l10n.builderTypeMaterial, 'sonstiges': l10n.builderTypeOther};
    String? err(String field) => errors['items.$index.$field'];

    return Card(
      key: ValueKey('item-$index'),
      semanticContainer: false,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final narrow = constraints.maxWidth < 560;
            double w(double wide) => narrow ? constraints.maxWidth : wide;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(l10n.builderItem(index + 1), style: Theme.of(context).textTheme.titleSmall)),
                    Text(
                      l10n.builderLineTotal(formatEuro(item.lineTotal)),
                      key: ValueKey('line-total-$index'),
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    if (onRemove != null)
                      IconButton(
                        tooltip: l10n.builderRemoveItem(index + 1),
                        onPressed: onRemove,
                        icon: const Icon(Icons.delete_outline),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(
                  key: ValueKey('item-$index-description'),
                  controller: item.description,
                  maxLength: 500,
                  decoration: InputDecoration(labelText: l10n.builderDescription, errorText: err('description'), counterText: ''),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    SizedBox(
                      width: w(120),
                      child: TextField(
                        key: ValueKey('item-$index-quantity'),
                        controller: item.quantity,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: InputDecoration(labelText: l10n.builderQuantity, errorText: err('quantity'), errorMaxLines: 3),
                      ),
                    ),
                    SizedBox(
                      width: w(130),
                      child: DropdownButtonFormField<String>(
                        key: ValueKey('item-$index-unit'),
                        initialValue: item.unit,
                        isExpanded: true,
                        decoration: InputDecoration(labelText: l10n.builderUnit, errorText: err('unit')),
                        items: [for (final u in units) DropdownMenuItem(value: u, child: Text(lineUnitLabel(l10n, u)))],
                        onChanged: (v) {
                          item.unit = v ?? item.unit;
                          onChanged();
                        },
                      ),
                    ),
                    SizedBox(
                      width: w(150),
                      child: TextField(
                        key: ValueKey('item-$index-price'),
                        controller: item.price,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: InputDecoration(labelText: l10n.builderUnitPrice, errorText: err('unit_price'), errorMaxLines: 3),
                      ),
                    ),
                    SizedBox(
                      width: w(150),
                      child: DropdownButtonFormField<String>(
                        initialValue: item.type,
                        isExpanded: true,
                        decoration: InputDecoration(labelText: l10n.builderType, errorText: err('item_type')),
                        items: [for (final t in types) DropdownMenuItem(value: t, child: Text(typeLabels[t]!))],
                        onChanged: (v) => item.type = v ?? item.type,
                      ),
                    ),
                    if (services.isNotEmpty)
                      SizedBox(
                        width: w(240),
                        child: DropdownButtonFormField<int?>(
                          initialValue: item.serviceId,
                          isExpanded: true,
                          decoration: InputDecoration(labelText: l10n.builderService, errorText: err('service_id')),
                          items: [
                            DropdownMenuItem<int?>(value: null, child: Text(l10n.builderNoService)),
                            for (final MapEntry(key: id, value: name) in services.entries)
                              DropdownMenuItem<int?>(value: id, child: Text(name, overflow: TextOverflow.ellipsis)),
                          ],
                          onChanged: (v) => item.serviceId = v,
                        ),
                      ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
