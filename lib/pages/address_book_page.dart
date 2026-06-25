import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';

import '../data/services/address_search_service.dart';
import '../data/services/address_service.dart';
import '../widgets/brand.dart';
import '../widgets/kithub_ui.dart';
import '../widgets/report_issue_button.dart';
import '../widgets/web_page_container.dart';

class AddressBookPage extends StatefulWidget {
  const AddressBookPage({super.key, required this.userId});

  final String userId;

  @override
  State<AddressBookPage> createState() => _AddressBookPageState();
}

class _AddressBookPageState extends State<AddressBookPage> {
  final _addressService = AddressService();
  final _searchService = AddressSearchService();
  final _labelController = TextEditingController();
  final _searchController = TextEditingController();
  final _addressController = TextEditingController();
  final _latitudeController = TextEditingController();
  final _longitudeController = TextEditingController();
  List<AddressSuggestion> _suggestions = const [];
  bool _isSaving = false;
  bool _isSearching = false;
  int _searchVersion = 0;
  String? _message;

  @override
  void dispose() {
    _labelController.dispose();
    _searchController.dispose();
    _addressController.dispose();
    _latitudeController.dispose();
    _longitudeController.dispose();
    super.dispose();
  }

  Future<void> _searchAddress(String query) async {
    final version = ++_searchVersion;
    if (!_searchService.isConfigured || query.trim().length < 3) {
      setState(() => _suggestions = const []);
      return;
    }

    setState(() {
      _isSearching = true;
      _message = null;
    });
    try {
      final suggestions = await _searchService.suggest(query);
      if (mounted && version == _searchVersion) {
        setState(() => _suggestions = suggestions);
      }
    } catch (error) {
      if (mounted && version == _searchVersion) {
        setState(() => _message = '$error');
      }
    } finally {
      if (mounted && version == _searchVersion) {
        setState(() => _isSearching = false);
      }
    }
  }

  Future<void> _selectSuggestion(AddressSuggestion suggestion) async {
    setState(() {
      _isSearching = true;
      _message = null;
    });
    try {
      final result = await _searchService.retrieve(suggestion);
      if (result == null) {
        return;
      }
      setState(() {
        _searchController.text = suggestion.name;
        _addressController.text = result.address;
        _latitudeController.text = result.latitude?.toString() ?? '';
        _longitudeController.text = result.longitude?.toString() ?? '';
        if (_labelController.text.trim().isEmpty) {
          _labelController.text = suggestion.name;
        }
        _suggestions = const [];
      });
    } catch (error) {
      setState(() => _message = '$error');
    } finally {
      if (mounted) {
        setState(() => _isSearching = false);
      }
    }
  }

  Future<void> _createAddress({bool isDefault = false}) async {
    setState(() {
      _isSaving = true;
      _message = null;
    });
    try {
      await _addressService.createAddress(
        userId: widget.userId,
        label: _labelController.text,
        addressText: _addressController.text,
        latitude: num.tryParse(_latitudeController.text.trim()),
        longitude: num.tryParse(_longitudeController.text.trim()),
        isDefault: isDefault,
      );
      _labelController.clear();
      _searchController.clear();
      _addressController.clear();
      _latitudeController.clear();
      _longitudeController.clear();
      setState(() => _message = 'Address saved.');
    } catch (error) {
      setState(() => _message = '$error');
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: const KithubNavTitle('Addresses'),
        trailing: ReportIssueButton(
          userId: widget.userId,
          pageName: 'Addresses',
        ),
      ),
      child: SafeArea(
        child: WebPageContainer(
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _addressService.watchUserAddresses(widget.userId),
            builder: (context, snapshot) {
              final addresses = [...(snapshot.data?.docs ?? const [])]
                ..sort((a, b) {
                  final aDefault = a.data()['is_default'] == true;
                  final bDefault = b.data()['is_default'] == true;
                  if (aDefault != bDefault) {
                    return aDefault ? -1 : 1;
                  }
                  return (a.data()['label'] as String? ?? '').compareTo(
                    b.data()['label'] as String? ?? '',
                  );
                });

              return ListView(
                children: [
                  CupertinoFormSection.insetGrouped(
                    margin: KithubUi.sectionMargin,
                    backgroundColor:
                        CupertinoColors.secondarySystemGroupedBackground,
                    decoration: KithubUi.sectionDecoration(context),
                    header: Text(
                      'New Address',
                      style: KithubUi.titleStyle(context),
                    ),
                    children: [
                      CupertinoTextFormFieldRow(
                        controller: _searchController,
                        prefix: const Text('Search'),
                        placeholder: _searchService.isConfigured
                            ? 'Search address'
                            : 'Run with MAPBOX_ACCESS_TOKEN',
                        onChanged: _searchAddress,
                      ),
                      if (_isSearching)
                        const CupertinoListTile(
                          leading: CupertinoActivityIndicator(),
                          title: Text('Searching addresses...'),
                        ),
                      if (!_searchService.isConfigured)
                        const CupertinoListTile(
                          leading: Icon(CupertinoIcons.location_slash),
                          title: Text('Mapbox token is not configured'),
                          subtitle: Text('Manual address entry still works.'),
                        ),
                      for (final suggestion in _suggestions)
                        CupertinoListTile(
                          leading: const Icon(CupertinoIcons.location),
                          title: Text(suggestion.name),
                          subtitle: Text(suggestion.displayAddress),
                          onTap: () => _selectSuggestion(suggestion),
                        ),
                      CupertinoTextFormFieldRow(
                        controller: _labelController,
                        prefix: const Text('Label'),
                        placeholder: 'Home, Studio, Office',
                      ),
                      CupertinoTextFormFieldRow(
                        controller: _addressController,
                        prefix: const Text('Address'),
                        placeholder: 'Full address or pickup area',
                      ),
                      CupertinoTextFormFieldRow(
                        controller: _latitudeController,
                        prefix: const Text('Lat'),
                        keyboardType: const TextInputType.numberWithOptions(
                          signed: true,
                          decimal: true,
                        ),
                      ),
                      CupertinoTextFormFieldRow(
                        controller: _longitudeController,
                        prefix: const Text('Lng'),
                        keyboardType: const TextInputType.numberWithOptions(
                          signed: true,
                          decimal: true,
                        ),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        Expanded(
                          child: CupertinoButton.filled(
                            onPressed: _isSaving
                                ? null
                                : () => _createAddress(),
                            child: const Text('Save Address'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: CupertinoButton(
                            onPressed: _isSaving
                                ? null
                                : () => _createAddress(isDefault: true),
                            child: const Text('Save as Default'),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_message != null) ...[
                    const SizedBox(height: 12),
                    Text(_message!, textAlign: TextAlign.center),
                  ],
                  CupertinoListSection.insetGrouped(
                    margin: KithubUi.sectionMargin,
                    backgroundColor:
                        CupertinoColors.secondarySystemGroupedBackground,
                    decoration: KithubUi.sectionDecoration(context),
                    header: Text(
                      'Saved Addresses',
                      style: KithubUi.titleStyle(context),
                    ),
                    footer: const Text(
                      'Public coordinates are rounded to 3 decimals before being stored on items.',
                    ),
                    children: [
                      if (snapshot.hasError)
                        CupertinoListTile(
                          title: const Text('Could not load addresses'),
                          subtitle: Text('${snapshot.error}'),
                        ),
                      if (!snapshot.hasData)
                        const CupertinoListTile(
                          title: Text('Loading addresses...'),
                        ),
                      if (snapshot.hasData && addresses.isEmpty)
                        const CupertinoListTile(
                          title: Text('No saved addresses'),
                        ),
                      for (final address in addresses)
                        CupertinoListTile(
                          leading: Icon(
                            address.data()['is_default'] == true
                                ? CupertinoIcons.check_mark_circled_solid
                                : CupertinoIcons.location,
                          ),
                          title: Text(
                            address.data()['label'] as String? ?? 'Address',
                          ),
                          subtitle: Text(
                            '${address.data()['address_text'] ?? ''}\n${address.data()['public_latitude'] ?? '-'}, ${address.data()['public_longitude'] ?? '-'}',
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              CupertinoButton(
                                padding: EdgeInsets.zero,
                                onPressed: () =>
                                    _addressService.setDefaultAddress(
                                      userId: widget.userId,
                                      addressId: address.id,
                                    ),
                                child: const Text('Default'),
                              ),
                              CupertinoButton(
                                padding: EdgeInsets.zero,
                                onPressed: () =>
                                    _addressService.deleteAddress(address.id),
                                child: const Icon(CupertinoIcons.delete),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
