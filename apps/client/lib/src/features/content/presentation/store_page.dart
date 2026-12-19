import 'package:durra_core/durra_core.dart';
import 'package:durra_ui/durra_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/shared/cubits/resource/resource_cubit.dart';

/// A store page that loads one resource: skeleton from [placeholder], the
/// failure and empty states, and pull to refresh.
class StorePage<T> extends StatelessWidget {
  const StorePage({
    super.key,
    required this.title,
    required this.fetch,
    required this.placeholder,
    required this.builder,
    this.isEmpty,
    this.emptyMessage,
    this.emptyIcon = LucideIcons.fileText,
  });

  final String title;
  final Future<Result<T, Failure>> Function() fetch;
  final T placeholder;
  final Widget Function(BuildContext context, T data) builder;
  final bool Function(T data)? isEmpty;
  final String? emptyMessage;
  final IconData emptyIcon;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return BlocProvider(
      create: (_) => ResourceCubit<T>(fetch)..load(),
      child: Scaffold(
        backgroundColor: colors.page,
        appBar: AppBar(title: Text(title)),
        body: BlocBuilder<ResourceCubit<T>, ResourceState<T>>(
          builder: (context, state) {
            final cubit = context.read<ResourceCubit<T>>();
            final data = state.data;
            if (data == null) {
              return state.status.isError
                  ? LoadFailedState(message: state.errorMessage, onRetry: cubit.load)
                  : Skeletonizer(child: builder(context, placeholder));
            }
            if (isEmpty?.call(data) ?? false) {
              return EmptyState(icon: emptyIcon, message: emptyMessage);
            }
            return DurraRefresh(onRefresh: () => cubit.load(silent: true), child: builder(context, data));
          },
        ),
      ),
    );
  }
}

/// The website's page header: eyebrow with the gold rule, title, description.
class PageIntro extends StatelessWidget {
  const PageIntro({super.key, required this.eyebrow, required this.title, this.description});

  final String eyebrow;
  final String title;
  final String? description;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Eyebrow(eyebrow),
          const SizedBox(height: 10),
          Text(title, style: AppText.display(24, color: colors.heading, height: 1.35)),
          if (description != null) ...[
            const SizedBox(height: 8),
            Text(
              description!,
              style: Theme.of(context).textTheme.bodyMedium!.copyWith(color: colors.mutedText, height: 1.7),
            ),
          ],
        ],
      ),
    );
  }
}

/// A bordered surface card.
class SurfaceCard extends StatelessWidget {
  const SurfaceCard({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.color});

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? colors.surface,
        borderRadius: BorderRadius.circular(AppSize.radiusLg),
        border: Border.all(color: colors.border),
        boxShadow: AppShadows.card(colors.isDark),
      ),
      child: child,
    );
  }
}

/// "Still need an answer?": a soft gold card with one action.
class HelpCard extends StatelessWidget {
  const HelpCard({super.key, required this.title, required this.body, required this.action, required this.onAction});

  final String title;
  final String body;
  final String action;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.accentSoft,
        borderRadius: BorderRadius.circular(AppSize.radiusLg),
        border: Border.all(color: colors.accentLine),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppText.display(17, color: colors.heading)),
          const SizedBox(height: 6),
          Text(body, style: text.bodySmall!.copyWith(height: 1.6)),
          const SizedBox(height: 14),
          DurraButton(
            label: action,
            variant: DurraButtonVariant.primary,
            trailingIcon: LucideIcons.arrowRight,
            onPressed: onAction,
          ),
        ],
      ),
    );
  }
}
