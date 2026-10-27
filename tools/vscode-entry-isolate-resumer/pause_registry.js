class EntryPauseRegistry {
  constructor(onChange = () => {}) {
    this.sessions = new Map();
    this.onChange = onChange;
  }

  observe(sessionId, message) {
    if (!message || message.type !== 'event') return;

    const event = message.event;
    const body = message.body || {};
    if (event === 'stopped' && String(body.reason).toLowerCase() === 'entry') {
      if (body.threadId === undefined || body.threadId === null) return;
      const threads = this.sessions.get(sessionId) || new Set();
      threads.add(body.threadId);
      this.sessions.set(sessionId, threads);
      this.onChange(sessionId);
      return;
    }

    // Dart-Code can report `continued` while VS Code's Call Stack still shows
    // the ENTRY isolate as paused. Keep it actionable until our command accepts
    // a Continue request or the adapter confirms that the thread has exited.

    if (event === 'thread' && body.reason === 'exited') {
      this.remove(sessionId, body.threadId);
      this.onChange(sessionId);
      return;
    }

    if (event === 'terminated' || event === 'exited') {
      this.sessions.delete(sessionId);
      this.onChange(sessionId);
    }
  }

  pausedThreads(sessionId) {
    return [...(this.sessions.get(sessionId) || [])];
  }

  remove(sessionId, threadId) {
    const threads = this.sessions.get(sessionId);
    if (!threads) return;
    threads.delete(threadId);
    if (threads.size === 0) this.sessions.delete(sessionId);
  }

  removeContinued(sessionId, threadIds) {
    for (const threadId of threadIds) this.remove(sessionId, threadId);
    this.onChange(sessionId);
  }

  clear(sessionId) {
    this.sessions.delete(sessionId);
    this.onChange(sessionId);
  }
}

module.exports = { EntryPauseRegistry };
