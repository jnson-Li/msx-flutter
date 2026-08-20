#!/bin/sh

# 下载L10n翻译文件的函数
donloadL10n() {
    count=0
    flag=0
    while [ 0 -eq 0 ]
    do
        echo "...........开始下载翻译.........."
        echo "正在同步 Lokalise 字符串到项目里:(需要提前下载lokalise2,下载方式可见lark文档【新手引导】)"
        response=$(lokalise2 \
            file download \
                --token ae65ba231a29cd3437dff8e199ac35d9ddc622e4 \
                --project-id 5808405768f1f062599015.55456878 \
                --filter-langs en,cn,zh_TW,zh_CN,ja,ko,vi,th,ms \
                --language-mapping '[{"original_language_iso":"cn","custom_language_iso":"zh"},{"original_language_iso":"cn","custom_language_iso":"zh_CN"} ]' \
                --format arb \
                --async \
                --original-filenames=false \
                --bundle-structure intl_%LANG_ISO%.%FORMAT% \
                --export-empty-as base \
                --export-sort a_z \
                --unzip-to ./lib/l10n \
                --replace-breaks=false  \
                --include-pids 9623491568f2049c48fe56.53969131
                )
        echo "下载返回值${response}"
        result=$(echo $response | grep "Unzipping to ./lib/l10n...")
        if [[ "$result" != "" ]]; then
            flag=0
        else
            flag=1
        fi
        if [ $flag -eq 0 ]; then
            echo "...........翻译下载成功.........."
            break
        else
            count=$((count+1))
            if [ ${count} -eq 6 ]; then
                echo 'timeout, exit.'
                break
            fi
            echo "...............翻译下载失败重试第${count}次.........."
            sleep 2
        fi
    done
}

# Add the function to replace placeholders in .arb files
replace_placeholders() {
    echo "...........修改占位品牌相关.........."
    for file in ./lib/l10n/*.arb; do
        echo "正在修改 $file"

        sed -i '' -e 's/{appUpperHost}/MXCM/g' \
                  -e 's/{appLowerHost}/MXCM/g' \
                  -e 's/{appHost}/www.mxcm.com/g' \
                  -e 's/{otcTgId}/MXCM.com_Windy/g' \
                  -e 's/{exChainName}/MXCM Smart Chain/g' \
                  -e 's/{appCard}/MXCMCard/g' \
                  -e 's/{exPay}/MXCMPay/g' \
                  -e 's/{appCamelHost}/MXCM/g' \
                  -e 's/{appName}/MXCM/g' \
                  -e 's/{exCoin}/MXCM/g' \
                  -e 's/{appSupportEmail}/support@mxcm.com/g' \
                  "$file"
        echo "修改成功: $file"
    done
}

# 检查并修改无效键和占位符
check_and_fix_invalid_keys() {
    # 扫描所有 .arb 文件，查找类似 USER-LOGIN-0, USER-LOGIN-1, USER-LOGIN-2 等无效键
    echo "...........检查并修改无效键.........."

    # 使用正则表达式查找类似 USER-LOGIN-数字 的键
    invalid_keys=$(grep -r "USER-LOGIN-[0-9]" ./lib/l10n)

    if [ ! -z "$invalid_keys" ]; then
        echo "发现无效键：${invalid_keys}"

        # 使用 sed 修改所有 USER-XX-数字 格式的键
        # 将 USER-XX-数字 修改为 USER_XX_数字 格式
        find ./lib/l10n -type f -name "*.arb" -exec sed -i '' 's/USER-\([^ ]*\)-\([0-9]*\)/USER_\1_\2/g' {} \;
        find ./lib/l10n -type f -name "*.arb" -exec sed -i '' 's/CONTRACT_1093-1108_title/CONTRACT_1093_1108_title/g' {} \;

        echo "已自动修改无效键 USER-XX-数字 为 USER_XX_数字"
    else
        echo "没有发现无效键。"
    fi
}

# 执行翻译下载函数
donloadL10n

replace_placeholders

if [ $? -eq 0 ]; then
  echo "...........依赖解析成功.........."

  # 检查并修复无效键和占位符
  check_and_fix_invalid_keys

  # 使用 FVM 的 Dart 版本生成本地化文件
  echo "...........生成本地化文件.........."
  dart run lokalise_flutter_sdk:gen-lok-l10n

  if [ $? -eq 0 ]; then
    echo "...........更新成功.........."
  else
    echo "...........生成本地化文件失败.........."
    exit 1
  fi
else
  echo "...........依赖解析失败.........."
  exit 1
fi
