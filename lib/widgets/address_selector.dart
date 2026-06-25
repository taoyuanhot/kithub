import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';

import '../data/services/address_service.dart';
import 'kithub_ui.dart';

class AddressSelector extends StatelessWidget {
  const AddressSelector({
    super.key,
    required this.userId,
    required this.addressService,
    required this.selectedAddressId,
    required this.onSelected,
    this.onManageAddresses,
  });

  final String userId;
  final AddressService addressService;
  final String? selectedAddressId;
  final ValueChanged<QueryDocumentSnapshot<Map<String, dynamic>>> onSelected;
  final VoidCallback? onManageAddresses;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: addressService.watchUserAddresses(userId),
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

        return CupertinoListSection.insetGrouped(
          margin: KithubUi.sectionMargin,
          backgroundColor: CupertinoColors.secondarySystemGroupedBackground,
          decoration: KithubUi.sectionDecoration(context),
          header: Text('Saved Address', style: KithubUi.titleStyle(context)),
          footer: const Text(
            'Manage saved addresses in Profile. The selected address is copied into this item.',
          ),
          children: [
            if (snapshot.hasError)
              CupertinoListTile(
                title: const Text('Could not load addresses'),
                subtitle: Text('${snapshot.error}'),
              ),
            if (!snapshot.hasData)
              const CupertinoListTile(title: Text('Loading addresses...')),
            if (snapshot.hasData && addresses.isEmpty)
              CupertinoListTile(
                leading: const Icon(CupertinoIcons.location_slash),
                title: const Text('No saved addresses'),
                subtitle: const Text('Add an address before creating items.'),
                trailing: onManageAddresses == null
                    ? null
                    : const Icon(CupertinoIcons.chevron_forward),
                onTap: onManageAddresses,
              ),
            if (snapshot.hasData && addresses.isNotEmpty)
              CupertinoListTile(
                leading: const Icon(CupertinoIcons.gear),
                title: const Text('Manage Addresses'),
                trailing: const Icon(CupertinoIcons.chevron_forward),
                onTap: onManageAddresses,
              ),
            for (final address in addresses)
              CupertinoListTile(
                leading: Icon(
                  address.id == selectedAddressId
                      ? CupertinoIcons.check_mark_circled_solid
                      : CupertinoIcons.location,
                  color: address.id == selectedAddressId
                      ? CupertinoColors.activeBlue
                      : null,
                ),
                title: Text(address.data()['label'] as String? ?? 'Address'),
                subtitle: Text(
                  address.data()['public_address_text'] as String? ?? '',
                ),
                onTap: () => onSelected(address),
              ),
          ],
        );
      },
    );
  }
}
