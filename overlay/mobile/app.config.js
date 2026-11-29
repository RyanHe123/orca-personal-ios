// Bare expo-notifications defaults to sandbox entitlements while non-dev push-token.ts reports production, silently losing TestFlight/App Store pushes.
// Derive APNs mode from release workflow env; Expo still supplies app.json, including Fastlane version/buildNumber rewrites, for everything else.
const APS_ENVIRONMENT =
  process.env.ORCA_IOS_APS_ENVIRONMENT === 'production' ? 'production' : 'development'
const PERSONAL_BUILD = process.env.ORCA_PERSONAL_BUILD === '1'

module.exports = ({ config }) => {
  const projectId = process.env.ORCA_PERSONAL_PROJECT_ID
  if (
    PERSONAL_BUILD &&
    projectId &&
    !/^[0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12}$/i.test(projectId)
  ) {
    throw new Error('ORCA_PERSONAL_PROJECT_ID must be your Expo project UUID')
  }
  const entitlements = { ...config.ios?.entitlements }
  if (PERSONAL_BUILD) {
    delete entitlements['aps-environment']
  } else {
    entitlements['aps-environment'] = APS_ENVIRONMENT
  }
  return {
    ...config,
    ...(PERSONAL_BUILD
      ? {
          name: 'Orca Personal',
          slug: 'orca-personal',
          scheme: 'orca-personal',
          owner: process.env.ORCA_PERSONAL_OWNER,
          extra: {
            ...config.extra,
            personalBuild: true,
            eas: projectId ? { projectId } : undefined
          }
        }
      : {}),
    // `expo run` installs a dev-client build cached for the current native fingerprint instead of
    // rebuilding; scripts/native-client.mjs populates the cache.
    buildCacheProvider: { plugin: './scripts/native-build-cache.cjs' },
    ios: {
      ...config.ios,
      ...(PERSONAL_BUILD ? { bundleIdentifier: 'cn.ryanbox.orca.personal' } : {}),
      entitlements
    },
    plugins: (config.plugins ?? []).map((plugin) =>
      plugin === 'expo-notifications'
        ? [
            'expo-notifications',
            {
              enableRemoteNotifications: !PERSONAL_BUILD,
              enableBackgroundRemoteNotifications: !PERSONAL_BUILD,
              mode: APS_ENVIRONMENT,
              icon: './assets/notification-icon.png'
            }
          ]
        : plugin
    )
  }
}
