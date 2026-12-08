import 'package:flutter/material.dart';
import 'package:zentrapay_application/core/utils/Common/Utils.dart';
import 'package:zentrapay_application/features/home/repository/cache_home_data.dart';
import 'package:zentrapay_application/features/home/repository/cache_user_services_data.dart';
import 'package:zentrapay_application/core/theme/app_theme.dart';
import 'package:zentrapay_application/core/utils/app_refresh.dart';
import 'package:zentrapay_application/features/zvoice/zvoice_floating_button.dart';

import 'home_header.dart';
import 'home_quick_actions.dart';
import 'home_services_grid.dart';
import 'home_transactions.dart';

class HomeWalletMain extends StatefulWidget {
  const HomeWalletMain({super.key});

  @override
  State<HomeWalletMain> createState() => _HomeWalletMainState();
}

class _HomeWalletMainState extends State<HomeWalletMain> {
  @override
  void initState() {
    super.initState();
    // The services the user added to Home. Deferred: the repository notifies listeners
    // while loading, which must not happen during this build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      UserServicesRepository.instance.ensureLoaded().catchError((e) {
        debugPrint('Could not load your services: $e');
        return null;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final isTablet = MediaQuery.of(context).size.width >= 600;
    final maxWidth = isTablet ? 400.0 : MediaQuery.of(context).size.width;

    final bottomInset = MediaQuery.of(context).padding.bottom;

    return Stack(
      children: [
        // Pulling down on Home reloads every section of the app, not just
        // what is on this screen.
        RefreshIndicator(
          color: AppTheme.primaryPink,
          backgroundColor: AppTheme.surface,
          onRefresh: refreshWholeApp,
          child: SingleChildScrollView(
            scrollDirection: Axis.vertical,
            physics: const AlwaysScrollableScrollPhysics(),
            child: Center(
              child: Column(
                children: [
                  SizedBox(
                    width: maxWidth,
                    child: const HomeHeader(
                      key: ValueKey("fiat_balances"),
                      title: "You wallet balances",
                      id: "fiat",
                    ),
                  ),
                  SizedBox(height: AppTheme.spacingXl),
                  _buildContent(isTablet),
                ],
              ),
            ),
          ),
        ),
        // Floating AI launcher, just above the bottom navigation bar.
        Positioned(
          right: AppTheme.spacingMd,
          bottom: bottomInset + 96,
          child: const ZVoiceFloatingButton(),
        ),
      ],
    );
  }

  Widget _buildContent(bool isTablet) {
    final width = isTablet ? 400.0 : MediaQuery.of(context).size.width;
    return Container(
      constraints: BoxConstraints(
        minHeight: MediaQuery.of(context).size.height * (4 / 5),
      ),
      width: width,
      decoration: BoxDecoration(
        color: AppTheme.gray50,
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(15, 25, 15, 15),
        child: Column(
          children: [
            // QUICK ACTIONS HERE
            const HomeQuickActions(),
            SizedBox(height: AppTheme.spacingMd),
            // ALL USER CARDS HERE
            // ListenableBuilder(
            //   listenable: UserCardsRepository.instance,
            //   builder: (context, _) =>
            //       LinkedCards(cards: UserCardsRepository.instance.data ?? []),
            // ),
            // ALL THE USER'S SERVICE PROVIDERS HERE
            ListenableBuilder(
              // Only what the user added with the "New" tiles (user_services) - never the
              // whole provider directory.
              listenable: UserServicesRepository.instance,
              builder: (context, _) => HomeServicesGrid(
                services: UserServicesRepository.instance.services
                    .map(
                      (p) => {
                        'providerId': p.providerId,
                        'providerName': p.name,
                        'logoUrl': p.logoUrl,
                        'category': p.categoryCode,
                        'countryCode': p.countryCode,
                      },
                    )
                    .toList(),
                bills: UserServicesRepository.instance.bills
                    .map(
                      (p) => {
                        'providerId': p.providerId,
                        'billerName': p.name,
                        'logoUrl': p.logoUrl,
                        'category': p.categoryCode,
                        // Drives the flag fallback when the biller has no logo.
                        'countryCode': p.countryCode,
                      },
                    )
                    .toList(),
              ),
            ),
            SizedBox(height: AppTheme.spacingSm),
            // ALL THE RECENT TRANSACTIONS HERE
            ListenableBuilder(
              listenable: TransactionsRepository.instance,
              builder: (context, _) => HomeTransactions(
                history: TransactionsRepository.instance.items
                    .map(
                      (t) => {
                        'title': t.receiverName,
                        'time': formatDateTime(t.createdAt),
                        // Signed amount straight from the backend — the "+"/"-"
                        // sign drives the icon and amount color downstream
                        // (TransactionListItem, AmountText).
                        'amount': t.amount,
                        'icon': t.status.toLowerCase() == "failed"
                            ? Icons.close_rounded
                            : t.isInbound
                            ? Icons.call_received_rounded
                            : Icons.call_made_rounded,
                        'type': t.type,
                        'success': t.status,
                        // Full record so the details sheet can offer
                        // "Send Again" and show the real status/reference.
                        'transaction': t,
                      },
                    )
                    .toList(),
              ),
            ),
            const SizedBox(height: 100),
          ],
        ),
      ),
    );
  }
}
