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
    // LOGIN GATE (2026-12-09, DO NOT RE-ENABLE): CapacitorHttp's
    // `enabled: true` makes the native bridge patch window.fetch and
    // XMLHttpRequest app-wide. That patch breaks Firebase Auth /
    // Firestore traffic (signInWithCredential and the Firestore
    // WebChannel fail; confirmed on-device: Hosei m57 build and
    // Komazawa build 11 both lost login with enabled=true).
    // `enabled` ONLY controls the fetch/XHR patching: the plugin API
    // (CapacitorHttp.get/request), which the iCal import calls
    // directly, keeps working with patching disabled (Capacitor docs).
    // Keep this false. Login working (Google + Apple) is a completion
    // condition for every build.
    CapacitorHttp: {
      enabled: false,
    },
  },
};

export default config;
