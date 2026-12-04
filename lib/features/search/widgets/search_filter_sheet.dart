import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/scale.dart';
import '../../../shared/widgets/app_bottom_sheet.dart';
import '../../../shared/widgets/app_button_size.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/secondary_button.dart';
import '../data/search_query.dart';

// l10n-keys: "Ships Today", "Curated", "Selection 1688", "Ships in 24 hrs", "Ships in 48 hrs"
String _optionLabel(SearchFilterOption option) => option.label.tr();

Future<void> showSearchFilterSheet(
  BuildContext context, {
  required SearchRefinements current,
  required bool showKeywordFilters,
  required ValueChanged<SearchRefinements> onChanged,
}) => showAppBottomSheet<void>(
  context,
  showHandle: false,
  topRadius: 22,
  maxHeight: 640,
  builder: (_) => SearchFilterSheet(
    initial: current,
    showKeywordFilters: showKeywordFilters,
    onChanged: onChanged,
  ),
);

/// Every choice is a draft until Confirm; dismissing the sheet discards it.
/// Reset clears the price range and chips. The price sort lives in the sort
/// bar, so the sheet leaves it unchanged.
class SearchFilterSheet extends StatefulWidget {
  const SearchFilterSheet({
    super.key,
    required this.initial,
    required this.showKeywordFilters,
    required this.onChanged,
  });

  final SearchRefinements initial;
  final bool showKeywordFilters;
  final ValueChanged<SearchRefinements> onChanged;

  @override
  State<SearchFilterSheet> createState() => _SearchFilterSheetState();
}

class _SearchFilterSheetState extends State<SearchFilterSheet> {
  late final TextEditingController _min = TextEditingController(
    text: widget.initial.priceStart,
  );
  late final TextEditingController _max = TextEditingController(
    text: widget.initial.priceEnd,
  );
  late SearchRefinements _refinements = widget.initial;

  @override
  void dispose() {
    _min.dispose();
    _max.dispose();
    super.dispose();
  }

  void _draft(SearchRefinements refinements) =>
      setState(() => _refinements = refinements);

  void _closeWith(SearchRefinements refinements) {
    widget.onChanged(refinements);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: EdgeInsetsDirectional.fromSTEB(16.w, 16.w, 16.w, 12.w),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: AppColors.borderHairline)),
          ),
          child: Text(
            'Filter'.tr(),
            style: TextStyle(
              fontSize: 16.sp,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
        ),
        Flexible(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(16.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Label('Price'.tr()),
                SizedBox(height: 8.w),
                Row(
                  children: [
                    Expanded(
                      child: _PriceField(
                        controller: _min,
                        hint: 'Minimum Price'.tr(),
                      ),
                    ),
                    SizedBox(
                      width: 12.w,
                      child: const Divider(
                        height: 1,
                        thickness: 1,
                        color: Color(0xFFD6DCE3),
                      ),
                    ),
                    Expanded(
                      child: _PriceField(
                        controller: _max,
                        hint: 'Maximum Price'.tr(),
                      ),
                    ),
                  ],
                ),
                if (widget.showKeywordFilters) ...[
                  SizedBox(height: 18.w),
                  _Label('Service Guarantee'.tr()),
                  SizedBox(height: 8.w),
                  Wrap(
                    spacing: 8.w,
                    runSpacing: 8.w,
                    children: [
                      for (final option in searchFilterOptions)
                        _Chip(
                          label: _optionLabel(option),
                          selected: _refinements.filters.contains(option.value),
                          onTap: () =>
                              _draft(_refinements.toggleFilter(option.value)),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
        Container(
          padding: EdgeInsetsDirectional.fromSTEB(16.w, 8.w, 16.w, 0),
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: AppColors.borderHairline)),
          ),
          child: Row(
            children: [
              Expanded(
                child: SecondaryButton(
                  label: 'Reset'.tr(),
                  size: AppButtonSize.pill,
                  weight: FontWeight.w400,
                  onPressed: () =>
                      _closeWith(SearchRefinements(sort: widget.initial.sort)),
                ),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: PrimaryButton(
                  label: 'Confirm'.tr(),
                  onPressed: () => _closeWith(
                    _refinements.withPriceInputs(_min.text, _max.text),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(fontSize: 13.sp, color: const Color(0xFF666666)),
  );
}

class _PriceField extends StatelessWidget {
  const _PriceField({required this.controller, required this.hint});

  final TextEditingController controller;
  final String hint;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      textAlign: TextAlign.center,
      textAlignVertical: TextAlignVertical.center,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      cursorColor: AppColors.primary,
      style: TextStyle(fontSize: 14.sp, color: AppColors.ink),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(fontSize: 14.sp, color: AppColors.subtle),
        isDense: true,
        filled: true,
        fillColor: const Color(0xFFF3F3F5),
        constraints: const BoxConstraints(minHeight: 48),
        contentPadding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 34),
          padding: EdgeInsets.symmetric(horizontal: 14.w),
          decoration: BoxDecoration(
            color: selected ? const Color(0xFFFFF1EF) : AppColors.background,
            borderRadius: BorderRadius.circular(17),
            border: Border.all(
              color: selected ? AppColors.primary : const Color(0xFFE6E8EB),
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Center(
            widthFactor: 1,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12.sp,
                fontWeight: FontWeight.w500,
                color: selected ? AppColors.primary : const Color(0xFF4A4F57),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
