# ohlcv_chart

<p align="center">
  <a href="https://ctrlaltdev.me/ohlcv_chart/">
    <img src="https://img.shields.io/badge/%E2%96%B6_LIVE_DEMO-Try_it_in_your_browser-0175C2?style=for-the-badge&logo=flutter&logoColor=white&labelColor=0F172A" alt="Live demo: try it in your browser" height="44">
  </a>
</p>

[![pub package](https://img.shields.io/pub/v/ohlcv_chart.svg)](https://pub.dev/packages/ohlcv_chart)
[![pub points](https://img.shields.io/pub/points/ohlcv_chart)](https://pub.dev/packages/ohlcv_chart/score)
[![pub likes](https://img.shields.io/pub/likes/ohlcv_chart)](https://pub.dev/packages/ohlcv_chart/score)
[![CI](https://github.com/CtrlAltDevelop/ohlcv_chart/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/CtrlAltDevelop/ohlcv_chart/actions/workflows/ci.yml?query=branch%3Amain)
[![license: BSD-3-Clause](https://img.shields.io/badge/license-BSD--3--Clause-blue.svg)](https://github.com/CtrlAltDevelop/ohlcv_chart/blob/main/LICENSE)
[![live demo](https://img.shields.io/badge/demo-live-brightgreen)](https://ctrlaltdev.me/ohlcv_chart/)
[![Dart](https://img.shields.io/badge/Dart-%5E3.12-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![Flutter](https://img.shields.io/badge/Flutter-%E2%89%A53.44-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![last commit](https://img.shields.io/github/last-commit/CtrlAltDevelop/ohlcv_chart/main)](https://github.com/CtrlAltDevelop/ohlcv_chart/commits/main)

Candlestick charts for Flutter, with indicators, drawing tools and a library of
other chart types. Pure `CustomPainter` — no WebView, no JavaScript bridge.
Free for any use, with no paid tier.

<p align="center">
  <img src="https://raw.githubusercontent.com/CtrlAltDevelop/ohlcv_chart/main/screenshots/candles.png" width="720" alt="A candlestick chart with moving averages, volume and a MACD pane">
</p>

## Highlights

- **Candlestick chart** — eight chart types, Heikin-Ashi, Renko, Kagi and more,
  four price scales, sessions, comparison overlays and bar replay.
- **49 indicators** — overlays and stacked panes, each a configured instance,
  with higher-timeframe values that never repaint.
- **29 drawing tools** — Fibonacci, channels, patterns and positions, with an
  editor, undo/redo, alerts and JSON persistence.
- **55 more chart widgets** — series, pie, heatmap, treemap, sankey, depth,
  order flow, volatility and futures curves, risk and portfolio charts, the
  charts a backtest report is made of, and charts for training and serving
  language models.
- **Fully themeable** — `ChartStyle`, `ChartColors` and `ChartTranslations`.

See the [full feature list](doc/features.md), the [gallery](doc/gallery.md) and the [live demo](https://ctrlaltdev.me/ohlcv_chart/).

## New in 3.6

- **Feed helpers** — `applyTrade` builds candles from ticks, `mergeCandles`
  joins paged history and live updates, `fillCandleGaps` fills missing bars and
  `findCandleIssues` reports bad data.
- **`CandleStats`** — change, high, low, volume, VWAP and max drawdown of a
  window.
- **Signals** — `findCrossovers` and `findDivergences` over any indicator series.
- **Indicators** — relative volume, historical volatility and the Ultimate
  Oscillator.
- **`TradingSession.nextOpen` / `nextClose`** — for market countdowns.

```dart
// A live trade feed.
candles = applyTrade(
  candles,
  time: trade.time,
  price: trade.price,
  volume: trade.size,
  timeframe: const Duration(minutes: 1),
);

// Older history arriving from onLoadMore.
candles = mergeCandles(older, candles);

// Where RSI and price disagree.
final rsi = rsiSeries(candles, 14);
final divergences = findDivergences(candles, rsi);
```

## New in 3.5

- **Indicators** — Squeeze Momentum, KAMA, Williams Alligator, Fisher
  Transform, Accumulation/Distribution and candlestick pattern markers
  (`detectCandlePatterns` gives the list without a chart).
- **`autoSupportResistance`** — levels price keeps turning at, as horizontal
  lines.
- **`candlesFromCsv`** — reads candles back from CSV.
- **`keyboardNavigation: true`** — arrows, `+`/`-`, Home and End pan and zoom a
  focused chart.
- **`semanticSummary: chartSummary`** — tells screen readers what is in view.

## Installation

```yaml
dependencies:
  material_ui: ">=1.0.0 <2.0.0"
  ohlcv_chart: ">=3.2.1 <4.0.0"
```

Requires Dart 3.12 and Flutter 3.44 or later. Widgets are built on the
`material_ui` package rather than the Material library that used to ship in the
Flutter SDK, so import `package:material_ui/material_ui.dart` where your app
imported `package:flutter/material.dart`.

## Quick start

Pass a list of `KLineEntity` to `KChartWidget`. Call `DataUtil.calculate` first
so the indicator values are populated:

```dart
import 'package:ohlcv_chart/ohlcv_chart.dart';

DataUtil.calculate(candles);

KChartWidget(
  candles,
  ChartColors(),
  timeFrame: const Duration(minutes: 15),
  indicators: [MaIndicator(period: 20), MacdIndicator()],
  fixedLength: 2,
);
```

The [example app](example/) demonstrates every option in the package. Try it live at [ctrlaltdev.me/ohlcv_chart](https://ctrlaltdev.me/ohlcv_chart/).

## Charts

Screenshots and a reference page for every chart are in the
[gallery](doc/gallery.md).

### Candlestick, indicators and drawing

- **Chart types** — [candles, Heikin-Ashi, Renko, Kagi and more](doc/chart-types.md),
  [symbol comparison](doc/comparison.md), [bar replay](doc/bar-replay.md)
- **Indicators** — [49 overlays and stacked panes](doc/indicators.md),
  [panes](doc/panes.md)
- **Drawing tools and trading** — [29 drawing tools](doc/drawing-tools.md),
  [line editor](doc/line-editor.md),
  [orders and positions](doc/orders-and-positions.md),
  [event marks](doc/event-marks.md)

### Business and statistical

- **Series, pie, radar, heatmap and depth** — [series](doc/series-chart.md),
  [pie and radar](doc/pie-chart.md), [heatmap](doc/heatmap-chart.md),
  [depth](doc/depth-chart.md)
- **Dashboards and reports** — [treemap](doc/treemap-chart.md),
  [sunburst](doc/sunburst-chart.md), [sankey](doc/sankey-chart.md),
  [chord](doc/chord-chart.md), [marimekko](doc/marimekko-chart.md),
  [stream](doc/stream-chart.md), [parallel coordinates](doc/parallel-chart.md),
  [slope and bump](doc/slope-chart.md), [bubble](doc/bubble-chart.md),
  [box plot](doc/box-plot-chart.md), [histogram](doc/histogram-chart.md),
  [violin and ridgeline](doc/violin-chart.md), [dumbbell](doc/dumbbell-chart.md),
  [bullet](doc/bullet-chart.md), [gauge](doc/gauge-chart.md),
  [waffle](doc/waffle-chart.md), [funnel](doc/funnel-chart.md),
  [sparkline grid](doc/sparkline-grid.md)
- **Progress and goals** — [progress bars and progress cards](doc/progress-bars.md)

### Trading analysis

- **Order flow and derivatives** — [market profile](doc/market-profile-chart.md),
  [footprint](doc/footprint-chart.md),
  [order-book heatmap](doc/book-heatmap-chart.md),
  [cumulative delta](doc/cumulative-delta-chart.md),
  [liquidity map](doc/liquidity-map-chart.md),
  [open interest and funding](doc/open-interest-chart.md),
  [options payoff](doc/option-payoff-chart.md),
  [volatility curves](doc/volatility-curve-chart.md),
  [volatility surface](doc/volatility-surface-chart.md),
  [pair spread](doc/pair-spread-chart.md),
  [futures curve](doc/futures-curve-chart.md)
- **Backtests and results** — [equity curve](doc/equity-curve-chart.md),
  [Monte Carlo fan](doc/monte-carlo-chart.md),
  [R-multiple](doc/r-multiple-chart.md),
  [trade timeline](doc/trade-timeline-chart.md),
  [seasonality](doc/seasonality-chart.md), [calendar](doc/calendar-chart.md),
  [waterfall](doc/waterfall-chart.md), [MAE / MFE](doc/mae-mfe-chart.md),
  [value at risk](doc/var-chart.md),
  [efficient frontier](doc/efficient-frontier-chart.md),
  [activity clock](doc/activity-clock-chart.md)

### Models, tokens and AI

- **Training** — [training curves](doc/training-curve-chart.md),
  [scaling laws](doc/scaling-law-chart.md),
  [hyperparameter sweep](doc/sweep-chart.md),
  [training timeline](doc/training-timeline-chart.md)
- **Evaluation** — [benchmark matrix](doc/benchmark-matrix-chart.md),
  [model cost against quality](doc/model-pareto-chart.md),
  [evaluation breakdown](doc/eval-breakdown-chart.md)
- **Serving and tokens** — [latency bands](doc/latency-band-chart.md),
  [token usage](doc/token-usage-chart.md),
  [token heatmap](doc/token-heatmap.md)

### Axes and interaction

- **Axes, sessions and layout** — [price axes](doc/price-axis.md),
  [date axis](doc/date-axis.md), [sessions](doc/sessions.md),
  [sizing](doc/sizing.md), [theming](doc/theming.md)
- **Interaction** — [legend and crosshair](doc/legend-and-crosshair.md),
  [long-press readout](doc/readout.md),
  [driving the chart](doc/driving-the-chart.md)

## Documentation

- [Documentation index](doc/README.md) — a reference page per feature
- [Features](doc/features.md) and [gallery](doc/gallery.md)
- [Changelog](CHANGELOG.md) — what changed in each release
- [Migrating from 1.x](doc/migrating-from-1.x.md) and
  [from fl_chart and candlesticks](doc/migrating-from-fl_chart.md)

## Contributing

Bug reports and pull requests are welcome — see
[`CONTRIBUTING.md`](CONTRIBUTING.md). If the package is useful to you, a star
on the [repository](https://github.com/CtrlAltDevelop/ohlcv_chart) or a like on
[pub.dev](https://pub.dev/packages/ohlcv_chart) helps others find it.

## License

Released under the BSD-3-Clause License. See [LICENSE](LICENSE). The rendering core is
derived from the open-source `k_chart` package and has since been substantially
extended.
