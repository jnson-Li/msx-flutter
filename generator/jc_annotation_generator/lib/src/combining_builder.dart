import 'dart:async';
import 'dart:io';
import 'package:build/build.dart';
import 'package:glob/glob.dart';
import 'package:jc_annotation_generator/src/utils.dart';

Builder generatorCombiningBuilder(
    BuilderOptions options, Map<String, List<String>> buildExtensions, String outputName, String pattern) {
  return CombiningBuilder(buildExtensions, outputName, pattern);
}

class CombiningBuilder extends Builder {
  Map<String, List<String>> argBuildExtensions;
  String argOutputName;
  String argPattern;

  CombiningBuilder(this.argBuildExtensions, this.argOutputName, this.argPattern);

  bool hasBuild = false;
  AssetId? outId;

  List<String> preprocessing(List<String> parts) {
    return parts;
  }

  List<String> postprocessing(List<String> parts) {
    return parts;
  }

  @override
  FutureOr<void> build(BuildStep buildStep) async {
    if (hasBuild) {
      return;
    }
    if (!hasBuild) {
      hasBuild = true;
    }
    var inputId = buildStep.inputId;
    outId ??= AssetId(inputId.package, "lib/generated/$argOutputName${argBuildExtensions.entries.first.value.first}");
    var assetIds = await buildStep.findAssets(Glob(argPattern)).toList();
    List<String> parts =
        await Stream.fromIterable(assetIds).asyncMap((event) => buildStep.readAsString(event)).toList();
    parts = preprocessing(parts);
    List<String> allImport = [];
    Map<String, Map<String, String>> partImportPackage = {};
    for (String p in parts) {
      List<String> lines = p.split("\n");
      Map<String, String> partImport = {};
      List<String> code = [];
      bool nextIsImport = false;
      String preLine = "";
      for (var line in lines) {
        var l = line;
        if (nextIsImport) {
          l = "${preLine.trim()} ${line.trim()}";
        }
        if (l.startsWith("import")) {
          bool isCompleteImportLine = l.trim().endsWith(';');
          if (isCompleteImportLine) {
            String pack = l.substring(l.indexOf("'") + 1, l.lastIndexOf("'"));
            String alias = l.substring(l.lastIndexOf(' '), l.lastIndexOf(';'));
            if (!allImport.contains(pack)) {
              allImport.add(pack);
            }
            partImport[pack] = alias.trim();
            nextIsImport = false;
          } else {
            preLine = l;
            nextIsImport = true;
          }
        } else {
          if (!l.startsWith("// ")) {
            code.add(l);
          }
        }
      }
      partImportPackage[code.join('\n')] = partImport;
    }
    allImport.sort();
    String importsCode = allImport.map((e) {
      return "import '$e' as _i${allImport.indexOf(e)};";
    }).join('\n');
    List<String> newCode = [importsCode];

    for (var code in partImportPackage.keys) {
      var thisImportMap = partImportPackage[code];
      String newCode1 = code;
      for (var pack in thisImportMap!.keys) {
        String alias = thisImportMap[pack]!;
        newCode1 = newCode1.replaceAll("$alias.", "${alias}00.");
      }

      for (var pack in thisImportMap.keys) {
        String alias = thisImportMap[pack]!;
        int newIndex = allImport.indexOf(pack);
        newCode1 = newCode1.replaceAll("${alias}00.", "_i$newIndex.");
      }

      newCode.add(newCode1.trim());
    }

    var dist = File(outId!.path);
    bool existsDir = await dist.parent.exists();
    if (!existsDir) {
      await dist.parent.create();
    }
    var fistWriter = dist.openSync(mode: FileMode.write);
    newCode = postprocessing(newCode);
    fistWriter.writeString(formatCodeByString(newCode.join("\n\n")));
  }

  @override
  Map<String, List<String>> get buildExtensions => argBuildExtensions;
}
