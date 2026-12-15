/** @type {import('expo/fingerprint').Config} */
module.exports = {
  ignorePaths: ['mobile-release.json'],
  sourceSkips: [
    'ExpoConfigVersions',
    'ExpoConfigRuntimeVersionIfString',
    'ExpoConfigExtraSection',
    'PackageJsonScriptsAll',
    'GitIgnore',
    'EasJson',
    'Easignore',
    'AutolinkingConfigPaths',
  ],
  extraSources: ['notification-icon', 'android-icon-monochrome'].map(name => ({
    type: 'file',
    filePath: `assets/images/${name}.png`,
    reasons: ['expoConfigExternalFile'],
  })),
};
