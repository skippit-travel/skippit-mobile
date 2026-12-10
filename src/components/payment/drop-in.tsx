import type { Ref } from 'react';
import { StyleSheet } from 'react-native';
import { WebView, type WebViewMessageEvent, type WebViewProps } from 'react-native-webview';
import { colors } from '@/styles/theme';
import { config } from '@/utils/config';

export type DropInHandle = WebView<WebViewProps>;

export type DropInMessage = { type: 'ready' } | { type: 'failed' } | { type: 'invalid' } | { type: 'nonce'; nonce: string };

const DROP_IN_SCRIPT = 'https://js.braintreegateway.com/web/dropin/1.48.0/js/dropin.min.js';
const DROP_IN_INTEGRITY = 'sha384-p3+mVEfgBEFnRcczC8DVskFaVK22CKiBYSOBstELTgl34BcRrgHrMCLM7JX796H6';

export const requestNonce = 'requestNonce(); true;';
export const clearCard = 'clearCard(); true;';

const page = (clientToken: string) => `<!doctype html>
<html>
<head>
<meta name="viewport" content="width=device-width, initial-scale=1, maximum-scale=1">
<style>body { margin: 0; padding: 0 2px; font-family: sans-serif; color: ${colors.body}; }</style>
<script>
  const send = message => window.ReactNativeWebView.postMessage(JSON.stringify(message));
  let instance;
  function start() {
    braintree.dropin
      .create({ authorization: ${JSON.stringify(clientToken).replace(/</g, '\\u003c')}, container: '#dropin', card: { cardholderName: { required: true } } })
      .then(created => { instance = created; send({ type: 'ready' }); })
      .catch(() => send({ type: 'failed' }));
  }
  function requestNonce() {
    if (!instance) return send({ type: 'invalid' });
    instance.requestPaymentMethod()
      .then(payload => send({ type: 'nonce', nonce: payload.nonce }))
      .catch(() => send({ type: 'invalid' }));
  }
  function clearCard() {
    instance.clearSelectedPaymentMethod();
  }
</script>
<script src="${DROP_IN_SCRIPT}" integrity="${DROP_IN_INTEGRITY}" crossorigin="anonymous" onload="start()" onerror="send({ type: 'failed' })"></script>
</head>
<body><div id="dropin"></div></body>
</html>`;

type Props = { ref: Ref<DropInHandle>; clientToken: string; onMessage: (message: DropInMessage) => void };

const DropIn = ({ ref, clientToken, onMessage }: Props) => (
  <WebView<WebViewProps>
    ref={ref}
    source={{ html: page(clientToken), baseUrl: config.webUrl }}
    onMessage={(event: WebViewMessageEvent) => onMessage(JSON.parse(event.nativeEvent.data) as DropInMessage)}
    onRenderProcessGone={() => onMessage({ type: 'failed' })}
    onContentProcessDidTerminate={() => onMessage({ type: 'failed' })}
    style={styles.webView}
  />
);

export default DropIn;

const styles = StyleSheet.create({
  webView: { flex: 1, backgroundColor: colors.white },
});
