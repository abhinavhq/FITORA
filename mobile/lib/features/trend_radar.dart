import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/controller.dart';
import '../design/components.dart';
import 'creative_lab.dart';
import 'planner.dart';

class TrendSignal {
  final String title, horizon, evidence, experiment, source, url;
  final List<String> styles, colors;
  const TrendSignal(
    this.title,
    this.horizon,
    this.evidence,
    this.experiment,
    this.source,
    this.url,
    this.styles,
    this.colors,
  );
}

const trendSignals = [
  TrendSignal(
    'Value in what you already own',
    '2027 industry outlook',
    'McKinsey describes price-conscious demand and resale as important parts of the coming fashion market.',
    'Log wear-days and plan repeat combinations before considering another purchase.',
    'BoF–McKinsey · published 30 Nov 2026',
    'https://www.mckinsey.com/industries/retail/our-insights/state-of-fashion',
    ['Vintage', 'Smart Casual'],
    [],
  ),
  TrendSignal(
    'A wardrobe across seasons',
    '2027 industry outlook',
    'The report discusses unpredictable weather and consumer interest in versatile, cross-season clothing.',
    'Plan removable layers and a packing checklist. This app does not infer your local weather or verify fabric performance.',
    'BoF–McKinsey · published 30 Nov 2026',
    'https://www.mckinsey.com/industries/retail/our-insights/state-of-fashion',
    ['Workwear', 'Relaxed'],
    [],
  ),
  TrendSignal(
    'Expressive combinations',
    '2027 search-based forecast',
    'Pinterest’s Extradressed forecast points toward expressive accessories and mixed styling references.',
    'Try Maximalism with Vintage using your existing pieces. A forecast is inspiration, not a rule or shopping requirement.',
    'Pinterest Predicts 2027 · reviewed 11 Dec 2026',
    'https://business.pinterest.com/pinterest-predicts/',
    ['Maximalism', 'Vintage'],
    [],
  ),
  TrendSignal(
    'Earthy green experiments',
    '2027 search-based forecast',
    'Pinterest’s Moss Boss forecast explores earthy green visual themes.',
    'Experiment with sage accents if they already appear in your wardrobe; keep silhouettes that feel comfortable to you.',
    'Pinterest Predicts 2027 · reviewed 11 Dec 2026',
    'https://business.pinterest.com/pinterest-predicts/',
    ['Gorpcore', 'Workwear'],
    ['sage'],
  ),
];
Future<void> openTrendRadar(
  BuildContext context,
  AppController app,
  VoidCallback openStudio,
) => Navigator.of(context).push(
  MaterialPageRoute<void>(
    builder: (_) => TrendRadarPage(app: app, openStudio: openStudio),
  ),
);

class TrendRadarPage extends StatelessWidget {
  final AppController app;
  final VoidCallback openStudio;
  const TrendRadarPage({
    super.key,
    required this.app,
    required this.openStudio,
  });
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Trend Radar')),
    body: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const Eyebrow('RESEARCHED 11 DECEMBER 2026'),
        const SizedBox(height: 16),
        Text(
          'Signals, not rules.',
          style: Theme.of(context).textTheme.displayLarge,
        ),
        const SizedBox(height: 16),
        const Text(
          'A dated editorial snapshot of current research and 2027 forecasts. These are uncertain, source-specific signals—not a live trend feed or a prediction of your taste.',
        ),
        for (var index = 0; index < trendSignals.length; index++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 26),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Eyebrow('0${index + 1} / ${trendSignals[index].horizon}'),
                const SizedBox(height: 12),
                Text(
                  trendSignals[index].title,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 12),
                Text(trendSignals[index].evidence),
                const SizedBox(height: 12),
                Text(trendSignals[index].experiment),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final name in trendSignals[index].styles)
                      Chip(label: Text(name)),
                  ],
                ),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    FilledButton(
                      onPressed: () => openCreativeLab(
                        context,
                        app,
                        () {
                          Navigator.of(
                            context,
                          ).popUntil((route) => route.isFirst);
                          openStudio();
                        },
                        initialStyles: trendSignals[index].styles,
                        initialColors: trendSignals[index].colors,
                      ),
                      child: const Text('Try with my wardrobe'),
                    ),
                    TextButton(
                      onPressed: () => openPlanner(context, app),
                      child: const Text('Plan a rewear'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  trendSignals[index].source,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: const Text('Inspect source'),
                  children: [
                    SelectableText(trendSignals[index].url),
                    TextButton.icon(
                      icon: const Icon(Icons.copy, size: 16),
                      label: const Text('Copy source link'),
                      onPressed: () async {
                        await Clipboard.setData(
                          ClipboardData(text: trendSignals[index].url),
                        );
                        if (context.mounted)
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Source link copied.'),
                            ),
                          );
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        const Text(
          'No sponsored products, prices or purchase links are generated. The experiment engine uses recorded garment categories, colors and formality. It cannot prove a trend match or physical fit.',
        ),
      ],
    ),
  );
}
