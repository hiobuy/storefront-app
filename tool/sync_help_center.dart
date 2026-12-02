// Run from the repo root: fvm dart run tool/sync_help_center.dart
// Reads the website repo (default ../open-source-store, override with STORE_REPO=<path>).
// Needs `cwebp` (brew install webp): PNG / JPEG images ship as WebP, which
// lib/features/help_center/data/help_content.dart maps the site paths to.
import 'dart:convert';
import 'dart:io';

void main() {
  final store = Platform.environment['STORE_REPO'] ?? '../open-source-store';
  final source = Directory('$store/src/content/help-center');
  final destination = Directory('assets/help_center')..createSync();
  final files = <String, File>{
    for (final file in source.listSync().whereType<File>())
      if (file.path.endsWith('.json')) file.uri.pathSegments.last: file,
  };

  // The site's explicit article order controls both curated and search lists.
  final server = File('$store/src/lib/server/help-center.ts')
      .readAsStringSync();
  final imports = {
    for (final match in RegExp(
      r'import (\w+) from "@/content/help-center/([^"]+\.json)";',
    ).allMatches(server))
      match[1]!: match[2]!,
  };
  final names = RegExp(r'const articles: HelpCenterArticle\[\] = \[([^\]]+)\]')
      .firstMatch(server)![1]!;
  final order = [
    for (final name in names.split(',').map((name) => name.trim()))
      if (name.isNotEmpty) imports[name]!,
  ];
  if (order.toSet().length != order.length ||
      order.length != files.length - 1 ||
      !order.every(files.containsKey)) {
    throw StateError('The Help Center JSON files differ from the site index.');
  }

  final images = <String>{};
  final imagePath = RegExp(r'/assets/help-center/([\w.-]+)');
  for (final file in files.values) {
    for (final match in imagePath.allMatches(file.readAsStringSync())) {
      images.add(match[1]!);
    }
  }
  final raster = RegExp(r'\.(png|jpe?g)$', caseSensitive: false);
  for (final image in images) {
    final source = File('$store/public/assets/help-center/$image');
    if (!raster.hasMatch(image)) {
      files[image] = source;
      continue;
    }
    final name = image.replaceFirst(raster, '.webp');
    final output = File('${destination.path}/$name');
    final result = Process.runSync('cwebp', [
      '-quiet',
      '-q',
      '85',
      '-m',
      '6',
      source.path,
      '-o',
      output.path,
    ]);
    if (result.exitCode != 0) {
      throw StateError('cwebp failed for $image: ${result.stderr}');
    }
    files[name] = output;
  }
  for (final entry in files.entries) {
    final target = '${destination.path}/${entry.key}';
    if (entry.value.path != target) entry.value.copySync(target);
  }

  const index = 'article_order.json';
  files[index] = File('${destination.path}/$index')
    ..writeAsStringSync('${jsonEncode(order)}\n');
  for (final file in destination.listSync().whereType<File>()) {
    if (!files.containsKey(file.uri.pathSegments.last)) file.deleteSync();
  }
  final bytes = files.values.fold(0, (sum, file) => sum + file.lengthSync());
  stdout.writeln(
    'Synced ${order.length} articles, ${images.length} images, $bytes bytes.',
  );
}
