# MSX Dart Entry Isolate Resumer

为当前 Dart/Flutter 调试会话提供“一键继续所有 ENTRY 暂停 Worker”命令。扩展只记录调试适配器报告为 `ENTRY` 的线程，不会继续断点、异常或手动暂停的线程。收到 `continued` 事件时会暂时保留这些线程，因为 Dart-Code 与 VS Code 调用堆栈可能短暂不同步；点击本扩展的按钮并收到 Continue 请求成功响应后，才清除对应记录。线程退出或调试会话结束时也会清除。

## 使用

安装后，在调试工具栏点击继续图标旁的 MSX 图标，或在命令面板运行：

`Run and Debug: MSX: Continue All Entry-Paused Workers`

扩展会按 Dart 调试器的线程语义逐个调用 VS Code 的线程级 Continue 命令，并显示处理数量。这样 VS Code 会同步刷新 Call Stack 中线程的暂停状态。需要在启动调试会话前启用扩展，以便记录所有 isolate 的 ENTRY 暂停事件。

## 本地开发和测试

```sh
cd tools/vscode-entry-isolate-resumer
node --check extension.js
npm test
```

在 VS Code 中打开本目录并按 `F5`，可启动 Extension Development Host 验证命令和调试工具栏按钮。

## 打包安装

安装 `@vscode/vsce` 后，在本目录运行 `vsce package` 生成 VSIX，再通过 VS Code 的“Extensions: Install from VSIX...”安装。安装扩展后重载 VS Code。
