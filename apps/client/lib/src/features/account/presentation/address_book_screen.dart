import 'package:durra_core/durra_core.dart';
import 'package:durra_ui/durra_ui.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../config/language/locale_keys.g.dart';
import '../../../core/shared/cubits/session/session_cubit.dart';
import '../../../core/shared/models/address_model.dart';
import '../../../core/widgets/address_fields.dart';
import '../../checkout/presentation/checkout_screen.dart';
import '../cubit/address_book_cubit.dart';

/// Saved addresses: default first, edit, make default, delete, add (up to the limit).
class AddressBookScreen extends StatelessWidget {
  const AddressBookScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      BlocProvider(create: (_) => AddressBookCubit()..load(), child: const _AddressBookView());
}

class _AddressBookView extends StatelessWidget {
  const _AddressBookView();

  Future<void> _edit(BuildContext context, [AddressModel? address]) async {
    final cubit = context.read<AddressBookCubit>();
    if (address == null && cubit.state.book.full) {
      MessageUtils.showSnackBar(
        LocaleKeys.web_account_addressLimit.tr(namedArgs: {'count': '${cubit.state.book.limit}'}),
        type: MessageType.warning,
      );
      return;
    }
    await Go.to(
      BlocProvider.value(
        value: cubit,
        child: AddressEditScreen(address: address),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Scaffold(
      backgroundColor: colors.page,
      appBar: AppBar(title: Text(LocaleKeys.web_account_addressesTitle.tr())),
      bottomNavigationBar: BlocBuilder<AddressBookCubit, AddressBookState>(
        buildWhen: (a, b) => a.status != b.status,
        builder: (context, state) => state.status.isSuccess
            ? DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.surface,
                  border: Border(top: BorderSide(color: colors.border)),
                ),
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(AppSize.gutter, 10, AppSize.gutter, 10),
                    child: DurraButton(
                      label: LocaleKeys.web_account_addressAdd.tr(),
                      icon: LucideIcons.plus,
                      size: DurraButtonSize.lg,
                      expand: true,
                      onPressed: () => _edit(context),
                    ),
                  ),
                ),
              )
            : const SizedBox.shrink(),
      ),
      body: BlocBuilder<AddressBookCubit, AddressBookState>(
        builder: (context, state) {
          final cubit = context.read<AddressBookCubit>();
          return switch (state.status) {
            BaseStatus.error => LoadFailedState(message: state.errorMessage, onRetry: cubit.load),
            BaseStatus.empty => EmptyState(
              icon: LucideIcons.mapPinned,
              message: LocaleKeys.web_account_addressesEmpty.tr(),
              actionLabel: LocaleKeys.web_account_addressAdd.tr(),
              onAction: () => _edit(context),
            ),
            BaseStatus.success => DurraRefresh(
              onRefresh: () => cubit.load(silent: true),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(AppSize.gutter, 8, AppSize.gutter, 24),
                children: [
                  for (var i = 0; i < state.book.addresses.length; i++)
                    Reveal.indexed(
                      i,
                      key: ValueKey(state.book.addresses[i].id),
                      child: _AddressCard(
                        address: state.book.addresses[i],
                        busy: state.busyId == state.book.addresses[i].id,
                        onEdit: () => _edit(context, state.book.addresses[i]),
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      LocaleKeys.web_account_addressLimit.tr(namedArgs: {'count': '${state.book.limit}'}),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.labelSmall!.copyWith(color: colors.mutedText),
                    ),
                  ),
                ],
              ),
            ),
            _ => const Center(child: DurraLoader(size: 40)),
          };
        },
      ),
    );
  }
}

enum _Action { edit, makeDefault, delete }

class _AddressCard extends StatelessWidget {
  const _AddressCard({required this.address, required this.busy, required this.onEdit});

  final AddressModel address;
  final bool busy;
  final VoidCallback onEdit;

  Future<void> _act(BuildContext context, _Action action) async {
    final cubit = context.read<AddressBookCubit>();
    switch (action) {
      case _Action.edit:
        onEdit();
      case _Action.makeDefault:
        final failure = await cubit.makeDefault(address.id);
        if (failure != null) MessageUtils.showFailure(failure);
      case _Action.delete:
        final sure = await confirmAction(
          context,
          title: LocaleKeys.web_account_addressDeleteConfirm.tr(),
          message: address.oneLine,
          confirmLabel: LocaleKeys.web_account_addressDelete.tr(),
          destructive: true,
        );
        if (!sure) return;
        final failure = await cubit.delete(address.id);
        if (failure != null) {
          MessageUtils.showFailure(failure);
        } else {
          MessageUtils.showSnackBar(LocaleKeys.web_account_addressDeleted, type: MessageType.success);
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AnimatedOpacity(
        opacity: busy ? 0.5 : 1,
        duration: AppMotion.of(context, AppMotion.quick),
        child: Material(
          color: colors.surface,
          borderRadius: BorderRadius.circular(AppSize.radiusLg),
          child: InkWell(
            onTap: busy ? null : onEdit,
            borderRadius: BorderRadius.circular(AppSize.radiusLg),
            child: Container(
              padding: const EdgeInsetsDirectional.fromSTEB(14, 14, 4, 14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppSize.radiusLg),
                border: Border.all(color: address.isDefault ? colors.accentLine : colors.border),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Icon(
                      address.isDefault ? LucideIcons.house : LucideIcons.mapPin,
                      size: 20,
                      color: colors.accent,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: AddressSummary(address: address)),
                  busy
                      ? const Padding(padding: EdgeInsets.all(12), child: ButtonSpinner(size: 16))
                      : PopupMenuButton<_Action>(
                          icon: Icon(LucideIcons.ellipsisVertical, size: 20, color: colors.mutedText),
                          onSelected: (a) => _act(context, a),
                          itemBuilder: (_) => [
                            PopupMenuItem(value: _Action.edit, child: Text(LocaleKeys.web_account_addressEdit.tr())),
                            if (!address.isDefault)
                              PopupMenuItem(
                                value: _Action.makeDefault,
                                child: Text(LocaleKeys.web_account_addressMakeDefault.tr()),
                              ),
                            PopupMenuItem(
                              value: _Action.delete,
                              child: Text(
                                LocaleKeys.web_account_addressDelete.tr(),
                                style: TextStyle(color: colors.danger),
                              ),
                            ),
                          ],
                        ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Add or edit one address.
class AddressEditScreen extends StatefulWidget {
  const AddressEditScreen({super.key, this.address});

  final AddressModel? address;

  @override
  State<AddressEditScreen> createState() => _AddressEditScreenState();
}

class _AddressEditScreenState extends State<AddressEditScreen> {
  late final AddressFormController _form = AddressFormController(
    address: widget.address,
    user: context.read<SessionCubit>().state.user,
  );
  Map<String, List<String>> _errors = const {};
  bool _saving = false;

  @override
  void dispose() {
    _form.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final errors = _form.validate();
    if (errors.isNotEmpty) {
      setState(() => _errors = errors);
      Haptics.alarm();
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    final failure = await context.read<AddressBookCubit>().save(_form.toAddress(id: widget.address?.id ?? 0));
    if (!mounted) return;
    setState(() => _saving = false);
    if (failure == null) {
      Haptics.confirmed();
      MessageUtils.showSnackBar(LocaleKeys.web_account_addressSaved, type: MessageType.success);
      Go.back();
    } else {
      if (failure.fieldErrors.isNotEmpty) setState(() => _errors = failure.fieldErrors);
      if (failure.hasCode('account.addressLimit')) {
        MessageUtils.showSnackBar(
          LocaleKeys.web_account_addressLimit.tr(namedArgs: {'count': '${failure.values['count'] ?? 10}'}),
          type: MessageType.warning,
        );
      } else {
        MessageUtils.showFailure(failure);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final governorates = context.select<AddressBookCubit, List<Governorate>>((c) => c.state.governorates);
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        backgroundColor: colors.page,
        appBar: AppBar(
          title: Text(
            widget.address == null
                ? LocaleKeys.app_account_newAddressTitle.tr()
                : LocaleKeys.app_account_editAddressTitle.tr(),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(AppSize.gutter, 8, AppSize.gutter, 32),
          children: [
            AddressFields(
              controller: _form,
              governorates: governorates,
              errors: _errors,
              withLabel: true,
              enabled: !_saving,
              onFieldChanged: (field) {
                if (_errors.containsKey(field)) setState(() => _errors = {..._errors}..remove(field));
              },
            ),
            ListenableBuilder(
              listenable: _form,
              builder: (context, _) => SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                value: _form.isDefault,
                onChanged: _saving || (widget.address?.isDefault ?? false) ? null : _form.setDefault,
                title: Text(LocaleKeys.web_account_addressMakeDefault.tr()),
              ),
            ),
          ],
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(AppSize.gutter, 8, AppSize.gutter, 12),
            child: DurraButton(
              label: _saving ? LocaleKeys.web_account_saving.tr() : LocaleKeys.web_account_addressSave.tr(),
              size: DurraButtonSize.lg,
              expand: true,
              busy: _saving,
              onPressed: _save,
            ),
          ),
        ),
      ),
    );
  }
}
