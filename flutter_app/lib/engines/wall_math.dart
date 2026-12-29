class WallDeduction {
  const WallDeduction({
    required this.totalPlotWidthIn,
    required this.totalPlotLengthIn,
    required this.wallCountX,
    required this.wallCountY,
    required this.outerFinishedIn,
    required this.innerFinishedIn,
    required this.totalWallWidthIn,
    required this.totalWallLengthIn,
    required this.netClearWidthIn,
    required this.netClearLengthIn,
    required this.grossPlotSqFt,
    required this.netCarpetSqFt,
    required this.wallFootprintSqFt,
    required this.efficiencyPct,
    required this.summaryLine,
  });

  final double totalPlotWidthIn;
  final double totalPlotLengthIn;
  final int wallCountX;
  final int wallCountY;
  final double outerFinishedIn;
  final double innerFinishedIn;
  final double totalWallWidthIn;
  final double totalWallLengthIn;
  final double netClearWidthIn;
  final double netClearLengthIn;
  final double grossPlotSqFt;
  final double netCarpetSqFt;
  final double wallFootprintSqFt;
  final int efficiencyPct;
  final String summaryLine;
}

String fmtInchesToFtIn(double inches) {
  final rounded = inches.round().clamp(0, 9999);
  final ft = rounded ~/ 12;
  final rem = rounded % 12;
  if (rem == 0) return "$ft'-0\"";
  return "$ft'-$rem\"";
}

/// Computes exact real-world civil engineering wall + plaster deductions!
/// Example: 21 ft width (252"), 2 outer walls + 1 middle wall (all 4.5" brick + 0.75" plaster each side = 6.0"):
///   wall deduction = 3 × 6" = 18" (1'-6")
///   clear usable carpet width = 234" (19'-6") -> 9'-9" + 9'-9"
WallDeduction computeExactWallDeduction({
  required double plotWidthFt,
  required double plotLengthFt,
  required double outerWallIn,
  required double innerWallIn,
  required double plasterPerSideIn,
  int verticalPartitions = 1,
  int horizontalPartitions = 2,
}) {
  final totalWIn = plotWidthFt * 12.0;
  final totalLIn = plotLengthFt * 12.0;
  final outFin = outerWallIn + plasterPerSideIn * 2.0;
  final inFin = innerWallIn + plasterPerSideIn * 2.0;

  final wCountX = 2 + verticalPartitions;
  final wCountY = 2 + horizontalPartitions;

  final dedXIn = (2 * outFin) + (verticalPartitions * inFin);
  final dedYIn = (2 * outFin) + (horizontalPartitions * inFin);

  final netWIn = (totalWIn - dedXIn).clamp(72.0, totalWIn);
  final netLIn = (totalLIn - dedYIn).clamp(84.0, totalLIn);

  final grossSqFt = plotWidthFt * plotLengthFt;
  final netCarpetSqFt = (netWIn * netLIn) / 144.0;
  final wallSqFt = (grossSqFt - netCarpetSqFt).clamp(0.0, grossSqFt);
  final eff = ((netCarpetSqFt / (grossSqFt <= 0 ? 1 : grossSqFt)) * 100).round().clamp(40, 99);

  final summary =
      'Plot ${plotWidthFt.toStringAsFixed(0)}ft (${totalWIn.toInt()}") − $wCountX walls (${dedXIn.toStringAsFixed(1)}" brick+plaster) = ${fmtInchesToFtIn(netWIn)} clear';

  return WallDeduction(
    totalPlotWidthIn: totalWIn,
    totalPlotLengthIn: totalLIn,
    wallCountX: wCountX,
    wallCountY: wCountY,
    outerFinishedIn: outFin,
    innerFinishedIn: inFin,
    totalWallWidthIn: dedXIn,
    totalWallLengthIn: dedYIn,
    netClearWidthIn: netWIn,
    netClearLengthIn: netLIn,
    grossPlotSqFt: grossSqFt,
    netCarpetSqFt: netCarpetSqFt,
    wallFootprintSqFt: wallSqFt,
    efficiencyPct: eff,
    summaryLine: summary,
  );
}
