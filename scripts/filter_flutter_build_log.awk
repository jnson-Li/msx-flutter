# CI 平衡构建日志：保留阶段进度和真实错误，过滤高频环境及文件明细。
# 本地 FILTER_FULL_XCODE=1：进入 Xcode build 后原样输出，避免丢失编译上下文。
BEGIN {
  full_xcode = ENVIRON["FILTER_FULL_XCODE"] == "1"
  in_xcode_build = 0
  in_plutil_output = 0
}

{
  lower = tolower($0)
}

in_plutil_output && /Exit code .*plutil -convert xml1 -o -/ {
  print
  fflush()
  in_plutil_output = 0
  next
}

in_plutil_output {
  next
}

/plutil -convert xml1 -o -/ {
  # Flutter verbose 使用 plutil -o - 读取 plist；这里只保留命令和退出码，
  # 隐藏中间 XML，避免把完整 Info.plist 内容刷入本地或 CI 日志。
  print
  fflush()
  in_plutil_output = 1
  next
}

# CI 页面不打印 Pods 的重复编译摘要和底层编译器命令；这些内容会在
# flutter-build-raw.log 中完整保留，避免大量依赖目标触发 GitLab 4 MB 日志上限。
in_xcode_build && !full_xcode && /from project 'Pods'/ && /CompileC |CompileSwift|SwiftCompile|SwiftDriver|Ld |Link |CodeSign / {
  next
}

in_xcode_build && !full_xcode && /\/(clang|swiftc|ld|libtool)([[:space:]]|$)/ {
  next
}

/Running Xcode build/ {
  in_xcode_build = 1
}

# 这里只保留 Xcode 实际输出的构建动作，不生成自定义的阶段名称。
# 同一条日志既适用于 CI 过滤模式，也适用于本地完整 Xcode 输出模式。
in_xcode_build && /note: Building targets|note: Target dependency graph|Check dependencies|WriteAuxiliaryFile|MkDir |PhaseScriptExecution|xcode_backend\.sh|CompileC |CompileSwift|SwiftCompile|SwiftCompileSources|SwiftDriver|CompileAssetCatalog|CompileStoryboard|CompileXIB|ProcessInfoPlistFile|ProcessXCFramework|GenerateAssetSymbols|Ld |LinkStoryboards|Link |CodeSign |ProcessProductPackaging|ValidateEmbeddedBinary|Validate |Touch |CopySwiftLibs|RegisterExecutionPolicyException|PBXCp |CpResource |Archive succeeded|Archive failed|BUILD SUCCEEDED|BUILD FAILED|exportArchive/ {
  print
  fflush()
  next
}

in_xcode_build && full_xcode {
  print
  fflush()
  next
}

/Found plugin / { next }
/Generating (module map|umbrella header|Info\.plist|dummy source)/ { next }
/Build settings for action / { next }
/^[[:space:]]*[A-Z][A-Z0-9_]*[[:space:]]* = / { next }
# Flutter verbose 会给 Xcode 脚本加时间前缀，例如 `[ +3 ms] export ...`；
# 路径变量可能包含几十 KB 的 Pods/DerivedData 路径，只保留开头用于定位。
/(^|[[:space:]])export (FRAMEWORK_SEARCH_PATHS|HEADER_SEARCH_PATHS|LIBRARY_SEARCH_PATHS|SWIFT_INCLUDE_PATHS|OTHER_LDFLAGS)/ {
  print substr($0, 1, 600) " ... [long path truncated]"
  fflush()
  next
}
/^[[:space:]]*copying file / { next }
/IDEDistributionItem init/ { next }
/Generating deterministic UUIDs|Stabilizing target UUIDs|Running post install hooks/ { next }
/Cleaning up sandbox directory|Writing Xcode project file|Writing Lockfile|Writing Manifest/ { next }
/CDN: trunk Relative path/ { next }

/Installing target / {
  line = $0
  sub(/^.*Installing target /, "Installing target ", line)
  print line
  fflush()
  next
}
/Integrating target / {
  line = $0
  sub(/^.*Integrating target /, "Integrating target ", line)
  print line
  fflush()
  next
}

/CompileC |CompileSwift|SwiftCompile|SwiftDriver|Ld |LinkStoryboards|CompileAssetCatalog|CompileStoryboard|CompileXIB|ProcessInfoPlistFile|ProcessXCFramework|CopySwiftLibs|Embed Pods Frameworks|CodeSign |Validate |GenerateDSYMFile|ProcessProductPackaging|PBXCp |CpResource / {
  print
  fflush()
  next
}

lower ~ /(^|[[:space:]])(error|fatal|failed|exception)(:|[[:space:]])/ {
  print
  fflush()
  next
}

lower ~ /(^|[[:space:]])warning:/ && !/Pods|Found plugin|Generating|Installing target|Integrating target/ {
  print
  fflush()
  next
}

/Archiving |Running pod install|Pod installation complete|Pods installed|Running Xcode build|Xcode archive done|Building |Exported |EXPORT (SUCCEEDED|FAILED)|Built IPA|Running .*script|PhaseScriptExecution|CompileSwiftSources|Touch |Archive succeeded|Archive failed|BUILD SUCCEEDED|BUILD FAILED|exportArchive/ {
  print
  fflush()
  next
}

length($0) > 1200 {
  print substr($0, 1, 1200) " ... [line truncated]"
  fflush()
}
