import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../constants.dart';
import '../../../helper/global_state.dart';

class SearchField extends StatefulWidget {
  const SearchField({super.key, this.onSubmitted});
  final ValueChanged<String>? onSubmitted;
  @override
  State<SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<SearchField> {
  late final TextEditingController _controller;
  late final GlobalState _store;

  @override
  void initState() {
    super.initState();
    _store = context.read<GlobalState>();
    _controller = TextEditingController(text: _store.searchQuery);
    _store.addListener(_sync);
  }

  void _sync() {
    if (_controller.text != _store.searchQuery) {
      _controller.value = TextEditingValue(
          text: _store.searchQuery,
          selection:
              TextSelection.collapsed(offset: _store.searchQuery.length));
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
    final query = context.watch<GlobalState>().searchQuery;
    final border = OutlineInputBorder(
        borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none);
    return TextField(
      controller: _controller,
      style: Theme.of(context).textTheme.bodyMedium,
      onChanged: _store.setSearchQuery,
      onSubmitted: widget.onSubmitted,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        isDense: true,
        constraints: const BoxConstraints(minHeight: 48),
        hintText: 'Cari destinasi, perlengkapan, atau panduan camping...',
        hintStyle: Theme.of(context).textTheme.bodySmall,
        prefixIcon:
            const Icon(Icons.search, size: 22, color: CampnesiaColors.primary),
        prefixIconConstraints:
            const BoxConstraints(minWidth: 48, minHeight: 48),
        suffixIconConstraints:
            const BoxConstraints(minWidth: 48, minHeight: 48),
        suffixIcon: query.isEmpty
            ? null
            : IconButton(
                tooltip: 'Hapus pencarian',
                onPressed: () => _store.setSearchQuery(''),
                icon: const Icon(Icons.close, size: 18)),
        filled: true,
        fillColor: CampnesiaColors.panel,
        contentPadding: EdgeInsets.symmetric(
            vertical: context.layout.space(3),
            horizontal: context.layout.space(4)),
        enabledBorder: border,
        border: border,
        focusedBorder: border.copyWith(
            borderSide:
                const BorderSide(color: CampnesiaColors.primary, width: 1.5)),
      ),
    );
  }
}
