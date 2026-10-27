const test = require('node:test');
const assert = require('node:assert/strict');
const { EntryPauseRegistry } = require('../pause_registry');

test('tracks entry pauses but ignores breakpoints', () => {
  const registry = new EntryPauseRegistry();
  registry.observe('debug-1', {
    type: 'event',
    event: 'stopped',
    body: { reason: 'entry', threadId: 10 },
  });
  registry.observe('debug-1', {
    type: 'event',
    event: 'stopped',
    body: { reason: 'breakpoint', threadId: 11 },
  });

  assert.deepEqual(registry.pausedThreads('debug-1'), [10]);
});

test('keeps entry workers actionable after continued events until explicitly handled', () => {
  const registry = new EntryPauseRegistry();
  for (const [sessionId, threadId] of [['debug-1', 10], ['debug-1', 12], ['debug-2', 20]]) {
    registry.observe(sessionId, {
      type: 'event',
      event: 'stopped',
      body: { reason: 'entry', threadId },
    });
  }

  registry.observe('debug-1', {
    type: 'event',
    event: 'continued',
    body: { threadId: 10, allThreadsContinued: false },
  });
  registry.observe('debug-1', {
    type: 'event',
    event: 'thread',
    body: { reason: 'exited', threadId: 12 },
  });

  assert.deepEqual(registry.pausedThreads('debug-1'), [10]);
  assert.deepEqual(registry.pausedThreads('debug-2'), [20]);

  registry.removeContinued('debug-1', [10]);
  assert.deepEqual(registry.pausedThreads('debug-1'), []);
});

test('clears all entry pauses when the session terminates', () => {
  const registry = new EntryPauseRegistry();
  registry.observe('debug-1', {
    type: 'event',
    event: 'stopped',
    body: { reason: 'entry', threadId: 10 },
  });
  registry.observe('debug-1', { type: 'event', event: 'terminated' });

  assert.deepEqual(registry.pausedThreads('debug-1'), []);
});
