# TestFlight uploads from GitHub Actions

The workflow in [`.github/workflows/testflight.yml`](../.github/workflows/testflight.yml) archives Road Rage Wallah on a GitHub-hosted `macos-26` runner, signs it for App Store distribution, and uploads the IPA to App Store Connect. After Apple finishes processing, the build appears in TestFlight.

Marketing version stays `1.0.0`. Each workflow run sets `CURRENT_PROJECT_VERSION` to `github.run_number + 1`, so the first CI upload is build `2` and later runs keep increasing.

## Triggers

- Manual: **Actions → TestFlight → Run workflow**
- Automatic: every push to `main`

Until the secrets below exist, a run fails immediately and names each missing secret.

## Signing choice

The workflow uses **manual signing** with a stored Apple Distribution certificate and an App Store provisioning profile. GitHub-hosted runners start with an empty keychain. Automatic signing plus an App Store Connect API key (`-allowProvisioningUpdates`) can mint a new certificate on every run and exhaust Apple's certificate limit. The API key is used only to upload the finished IPA.

## GitHub Actions secrets

Add these under **Settings → Secrets and variables → Actions**. Do not commit any of these values.

| Secret | Value |
| --- | --- |
| `APPLE_TEAM_ID` | 10-character Apple Developer Team ID |
| `APP_STORE_CONNECT_ISSUER_ID` | Issuer ID from App Store Connect → Users and Access → Integrations → App Store Connect API |
| `APP_STORE_CONNECT_KEY_ID` | Key ID of the App Store Connect API key |
| `APP_STORE_CONNECT_PRIVATE_KEY` | Full contents of the downloaded `AuthKey_XXXXXXXXXX.p8` file, including the BEGIN/END lines |
| `BUILD_CERTIFICATE_BASE64` | Base64 of the Apple Distribution certificate exported as a `.p12` that includes the private key |
| `P12_PASSWORD` | Password used when exporting that `.p12` |
| `BUILD_PROVISION_PROFILE_BASE64` | Base64 of the App Store provisioning profile for `com.gautamdn.RoadRageWallah` |
| `KEYCHAIN_PASSWORD` | Optional. If omitted, the workflow generates a throwaway password for the temporary keychain |

Encode binary files without wrapping, for example:

```bash
base64 -i distribution.p12 | tr -d '\n'
base64 -i RoadRageWallah_AppStore.mobileprovision | tr -d '\n'
```

## App Store Connect setup still required

1. Enroll in the Apple Developer Program and note the Team ID.
2. Register the App ID `com.gautamdn.RoadRageWallah`.
3. Create the app record in App Store Connect with that bundle ID, name **Road Rage Wallah**, and SKU of your choice.
4. Create an Apple Distribution certificate, export it with its private key as a `.p12`, and store the base64 plus password as secrets.
5. Create an **App Store** provisioning profile for that App ID and certificate, then store its base64 as a secret.
6. Create an App Store Connect API key with **App Manager** or **Admin** access. Download the `.p8` once; Apple will not show it again.
7. Add the seven required secrets (and optionally `KEYCHAIN_PASSWORD`).
8. Run the workflow. The first successful upload still needs App Store Connect processing, export-compliance answers if Apple asks, and TestFlight tester setup before anyone can install it.

The app Info.plist sets `ITSAppUsesNonExemptEncryption` to `false` so standard HTTPS-only compliance does not stall TestFlight processing.
