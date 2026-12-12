import 'package:flutter/material.dart';
import 'package:zentrapay_application/core/models/search_result.dart';
import 'package:zentrapay_application/core/theme/app_theme.dart';

import 'search_result_tile.dart';

class PaySearchSection extends StatelessWidget {
  final TextEditingController controller;
  final bool isSearching;
  final ContactSearchResult searchResult;
  final ValueChanged<String> onChanged;
  final ValueChanged<SearchAppUser> onSelectUser;
  final ValueChanged<Provider> onSelectProvider;
  final String hintText;

  const PaySearchSection({
    super.key,
    required this.controller,
    required this.isSearching,
    required this.searchResult,
    required this.onChanged,
    required this.onSelectUser,
    required this.onSelectProvider,
    this.hintText = "Search people, banks, mobile money...",
  });

  bool get _hasSearchResults =>
      searchResult.appUsers.isNotEmpty || searchResult.providers.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SearchBar(
          controller: controller,
          hintText: hintText,
          hintStyle: WidgetStateProperty.all(
            TextStyle(color: AppTheme.gray500, fontSize: 14),
          ),
          leading: Icon(Icons.search, color: AppTheme.textBlack),
          trailing: [
            if (isSearching)
              const Padding(
                padding: EdgeInsets.only(right: 8.0),
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppTheme.primaryPink,
                  ),
                ),
              ),
          ],
          elevation: WidgetStateProperty.all(0),
          backgroundColor: WidgetStateProperty.all(AppTheme.gray100),
          padding: WidgetStateProperty.all(
            const EdgeInsets.symmetric(horizontal: 15.0),
          ),
          shape: WidgetStateProperty.all(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppTheme.radiusFull),
            ),
          ),
          onChanged: onChanged,
        ),
        const SizedBox(height: AppTheme.spacingMd),
        if (controller.text.isNotEmpty)
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 250),
            child: _hasSearchResults
                ? SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ...searchResult.appUsers.map(
                          (u) => SearchResultTile(
                            title: u.fullName.isNotEmpty
                                ? u.fullName
                                : u.phoneNumber,
                            // Tells two people with the same name apart
                            subtitle: u.zentag.isNotEmpty
                                ? '@${u.zentag}'
                                : u.phoneNumber,
                            dimmed: false,
                            icon: Icons.person,
                            onTap: () => onSelectUser(u),
                          ),
                        ),

                        ...searchResult.providers.map(
                          (p) => SearchResultTile(
                            title: p.name,
                            subtitle: "${p.type} · ${p.countryCode}",
                            dimmed: false,
                            provider: p,
                            icon: Icons.account_balance_outlined,
                            onTap: () => onSelectProvider(p),
                          ),
                        ),
                      ],
                    ),
                  )
                // Not a Center: inside this height-capped box a Center stretches to the cap
                // (250px) while the scrolling page measured the row at one line, and the
                // difference overflowed the bottom of the page as soon as the user typed.
                : SizedBox(
                    width: double.infinity,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12.0),
                      child: Text(
                        isSearching
                            ? "Searching system records..."
                            : "No matches found",
                        textAlign: TextAlign.center,
                        style: AppTheme.bodyMedium.copyWith(
                          color: AppTheme.gray500,
                        ),
                      ),
                    ),
                  ),
          ),
      ],
    );
  }
}
