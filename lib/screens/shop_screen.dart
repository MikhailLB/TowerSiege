import 'package:flutter/material.dart';

import '../app/app_assets.dart';
import '../app/app_theme.dart';
import '../game/game_config.dart';
import '../main.dart';
import '../services/audio_service.dart';
import '../widgets/glossy_button.dart';
import '../widgets/top_bar.dart';

/// Cosmetic shop: stack-block skins and playfield sky themes, bought with FUN
/// coins and equipped instantly.
class ShopScreen extends StatefulWidget {
  const ShopScreen({super.key});

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  static const _skinNames = ['Cozy Wood', 'Sunny House', 'Log Cabin', 'Brick Loft'];
  static const _skinPrices = [0, 800, 1500, 2500];

  void _buySkin(int skin) async {
    AudioService.sfx(Sfx.click);
    final ok = await progress.buySkin(skin, _skinPrices[skin - 1]);
    if (ok) {
      await progress.selectSkin(skin);
      AudioService.sfx(Sfx.coin);
    } else {
      AudioService.sfx(Sfx.fail);
    }
    if (mounted) setState(() {});
  }

  void _selectSkin(int skin) {
    AudioService.sfx(Sfx.click);
    progress.selectSkin(skin);
    setState(() {});
  }

  void _buyTheme(TowerTheme t) async {
    AudioService.sfx(Sfx.click);
    final ok = await progress.buyTheme(t);
    if (ok) {
      await progress.selectTheme(t.id);
      AudioService.sfx(Sfx.coin);
    } else {
      AudioService.sfx(Sfx.fail);
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.skyBottom,
      body: AnimatedBuilder(
        animation: progress,
        builder: (context, _) {
          return Column(
            children: [
              TopBar(
                coins: progress.coins,
                level: progress.level,
                leadingIcon: Icons.arrow_back_rounded,
                onLeading: () {
                  AudioService.sfx(Sfx.click);
                  Navigator.of(context).pop();
                },
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                  children: [
                    Text('SHOP', style: AppText.display(size: 28)),
                    const SizedBox(height: 12),
                    const _SectionTitle('Block Skins'),
                    const SizedBox(height: 4),
                    _RotateTile(
                      selected: progress.selectedSkin == 0,
                      onTap: () => _selectSkin(0),
                    ),
                    const SizedBox(height: 10),
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 0.82,
                      children: [
                        for (var n = 1; n <= AppAssets.blockCount; n++)
                          _SkinCard(
                            skin: n,
                            name: _skinNames[n - 1],
                            price: _skinPrices[n - 1],
                            owned: progress.ownsSkin(n),
                            selected: progress.selectedSkin == n,
                            onBuy: () => _buySkin(n),
                            onSelect: () => _selectSkin(n),
                          ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    const _SectionTitle('Sky Themes'),
                    const SizedBox(height: 8),
                    ...TowerTheme.all.map((t) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _ThemeTile(
                            theme: t,
                            owned: progress.ownsTheme(t.id),
                            selected: progress.selectedTheme == t.id,
                            level: progress.level,
                            onBuy: () => _buyTheme(t),
                            onSelect: () {
                              AudioService.sfx(Sfx.click);
                              progress.selectTheme(t.id);
                              setState(() {});
                            },
                          ),
                        )),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;
  @override
  Widget build(BuildContext context) =>
      Text(text, style: AppText.heading(size: 19, color: AppColors.textDark));
}

class _RotateTile extends StatelessWidget {
  const _RotateTile({required this.selected, required this.onTap});
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.panel,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.green : Colors.white24,
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            const Icon(Icons.shuffle_rounded, color: AppColors.gold),
            const SizedBox(width: 10),
            Expanded(
              child: Text('Rotate all owned skins',
                  style: AppText.heading(size: 15, color: Colors.white)),
            ),
            if (selected)
              const Icon(Icons.check_circle_rounded, color: AppColors.green),
          ],
        ),
      ),
    );
  }
}

class _SkinCard extends StatelessWidget {
  const _SkinCard({
    required this.skin,
    required this.name,
    required this.price,
    required this.owned,
    required this.selected,
    required this.onBuy,
    required this.onSelect,
  });

  final int skin;
  final String name;
  final int price;
  final bool owned;
  final bool selected;
  final VoidCallback onBuy;
  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF333A4D), Color(0xFF222736)],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: selected ? AppColors.green : Colors.white24,
          width: selected ? 2.5 : 1,
        ),
      ),
      child: Column(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.sky.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.all(8),
              child: Image.asset(AppAssets.block(skin), fit: BoxFit.contain),
            ),
          ),
          const SizedBox(height: 6),
          Text(name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.heading(size: 13, color: Colors.white)),
          const SizedBox(height: 6),
          if (!owned)
            GlossyButton(
              label: '$price',
              icon: Icons.monetization_on_rounded,
              color: GlossyColor.gold,
              height: 38,
              fontSize: 14,
              expand: true,
              onPressed: onBuy,
            )
          else
            GlossyButton(
              label: selected ? 'EQUIPPED' : 'EQUIP',
              color: selected ? GlossyColor.dark : GlossyColor.blue,
              height: 38,
              fontSize: 14,
              expand: true,
              onPressed: selected ? null : onSelect,
            ),
        ],
      ),
    );
  }
}

class _ThemeTile extends StatelessWidget {
  const _ThemeTile({
    required this.theme,
    required this.owned,
    required this.selected,
    required this.level,
    required this.onBuy,
    required this.onSelect,
  });

  final TowerTheme theme;
  final bool owned;
  final bool selected;
  final int level;
  final VoidCallback onBuy;
  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context) {
    final locked = level < theme.unlockLevel;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.panel,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: selected ? AppColors.green : Colors.white24,
          width: selected ? 2.5 : 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [theme.skyTop, theme.skyBottom],
              ),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white24),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(theme.name,
                    style: AppText.heading(size: 16, color: Colors.white)),
                Text(
                  theme.price == 0
                      ? 'Free'
                      : (locked
                          ? 'Unlocks at Lv ${theme.unlockLevel}'
                          : '${theme.price} FUN'),
                  style: AppText.body(size: 12, color: AppColors.textDim),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 110,
            child: owned
                ? GlossyButton(
                    label: selected ? 'EQUIPPED' : 'EQUIP',
                    color: selected ? GlossyColor.dark : GlossyColor.blue,
                    height: 42,
                    fontSize: 14,
                    expand: true,
                    onPressed: selected ? null : onSelect,
                  )
                : GlossyButton(
                    label: locked ? 'LOCKED' : '${theme.price}',
                    icon: locked ? Icons.lock_rounded : Icons.monetization_on_rounded,
                    color: GlossyColor.gold,
                    height: 42,
                    fontSize: 14,
                    expand: true,
                    onPressed: locked ? null : onBuy,
                  ),
          ),
        ],
      ),
    );
  }
}
