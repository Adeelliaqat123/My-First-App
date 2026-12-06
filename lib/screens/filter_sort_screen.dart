import 'package:flutter/material.dart';

import '../data/demo_store.dart';
import '../widgets/brand_ui.dart';
import '../widgets/reference_ui.dart';

class CatalogFilter {
  const CatalogFilter({
    this.category = 'All',
    this.sort = 'Newest',
    this.range = const RangeValues(0, 15000),
    this.size,
  });
  final String category, sort;
  final RangeValues range;
  final String? size;
  bool accepts(DemoProduct p) =>
      (category == 'All' || p.category == category) &&
      p.amount >= range.start &&
      (range.end == 15000 || p.amount <= range.end) &&
      (size == null || p.sizes.contains(size));
  int get count =>
      (category == 'All' ? 0 : 1) +
      (range.start == 0 && range.end == 15000 ? 0 : 1) +
      (size == null ? 0 : 1);
}

class FilterSortScreen extends StatefulWidget {
  const FilterSortScreen({
    super.key,
    required this.initial,
    required this.products,
  });
  final CatalogFilter initial;
  final List<DemoProduct> products;
  @override
  State<FilterSortScreen> createState() => _FilterSortScreenState();
}

class _FilterSortScreenState extends State<FilterSortScreen> {
  late String _category = widget.initial.category, _sort = widget.initial.sort;
  late RangeValues _range = widget.initial.range;
  late String? _size = widget.initial.size;
  CatalogFilter get filter => CatalogFilter(
    category: _category,
    sort: _sort,
    range: _range,
    size: _size,
  );
  Widget chips(
    List<String> options,
    String? selected,
    void Function(String) choose,
  ) => Wrap(
    spacing: 8,
    runSpacing: 6,
    children: options
        .map(
          (v) => ChoiceChip(
            label: Text(v, style: const TextStyle(fontSize: 12)),
            selected: v == selected,
            onSelected: (_) => setState(() => choose(v)),
          ),
        )
        .toList(),
  );
  @override
  Widget build(BuildContext context) => SafeArea(
    child: SizedBox(
      height: MediaQuery.sizeOf(context).height * .88,
      child: Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 38,
            height: 4,
            decoration: BoxDecoration(
              color: AndazColors.line,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 12, 12, 0),
            child: Row(
              children: [
                const Expanded(
                  child: EditorialHeading('Filter & sort', size: 30),
                ),
                TextButton(
                  onPressed: () => setState(() {
                    _category = 'All';
                    _sort = 'Newest';
                    _range = const RangeValues(0, 15000);
                    _size = null;
                  }),
                  child: const Text('Reset all'),
                ),
                IconButton(
                  tooltip: 'Close filters',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const ReferenceLabel('Sort by'),
                  chips(
                    ['Newest', 'Price: low to high', 'Price: high to low'],
                    _sort,
                    (v) => _sort = v,
                  ),
                  const SizedBox(height: 10),
                  const Divider(),
                  const ReferenceLabel('Category'),
                  chips(
                    ['All', 'Women', 'Men', 'Kids'],
                    _category,
                    (v) => _category = v,
                  ),
                  const SizedBox(height: 10),
                  const Divider(),
                  const ReferenceLabel('Price range (PKR)'),
                  RangeSlider(
                    values: _range,
                    min: 0,
                    max: 15000,
                    divisions: 60,
                    labels: RangeLabels(
                      formatPrice(_range.start.round()),
                      _range.end == 15000
                          ? 'No limit'
                          : formatPrice(_range.end.round()),
                    ),
                    onChanged: (v) => setState(() => _range = v),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: ReferencePanel(
                          child: Text(
                            'Min  ${formatPrice(_range.start.round())}',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: ReferencePanel(
                          child: Text(
                            _range.end == 15000
                                ? 'Max  No limit'
                                : 'Max  ${formatPrice(_range.end.round())}',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const ReferenceLabel('Size'),
                  chips(
                    [
                      'XS',
                      'S',
                      'M',
                      'L',
                      'XL',
                      '4-5Y',
                      '6-7Y',
                      '8-9Y',
                      '10-11Y',
                    ],
                    _size,
                    (v) => _size = _size == v ? null : v,
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
          ReferenceFooter(
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context, filter),
                child: Text(
                  'Show ${widget.products.where(filter.accepts).length} results',
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
