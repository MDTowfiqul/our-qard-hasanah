/// Google Sign-In server client ID: the *web* OAuth client ID for
/// Firebase project qard-hasanah-a43c7 (console setup 2026-12-12:
/// Google + Email/Password providers enabled, Android SHA-1
/// registered for com.example.qard_hasanah, authorized domain
/// mdtowfiqul.github.io). A public client identifier, not a secret;
/// the same value is in android/app/google-services.json
/// (oauth_client client_type 3).
const String googleServerClientId =
    '459340972317-8q2v4qjok13i4q6gnsltnn2fsqkt52l1.apps.googleusercontent.com';

bool get googleServerClientIdConfigured =>
    !googleServerClientId.startsWith('TODO');
