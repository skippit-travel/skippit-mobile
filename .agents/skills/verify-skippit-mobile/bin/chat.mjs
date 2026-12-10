#!/usr/bin/env node
// chat.mjs <email> <conversation id> <content>: send a chat message as that account, the way the app does: STOMP CONNECT
// with its bearer token (account.sh token) on ws://<api>/chat/native, SUBSCRIBE to the conversation's topic with a receipt,
// SEND {"content","uuid"} to /app/chat/<id>, and wait for the echo with that uuid. Prints the saved message as one JSON line.
// Exits 1 with the server's ERROR frame, or after 20 s naming the frame it waited for.
import { execFileSync } from 'node:child_process';
import { randomUUID } from 'node:crypto';

const [email, conversationId, content] = process.argv.slice(2);
if (!email || !conversationId || content === undefined) {
  console.error('usage: chat.mjs <email> <conversation id> <content>');
  process.exit(2);
}
const skill = process.env.VERIFY_SKILL;
const token = execFileSync(`${skill}/bin/account.sh`, ['token', email], { encoding: 'utf8' }).trim();
const uuid = randomUUID();
const socket = new WebSocket(`${process.env.API.replace(/^http/, 'ws')}/chat/native`);
let waiting = 'CONNECTED';
const timer = setTimeout(() => fail(`chat.mjs: no ${waiting} frame within 20 s`), 20000);

function fail(message) {
  console.error(message);
  process.exit(1);
}

const frame = (command, headers, body = '') =>
  `${command}\n${Object.entries(headers).map(([key, value]) => `${key}:${value}`).join('\n')}\n\n${body}\0`;

socket.onopen = () => socket.send(frame('CONNECT', { 'accept-version': '1.2', host: 'localhost', 'heart-beat': '0,0', Authorization: `Bearer ${token}` }));
socket.onerror = event => fail(`chat.mjs: WebSocket error ${event.message ?? ''}`);
socket.onmessage = async event => {
  const text = typeof event.data === 'string' ? event.data : Buffer.from(await event.data.arrayBuffer()).toString('utf8');
  for (const raw of text.split('\0')) {
    const trimmed = raw.replace(/^\n+/, '');
    if (!trimmed) continue;
    const [head, ...rest] = trimmed.split('\n\n');
    const [command] = head.split('\n');
    const body = rest.join('\n\n');
    if (command === 'ERROR') fail(`chat.mjs: ERROR frame: ${trimmed}`);
    if (command === 'CONNECTED') {
      waiting = 'RECEIPT';
      socket.send(frame('SUBSCRIBE', { id: 'sub-0', destination: `/topic/conversations/${conversationId}/messages`, receipt: 'subscribed' }));
    } else if (command === 'RECEIPT') {
      waiting = 'MESSAGE echo';
      socket.send(frame('SEND', { destination: `/app/chat/${conversationId}`, 'content-type': 'application/json' }, JSON.stringify({ content, uuid })));
    } else if (command === 'MESSAGE') {
      const message = JSON.parse(body);
      if (message.uuid !== uuid) continue;
      console.log(JSON.stringify(message));
      clearTimeout(timer);
      socket.close();
      process.exit(0);
    }
  }
};
