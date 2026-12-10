#!/usr/bin/env node
// notify.mjs <push message json>: show a push the backend sent (one message from push.sh sent: {"title","body","data",...})
// on the device through the app's own expo-notifications module: ExpoNotificationScheduler with an immediate trigger, called in
// the app's JavaScript over Metro's debugger connection to Hermes (Chrome DevTools Protocol). The app's notification handler,
// received listener and tap routing then see the same title, body and data a delivered push carries; only the delivery (Expo
// and Firebase to the device) is left out, because the run has no Firebase project. The app must be running, in the foreground
// or the background. Prints the notification id.
const message = JSON.parse(process.argv[2] ?? 'null');
if (!message?.data) {
  console.error('usage: notify.mjs <push message json with title, body and data>');
  process.exit(2);
}
const targets = await (await fetch(`${process.env.METRO}/json/list`)).json();
const target = targets.find(item => item.webSocketDebuggerUrl && JSON.stringify(item).includes('gr.skippit.app'));
if (!target) {
  console.error(`notify.mjs: Metro lists no debugger target of the app: ${JSON.stringify(targets)}`);
  process.exit(1);
}
const content = { title: message.title, body: message.body, data: message.data, sound: 'default' };
const call = `globalThis.expo.modules.ExpoNotificationScheduler.scheduleNotificationAsync('verify-' + Date.now(), ${JSON.stringify(content)}, null)`;
const socket = new WebSocket(target.webSocketDebuggerUrl);
let id = 0;
const pending = new Map();
const evaluate = expression =>
  new Promise(resolve => {
    id += 1;
    pending.set(id, resolve);
    socket.send(JSON.stringify({ id, method: 'Runtime.evaluate', params: { expression, returnByValue: true } }));
  });
socket.onmessage = event => {
  const reply = JSON.parse(event.data);
  pending.get(reply.id)?.(reply.result?.result?.value);
  pending.delete(reply.id);
};
setTimeout(() => {
  console.error('notify.mjs: the app did not schedule the notification within 15 s');
  process.exit(1);
}, 15000);
await new Promise((resolve, reject) => {
  socket.onopen = resolve;
  socket.onerror = () => reject(new Error(`notify.mjs: could not open ${target.webSocketDebuggerUrl}`));
});
await evaluate(`globalThis.__verifyNotify = 'pending'; ${call}.then(value => { globalThis.__verifyNotify = 'ok ' + value; }, error => { globalThis.__verifyNotify = 'error ' + error.message; }); 'started'`);
for (;;) {
  const result = await evaluate('globalThis.__verifyNotify');
  if (typeof result === 'string' && result.startsWith('ok ')) {
    console.log(result.slice(3));
    process.exit(0);
  }
  if (typeof result === 'string' && result.startsWith('error ')) {
    console.error(`notify.mjs: ${result}`);
    process.exit(1);
  }
  await new Promise(resolve => setTimeout(resolve, 300));
}
