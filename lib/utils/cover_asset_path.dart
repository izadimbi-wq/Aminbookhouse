/// Confirmed legacy filenames mapped to their BookID asset names.
/// This preserves compatibility with older on-device database paths.
const Map<String, String> _legacyCoverFileNameMap = {
  "cover_1018.png": "UR0047.png",
  "cover_1019.png": "UR0066.png",
  "cover_1021.png": "UR0052.png",
  "cover_1022.png": "UR0028.png",
  "cover_1027.png": "UR0063.png",
  "cover_1028.png": "UR0051.png",
  "cover_1030.png": "UR0059.png",
  "cover_1031.png": "UR0008.png",
  "cover_1039.png": "UR0024.png",
  "cover_1052.png": "SQ0005.png",
  "cover_1053.png": "SQ0011.png",
  "cover_1059.png": "SQ0008.png",
  "cover_1060.png": "SQ0004.png",
  "cover_1062.png": "SQ0006.png",
  "cover_1063.png": "SQ0010.png",
  "cover_1065.png": "SQ0007.png",
  "cover_1066.png": "SQ0003.png",
  "cover_1068.png": "SQ0009.png",
  "cover_1069.png": "SQ0001.png",
  "cover_1071.png": "SQ0002.png",
  "cover_1198.png": "EN0029.png",
  "cover_1270.png": "BN0004.png",
  "cover_1291.png": "AZ0054.png",
  "cover_1293.png": "AZ0035.png",
  "cover_1294.png": "AZ0013.png",
  "cover_1296.png": "AZ0077.png",
  "cover_1297.png": "AZ0051.png",
  "cover_1299.png": "AZ0048.png",
  "cover_1300.png": "AZ0032.png",
  "cover_1302.png": "AZ0067.png",
  "cover_1305.png": "AZ0069.png",
  "cover_1306.png": "AZ0042.png",
  "cover_1308.png": "AZ0075.png",
  "cover_1311.png": "AZ0021.png",
  "cover_1313.png": "AZ0062.png",
  "cover_1316.png": "AZ0039.png",
  "cover_1317.png": "AZ0063.png",
  "cover_1319.png": "AZ0005.png",
  "cover_1320.png": "AZ0020.png",
  "cover_1323.png": "AZ0024.png",
  "cover_1324.png": "AZ0029.png",
  "cover_1326.png": "AZ0052.png",
  "cover_1327.png": "AZ0016.png",
  "cover_1329.png": "AZ0025.png",
  "cover_1330.png": "AZ0045.png",
  "cover_1332.png": "AZ0065.png",
  "cover_1333.png": "AZ0037.png",
  "cover_1335.png": "AZ0061.png",
  "cover_1336.png": "AZ0040.png",
  "cover_1338.png": "AZ0022.png",
  "cover_1339.png": "AZ0060.png",
  "cover_1341.png": "AZ0012.png",
  "cover_1342.png": "AZ0073.png",
  "cover_1344.png": "AZ0068.png",
  "cover_1345.png": "AZ0044.png",
  "cover_1347.png": "AZ0026.png",
  "cover_1348.png": "AZ0009.png",
  "cover_1350.png": "AZ0017.png",
  "cover_1351.png": "AZ0041.png",
  "cover_1353.png": "AZ0072.png",
  "cover_1354.png": "AZ0057.png",
  "cover_1357.png": "AZ0074.png",
  "cover_1359.png": "AZ0034.png",
  "cover_1360.png": "AZ0066.png",
  "cover_1362.png": "AZ0036.png",
  "cover_1363.png": "AZ0050.png",
  "cover_1365.png": "AZ0064.png",
  "cover_1366.png": "AZ0011.png",
  "cover_1368.png": "AZ0007.png",
  "cover_1369.png": "AZ0028.png",
  "cover_1371.png": "AZ0059.png",
  "cover_1372.png": "AZ0010.png",
  "cover_1374.png": "AZ0019.png",
  "cover_1375.png": "AZ0023.png",
  "cover_1377.png": "AZ0033.png",
  "cover_1378.png": "AZ0046.png",
  "cover_1380.png": "AZ0070.png",
  "cover_1381.png": "AZ0058.png",
  "cover_1383.png": "AZ0018.png",
  "cover_1384.png": "AZ0056.png",
  "cover_1386.png": "AZ0053.png",
  "cover_1387.png": "AZ0047.png",
  "cover_1389.png": "AZ0027.png",
  "cover_1390.png": "AZ0014.png",
  "cover_1392.png": "AZ0030.png",
  "cover_1404.png": "AZ0038.png",
  "cover_1437.png": "ZH0001.png",
  "cover_1451.png": "SW0008.png",
  "cover_1453.png": "SW0004.png",
  "cover_1454.png": "SW0005.png",
  "cover_1456.png": "SW0009.png",
  "cover_1457.png": "SW0007.png",
  "cover_1460.png": "SW0001.png",
  "cover_1462.png": "SW0003.png",
  "cover_1495.png": "HI0004.png",
  "cover_480.png": "AR0055.png",
  "cover_502.png": "AR0023.png",
  "cover_526.png": "AR0130.png",
  "cover_530.png": "AR0109.png",
  "cover_532.png": "AR0213.png",
  "cover_533.png": "AR0245.png",
  "cover_535.png": "AR0088.png",
  "cover_542.png": "AR0101.png",
  "cover_545.png": "AR0138.png",
  "cover_546.png": "AR0208.png",
  "cover_548.png": "AR0071.png",
  "cover_549.png": "AR0119.png",
  "cover_551.png": "AR0117.png",
  "cover_556.png": "AR0134.png",
  "cover_558.png": "AR0139.png",
  "cover_559.png": "AR0240.png",
  "cover_561.png": "AR0083.png",
  "cover_565.png": "AR0187.png",
  "cover_568.png": "AR0220.png",
  "cover_573.png": "AR0225.png",
  "cover_576.png": "AR0082.png",
  "cover_577.png": "AR0218.png",
  "cover_579.png": "AR0166.png",
  "cover_588.png": "AR0235.png",
  "cover_591.png": "AR0047.png",
  "cover_592.png": "AR0128.png",
  "cover_594.png": "AR0184.png",
  "cover_601.png": "AR0044.png",
  "cover_606.png": "AR0105.png",
  "cover_607.png": "AR0148.png",
  "cover_609.png": "AR0028.png",
  "cover_612.png": "AR0170.png",
  "cover_613.png": "AR0153.png",
  "cover_615.png": "AR0125.png",
  "cover_619.png": "AR0094.png",
  "cover_624.png": "AR0219.png",
  "cover_625.png": "AR0132.png",
  "cover_627.png": "AR0151.png",
  "cover_628.png": "AR0146.png",
  "cover_630.png": "AR0118.png",
  "cover_637.png": "AR0133.png",
  "cover_638.png": "AR0234.png",
  "cover_640.png": "AR0149.png",
  "cover_644.png": "AR0041.png",
  "cover_646.png": "AR0053.png",
  "cover_650.png": "AR0079.png",
  "cover_653.png": "AR0034.png",
  "cover_655.png": "AR0158.png",
  "cover_656.png": "AR0059.png",
  "cover_662.png": "AR0014.png",
  "cover_664.png": "AR0163.png",
  "cover_665.png": "AR0129.png",
  "cover_668.png": "AR0048.png",
  "cover_670.png": "AR0204.png",
  "cover_671.png": "AR0227.png",
  "cover_673.png": "AR0078.png",
  "cover_674.png": "AR0206.png",
  "cover_676.png": "AR0192.png",
  "cover_677.png": "AR0203.png",
  "cover_679.png": "AR0124.png",
  "cover_680.png": "AR0131.png",
  "cover_682.png": "AR0150.png",
  "cover_683.png": "AR0024.png",
  "cover_685.png": "AR0182.png",
  "cover_686.png": "AR0052.png",
  "cover_688.png": "AR0165.png",
  "cover_689.png": "AR0026.png",
  "cover_691.png": "AR0217.png",
  "cover_698.png": "AR0137.png",
  "cover_700.png": "AR0226.png",
  "cover_701.png": "AR0202.png",
  "cover_706.png": "AR0116.png",
  "cover_707.png": "AR0171.png",
  "cover_709.png": "AR0006.png",
  "cover_712.png": "AR0185.png",
  "cover_713.png": "AR0096.png",
  "cover_718.png": "AR0197.png",
  "cover_719.png": "AR0237.png",
  "cover_722.png": "AR0214.png",
  "cover_727.png": "AR0154.png",
  "cover_728.png": "AR0126.png",
  "cover_736.png": "AR0020.png",
  "cover_740.png": "AR0201.png",
  "cover_742.png": "AR0249.png",
  "cover_749.png": "AR0179.png",
  "cover_754.png": "AR0011.png",
  "cover_757.png": "AR0065.png",
  "cover_758.png": "AR0062.png",
  "cover_760.png": "AR0084.png",
  "cover_761.png": "AR0058.png",
  "cover_763.png": "AR0001.png",
  "cover_764.png": "AR0159.png",
  "cover_766.png": "AR0143.png",
  "cover_767.png": "AR0092.png",
  "cover_769.png": "AR0025.png",
  "cover_770.png": "AR0250.png",
  "cover_772.png": "AR0009.png",
  "cover_776.png": "AR0169.png",
  "cover_778.png": "AR0195.png",
  "cover_779.png": "AR0142.png",
  "cover_782.png": "AR0061.png",
  "cover_787.png": "AR0228.png",
  "cover_788.png": "AR0246.png",
  "cover_793.png": "AR0183.png",
  "cover_794.png": "AR0174.png",
  "cover_808.png": "AR0164.png",
  "cover_809.png": "AR0175.png",
  "cover_811.png": "AR0068.png",
  "cover_856.png": "TR0016.png",
  "cover_858.png": "TR0038.png",
  "cover_859.png": "TR0025.png",
  "cover_862.png": "TR0023.png",
  "cover_864.png": "TR0033.png",
  "cover_865.png": "TR0042.png",
  "cover_867.png": "TR0021.png",
  "cover_868.png": "TR0048.png",
  "cover_876.png": "TR0031.png",
  "cover_883.png": "TR0041.png",
  "cover_884.png": "TR0024.png",
  "cover_886.png": "TR0032.png",
  "cover_887.png": "TR0046.png",
  "cover_889.png": "TR0036.png",
  "cover_890.png": "TR0027.png",
  "cover_892.png": "TR0040.png",
  "cover_893.png": "TR0022.png",
  "cover_898.png": "TR0037.png",
  "cover_899.png": "TR0045.png",
  "cover_901.png": "TR0007.png",
  "cover_902.png": "TR0013.png",
  "cover_904.png": "TR0035.png",
  "cover_910.png": "TR0030.png",
  "cover_913.png": "TR0028.png",
  "cover_914.png": "TR0039.png",
  "cover_916.png": "TR0019.png",
  "cover_917.png": "TR0047.png",
  "cover_919.png": "TR0010.png",
  "cover_920.png": "TR0008.png",
  "cover_922.png": "TR0018.png",
  "cover_923.png": "TR0011.png",
  "cover_925.png": "TR0044.png",
  "cover_926.png": "TR0050.png",
  "cover_928.png": "TR0049.png",
  "cover_929.png": "TR0020.png",
  "cover_931.png": "TR0034.png",
  "cover_932.png": "TR0026.png",
  "cover_934.png": "TR0029.png",
  "cover_935.png": "TR0017.png",
  "cover_937.png": "TR0015.png",
  "cover_938.png": "TR0043.png",
  "cover_940.png": "AZ0043.png",
  "cover_944.png": "UR0038.png",
  "cover_947.png": "UR0034.png",
  "cover_958.png": "UR0043.png",
  "cover_959.png": "UR0026.png",
  "cover_961.png": "UR0049.png",
  "cover_962.png": "UR0053.png",
  "cover_964.png": "UR0009.png",
  "cover_968.png": "UR0007.png",
  "cover_970.png": "UR0001.png",
  "cover_971.png": "UR0035.png",
  "cover_973.png": "UR0046.png",
  "cover_977.png": "UR0056.png",
  "cover_979.png": "UR0037.png",
  "cover_980.png": "UR0055.png",
  "cover_982.png": "UR0023.png",
  "cover_983.png": "UR0019.png",
  "cover_986.png": "UR0005.png",
  "cover_988.png": "UR0039.png",
  "cover_994.png": "UR0065.png",
  "AR0198.jpeg": "AR0198.jpg",
  "BN0001.jpeg": "BN0001.jpg",
  "BN0005.jpeg": "BN0005.jpg",
  "BN0006.jpeg": "BN0006.jpg",
  "ES0003.jpeg": "ES0003.jpg",
  "ES0005.jpeg": "ES0005.jpg",
  "ES0006.jpeg": "ES0006.jpg",
  "ES0007.jpeg": "ES0007.png",
  "FR0002.jpeg": "FR0002.jpg",
  "FR0006.jpeg": "FR0006.jpg",
  "FR0010.jpeg": "FR0010.jpg",
  "IT0001.jpeg": "IT0001.jpg",
  "IT0002.jpeg": "IT0002.jpg",
  "KU0001.jpeg": "KU0001.jpg",
  "MS0011.jpeg": "MS0011.jpg",
  "MS0012.jpeg": "MS0012.jpg",
  "MS0016.jpeg": "MS0016.jpg",
  "MS0018.jpeg": "MS0018.jpg",
  "MS0021.jpeg": "MS0021.jpg",
  "MS0022.jpeg": "MS0022.jpg",
  "MS0023.jpeg": "MS0023.jpg",
  "MS0024.jpeg": "MS0024.jpg",
  "RU0005.jpeg": "RU0005.jpg",
  "TR0001.jpeg": "TR0001.png",
  "UR0002.jpeg": "UR0002.png",
  "UR0031.jpeg": "UR0031.png",
  "UR0064.jpeg": "UR0064.png",
  "UR0067.jpeg": "UR0067.png",
};

/// Returns the generated transparent derivative for an attachment cover.
String processedCoverAssetPath(String originalPath) {
  const sourceRoot = 'assets/Attachments/COVER/';
  final normalizedPath = normalizedCoverSourcePath(originalPath);
  if (!normalizedPath.startsWith(sourceRoot)) return originalPath;

  final relativePath = normalizedPath.substring(sourceRoot.length);
  final fileName = relativePath.split('/').last;
  final dot = fileName.lastIndexOf('.');
  if (dot <= 0) return normalizedPath;

  final stem = fileName.substring(0, dot);
  final extension = fileName.substring(dot + 1).toLowerCase();
  // PNG covers are already optimized/transparent and stay at their source path.
  if (extension == 'png') return normalizedPath;

  // Processed derivatives are generated only for root-level legacy images.
  // Language-folder assets are loaded directly to avoid changing their location.
  if (relativePath.contains('/')) return normalizedPath;
  return '${sourceRoot}processed/${stem.toUpperCase()}__${extension}.png';
}

/// Normalizes legacy cover names without discarding a language subfolder.
String normalizedCoverSourcePath(String originalPath) {
  const sourceRoot = 'assets/Attachments/COVER/';
  if (!originalPath.startsWith(sourceRoot)) return originalPath;

  final relativePath = originalPath.substring(sourceRoot.length);
  final segments = relativePath.split('/');
  if (segments.length > 2 || segments.any((segment) => segment.isEmpty || segment == '.' || segment == '..')) {
    return originalPath;
  }

  final rawName = segments.last;
  final correctedDots = rawName.replaceFirst(RegExp(r'\\.\\.(?=[^.]+$)'), '.');
  final mappedName = segments.length == 1
      ? (_legacyCoverFileNameMap[correctedDots] ?? correctedDots)
      : correctedDots;
  final match = RegExp(r'^([A-Za-z]{2,8}\\d{4})(\\.[^.]+)$').firstMatch(mappedName);
  final normalizedName = match == null
      ? mappedName
      : '${match.group(1)!.toUpperCase()}${match.group(2)}';
  final normalizedSegments = <String>[
    if (segments.length == 2) segments.first.toUpperCase(),
    normalizedName,
  ];
  return '${sourceRoot}${normalizedSegments.join('/')}';
}

/// Returns compatible locations for covers during the gradual folder migration.
/// Existing root-level assets remain valid; a matching language folder is also tried.
List<String> coverAssetFallbackPaths(String originalPath) {
  const sourceRoot = 'assets/Attachments/COVER/';
  final normalized = normalizedCoverSourcePath(originalPath);
  if (!normalized.startsWith(sourceRoot)) return [normalized];

  final relative = normalized.substring(sourceRoot.length);
  final segments = relative.split('/');
  final fileName = segments.last;
  final candidates = <String>[normalized];

  if (segments.length == 2) {
    candidates.add('${sourceRoot}${fileName}');
  } else {
    final match = RegExp(r'^([A-Z]{2,8}\\d{4}\\.[^.]+)$').firstMatch(fileName);
    if (match != null) {
      final languageFolder = match.group(1)!.replaceFirst(RegExp(r'\\d{4}\\.[^.]+$'), '');
      candidates.add('${sourceRoot}${languageFolder}/${fileName}');
    }
  }

  return candidates.toSet().toList(growable: false);
}
