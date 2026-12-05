// Flutter imports:
import 'package:flutter/services.dart';

// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';
import 'package:material_symbols_icons/symbols.dart';

// Project imports:
import '../../../boorus/booru/providers.dart';
import '../../../configs/create/create.dart';
import '../../../configs/create/routes.dart';
import '../../../configs/create/widgets.dart';
import '../../../settings/routes.dart';
import '../controllers/home_page_controller.dart';
import '../widgets/side_bar_menu.dart';

class EmptyBooruConfigHomePage extends ConsumerStatefulWidget {
  const EmptyBooruConfigHomePage({
    super.key,
  });

  @override
  ConsumerState<ConsumerStatefulWidget> createState() =>
      _EmptyBooruConfigHomePageState();
}

class _EmptyBooruConfigHomePageState
    extends ConsumerState<EmptyBooruConfigHomePage> {
  final scaffoldKey = GlobalKey<ScaffoldState>();
  late final homeController = HomePageController(
    scaffoldKey: scaffoldKey,
  );

  @override
  void dispose() {
    homeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
        statusBarBrightness: Kurumi.themeOf(context).brightness,
        statusBarIconBrightness: context.onBrightness,
      ),
      child: Scaffold(
        key: scaffoldKey,
        drawer: context.isLargeScreen
            ? null
            : InheritedHomePageController(
                controller: homeController,
                child: const SideBarMenu(
                  width: 300,
                  padding: EdgeInsets.zero,
                ),
              ),
        body: SafeArea(
          child: Stack(
            children: [
              Positioned.fill(
                child: context.isLargeScreen
                    ? const _WideWelcome()
                    : const _CompactWelcome(),
              ),
              Positioned(
                top: 8,
                left: 8,
                child: context.isLargeScreen
                    ? IconButton(
                        tooltip: context.t.settings.settings,
                        icon: const Icon(Symbols.settings),
                        onPressed: () => goToSettingsPage(ref),
                      )
                    : IconButton(
                        icon: const Icon(Icons.menu),
                        onPressed: () {
                          scaffoldKey.currentState?.openDrawer();
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CompactWelcome extends ConsumerWidget {
  const _CompactWelcome();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 64, 24, 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _WelcomeText(),
              const SizedBox(height: 32),
              FilledButton(
                onPressed: () => goToAddBooruConfigPage(ref),
                child: Text(context.t.booru.add_a_site),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => openBackupAndRestorePage(ref),
                child: Text(context.t.booru.transfer_or_restore_data),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WideWelcome extends ConsumerWidget {
  const _WideWelcome();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Align(
      alignment: Alignment.centerLeft,
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 72, vertical: 48),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _WelcomeText(),
              const SizedBox(height: 28),
              BooruUrlForm(
                inline: true,
                onSubmit: (url) => goToAddBooruConfigPage(
                  ref,
                  initialConfigId: EditBooruConfigId.newSite(
                    url,
                    ref.read(booruDbProvider),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              const Divider(),
              const SizedBox(height: 16),
              const _TransferPrompt(),
            ],
          ),
        ),
      ),
    );
  }
}

class _WelcomeText extends StatelessWidget {
  const _WelcomeText();

  @override
  Widget build(BuildContext context) {
    final theme = Kurumi.themeOf(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.t.booru.welcome_title,
          style: theme.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          context.t.booru.welcome_description,
          style: theme.textTheme.bodyLarge?.copyWith(
            color: theme.colorScheme.hintColor,
          ),
        ),
      ],
    );
  }
}

class _TransferPrompt extends ConsumerWidget {
  const _TransferPrompt();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Kurumi.themeOf(context);

    return Wrap(
      spacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          context.t.booru.moving_from_another_device,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.hintColor,
          ),
        ),
        TextButton(
          onPressed: () => openBackupAndRestorePage(ref),
          child: Text(context.t.booru.transfer_or_restore_data),
        ),
      ],
    );
  }
}
