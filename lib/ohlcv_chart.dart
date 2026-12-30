/// Candlestick (K-line), market-depth and series charts for Flutter.
///
/// The three entry points are [KChartWidget], a fully interactive candlestick
/// chart with indicator overlays, sub-charts and drawing tools; [DepthChart], a
/// bid/ask depth chart; and [SeriesChart], lines, areas and bars of plain
/// values for dashboards and reports.
library;

export 'src/export.dart';
export 'src/export_csv.dart';
export 'src/utils/candle_feed.dart';
export 'src/utils/candle_issues.dart';
export 'src/utils/candle_stats.dart';
export 'src/indicators/signals.dart';
export 'src/indicators/activity_indicators.dart';
export 'src/session_schedule.dart';
export 'src/alert_log.dart';
export 'src/drawing/auto_drawings.dart';
export 'src/drawing/drawing_layouts.dart';
export 'src/indicators/extra_indicators.dart'
    show
        CmfIndicator,
        HmaIndicator,
        VortexIndicator,
        cmfSeries,
        hmaSeries,
        vortexSeries;
export 'src/indicators/more_indicators.dart';
export 'src/indicators/trend_indicators.dart';
export 'src/indicators/candle_patterns.dart';
export 'src/import_csv.dart';
export 'src/chart_summary.dart';
export 'src/utils/lttb.dart';
export 'src/entity/horizontal_line.dart';
