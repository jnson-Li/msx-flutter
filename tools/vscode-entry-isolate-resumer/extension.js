const vscode = require('vscode');
const { EntryPauseRegistry } = require('./pause_registry');

const commandId = 'msxEntryIsolateResumer.continueEntryIsolates';
const contextKey = 'msxEntryIsolateResumer.hasEntryPausedThreads';

function activate(context) {
  // 仅记录 ENTRY 暂停事件，避免一键操作误继续用户断点或异常暂停。
  const registry = new EntryPauseRegistry(() => refreshToolbarContext());

  function refreshToolbarContext() {
    const session = vscode.debug.activeDebugSession;
    const hasPausedThreads = session?.type === 'dart' &&
      registry.pausedThreads(session.id).length > 0;
    void vscode.commands.executeCommand('setContext', contextKey, hasPausedThreads);
  }

  context.subscriptions.push(
    vscode.debug.registerDebugAdapterTrackerFactory('dart', {
      createDebugAdapterTracker(session) {
        return {
          onDidSendMessage(message) {
            registry.observe(session.id, message);
          },
        };
      },
    }),
    vscode.debug.onDidChangeActiveDebugSession(refreshToolbarContext),
    vscode.debug.onDidStartDebugSession(refreshToolbarContext),
    vscode.debug.onDidTerminateDebugSession((session) => {
      registry.clear(session.id);
      refreshToolbarContext();
    }),
    vscode.commands.registerCommand(commandId, async () => {
      const session = vscode.debug.activeDebugSession;
      if (!session || session.type !== 'dart') {
        void vscode.window.showInformationMessage(
          '请先启动或选中一个 Dart/Flutter 调试会话。',
        );
        return;
      }

      const threadIds = registry.pausedThreads(session.id);
      if (threadIds.length === 0) {
        void vscode.window.showInformationMessage(
          '当前没有检测到因 ENTRY 暂停的 Worker。',
        );
        return;
      }

      let requested = 0;
      let adapterAccepted = 0;
      const failures = [];
      const acceptedThreadIds = [];
      // 用 DAP 原始线程 ID 定向恢复目标 isolate，避免 VS Code 内部命令找不到
      // 线程时静默回退到焦点线程（这会错误地继续 main isolate）。
      for (const threadId of threadIds) {
        try {
          const dapThreadId = Number(threadId);
          if (!Number.isSafeInteger(dapThreadId)) {
            throw new Error('DAP threadId 不是有效整数');
          }
          await session.customRequest('continue', {
            threadId: dapThreadId,
            singleThread: true,
          });
          adapterAccepted += 1;
          requested += 1;
          acceptedThreadIds.push(threadId);
        } catch (error) {
          failures.push(`Dart 调试适配器未接受 thread ${threadId}：${String(error)}`);
        }
      }

      // Clear only after this extension's targeted request is accepted. A
      // generic `continued` event alone can leave the Call Stack UI stale.
      registry.removeContinued(session.id, acceptedThreadIds);
      refreshToolbarContext();
      if (failures.length > 0) {
        void vscode.window.showWarningMessage(
          `继续请求：已向 ${requested}/${threadIds.length} 个 Worker 发送，Dart 调试适配器确认 ${adapterAccepted}；仍显示暂停的线程会保留在列表中。`,
        );
      } else {
        void vscode.window.showInformationMessage(
          `已向 ${requested} 个 Worker 发送定向继续请求，Dart 调试适配器确认 ${adapterAccepted} 个；收到继续事件后才会从列表移除。`,
        );
      }
    }),
  );

  refreshToolbarContext();
}

function deactivate() {}

module.exports = { activate, deactivate };
