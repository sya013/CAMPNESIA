import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../constants.dart';
import '../../../helper/global_state.dart';

class SearchField extends StatefulWidget {
  const SearchField({super.key, this.onSubmitted, this.onChanged});

  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;

  @override
  State<SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<SearchField> {
  late final TextEditingController _controller;
  late final GlobalState _store;

  bool get isLocalSearch => widget.onChanged != null;

  @override
  void initState() {
    super.initState();

    _store = context.read<GlobalState>();

    _controller = TextEditingController(
      text: isLocalSearch ? '' : _store.searchQuery,
    );

    _store.addListener(_sync);
  }

  void _sync() {
    if (isLocalSearch) return;

    if (_controller.text != _store.searchQuery) {
      _controller.value = TextEditingValue(
        text: _store.searchQuery,
        selection: TextSelection.collapsed(offset: _store.searchQuery.length),
      );
    }
  }

  void _updateQuery(String value) {
    if (isLocalSearch) {
      setState(() {});
      widget.onChanged?.call(value);
    } else {
      _store.setSearchQuery(value);
    }
  }

  @override
  void dispose() {
    _store.removeListener(_sync);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = isLocalSearch
        ? _controller.text
        : context.watch<GlobalState>().searchQuery;

    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide.none,
    );

    return TextField(
      controller: _controller,
      style: Theme.of(context).textTheme.bodyMedium,
      onChanged: _updateQuery,
      onSubmitted: widget.onSubmitted,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        isDense: true,
        constraints: const BoxConstraints(minHeight: 48),
        hintText: 'Cari destinasi, perlengkapan, atau panduan camping...',
        hintStyle: Theme.of(context).textTheme.bodySmall,

        prefixIcon: IconButton(
          tooltip: 'Cari',
          icon: const Icon(
            Icons.search,
            size: 22,
            color: CampnesiaColors.primary,
          ),
          onPressed: () {
            FocusScope.of(context).unfocus();
            widget.onSubmitted?.call(_controller.text.trim());
          },
        ),

        prefixIconConstraints: const BoxConstraints(
          minWidth: 48,
          minHeight: 48,
        ),

        suffixIconConstraints: const BoxConstraints(
          minWidth: 48,
          minHeight: 48,
        ),

        suffixIcon: query.isEmpty
            ? null
            : IconButton(
                tooltip: 'Hapus pencarian',
                onPressed: () {
                  _controller.clear();
                  _updateQuery('');
                },
                icon: const Icon(Icons.close, size: 18),
              ),

        filled: true,
        fillColor: CampnesiaColors.panel,

        contentPadding: EdgeInsets.symmetric(
          vertical: context.layout.space(3),
          horizontal: context.layout.space(4),
        ),

        enabledBorder: border,
        border: border,

        focusedBorder: border.copyWith(
          borderSide: const BorderSide(
            color: CampnesiaColors.primary,
            width: 1.5,
          ),
        ),
      ),
    );
  }
}
