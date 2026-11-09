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
    const border = OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
        borderSide: BorderSide(color: CampnesiaColors.border));
    return TextField(
      controller: _controller,
      onChanged: _store.setSearchQuery,
      onSubmitted: widget.onSubmitted,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: 'Cari tenda, carrier, atau alat camping',
        hintStyle: const TextStyle(fontSize: 13, color: CampnesiaColors.muted),
        prefixIcon: const Icon(Icons.search, color: CampnesiaColors.muted),
        suffixIcon: query.isEmpty
            ? null
            : IconButton(
                tooltip: 'Hapus pencarian',
                onPressed: () => _store.setSearchQuery(''),
                icon: const Icon(Icons.close, size: 18)),
        filled: true,
        fillColor: CampnesiaColors.surface,
        contentPadding:
            const EdgeInsets.symmetric(vertical: 15, horizontal: 16),
        enabledBorder: border,
        border: border,
        focusedBorder: border.copyWith(
            borderSide:
                const BorderSide(color: CampnesiaColors.primary, width: 1.5)),
      ),
    );
  }
}
