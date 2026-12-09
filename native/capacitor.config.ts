import type { CapacitorConfig } from '@capacitor/cli';

// NOTE: appId is PROVISIONAL — com.yotuya.hosei is the analog of Sophia's
// com.yotuya.mikata (com.<team>.<app-short>; team is Yotuya). "mikata" alone
// would collide with Sophia's bundle ID, so the university name is used.
// CONFIRM with the team/user BEFORE creating the Apple App ID — a bundle ID
// cannot be changed after store submission. See NATIVE-BASE.md.
const config: CapacitorConfig = {
  appId: 'com.yotuya.hosei',
  appName: '法政生のミカタ',
  webDir: 'www',
  // Startup smoothness (2026-12-09): the LaunchScreen is Hosei orange
  // (#E67E00) and so is the in-page splash; without this the WebView's
  // default background is black, which showed as a ~1.5s black screen
  // between the splash and the first web paint.
  backgroundColor: '#E67E00',
  plugins: {
    // Native sign-in (same as Sophia): the plugin only fetches the provider
    // credential natively; the app finishes sign-in with the Firebase JS
    // SDK (signInWithCredential) so web and native share one auth state.
    FirebaseAuthentication: {
      skipNativeAuth: true,
      providers: ['google.com', 'apple.com'],
    },
    // iCal calendar import (master57): without enabled=true the
    // CapacitorHttp bridge is not exposed natively and fetches fall
    // back to the WebView (CORS-blocked for LMS calendar feeds).
    CapacitorHttp: {
      enabled: true,
    },
  },
};

export default config;
