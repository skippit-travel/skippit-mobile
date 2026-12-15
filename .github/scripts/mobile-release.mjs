import { execFileSync, spawnSync } from 'node:child_process';
import { appendFileSync, readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';

const {
  APP_DIR = '.',
  TAG_PREFIX = 'v',
  PREVIEW_PROFILE = 'preview',
  PRODUCTION_PROFILE = 'production',
  GITHUB_REPOSITORY,
  GITHUB_STEP_SUMMARY,
} = process.env;
const profileNames = { preview: PREVIEW_PROFILE, production: PRODUCTION_PROFILE };
const releaseFile = join(APP_DIR, 'mobile-release.json');
const platformNames = { android: 'Android', ios: 'iOS' };
const channelNames = ['preview', 'production'];
const unusedBuildStatuses = ['ERRORED', 'CANCELED'];
const sectionPattern = /<!-- mobile-release:start (\{.*\}) -->[\s\S]*?<!-- mobile-release:end -->/;

function input(name, allowed) {
  const value = process.env[name];
  if (!allowed.includes(value)) {
    throw new Error(`${name} must be one of ${allowed.join(', ')}. Got "${value ?? ''}".`);
  }
  return value;
}

function run(command, args, options = {}) {
  try {
    return execFileSync(command, args, {
      encoding: 'utf8',
      stdio: ['pipe', 'pipe', 'inherit'],
      maxBuffer: 64 * 1024 * 1024,
      ...options,
    });
  } catch ({ message }) {
    // the original error carries the command's output, whose download links must stay out of a public log
    throw new Error(message);
  }
}

const git = (...args) => run('git', args).trim();
const gh = (args, stdin) => run('gh', args, { input: stdin });

function eas(profileEnv, ...args) {
  const { GH_TOKEN, ...env } = process.env;
  const output = run('eas', [...args, '--non-interactive', '--json'], {
    cwd: APP_DIR,
    env: { ...env, ...profileEnv },
  });
  return JSON.parse(output);
}

function readProfile(channel, platform) {
  const name = profileNames[channel];
  const { buildProfile, appConfig } = eas({}, 'config', '--platform', platform, '--profile', name);
  const { channel: easChannel, environment, env = {} } = buildProfile;
  if (!easChannel || !environment) {
    throw new Error(`The ${name} profile in eas.json needs both a channel and an environment.`);
  }
  return { name, easChannel, environment, env, configVersion: appConfig.version };
}

function parseVersion(tag) {
  if (!tag.startsWith(TAG_PREFIX)) return null;
  const match = /^(\d+)\.(\d+)\.(\d+)$/.exec(tag.slice(TAG_PREFIX.length));
  return match && match.slice(1).map(Number);
}

const compareVersions = (a, b) => a[0] - b[0] || a[1] - b[1] || a[2] - b[2];

function bumpVersion([major, minor, patch], bump) {
  if (bump === 'major') return [major + 1, 0, 0];
  if (bump === 'minor') return [major, minor + 1, 0];
  return [major, minor, patch + 1];
}

const isAncestor = (ref, descendant) => spawnSync('git', ['merge-base', '--is-ancestor', ref, descendant]).status === 0;

function latestTag() {
  return git('tag', '--list')
    .split('\n')
    .filter(parseVersion)
    .sort((a, b) => compareVersions(parseVersion(a), parseVersion(b)))
    .at(-1);
}

function listReleases() {
  const output = gh([
    'api',
    '--paginate',
    `repos/${GITHUB_REPOSITORY}/releases?per_page=100`,
    '--jq',
    '.[] | select(.draft | not) | {tag: .tag_name, body} | @json',
  ]);
  return output
    .split('\n')
    .filter(Boolean)
    .map(line => JSON.parse(line))
    .filter(({ tag }) => parseVersion(tag))
    .map(({ tag, body }) => {
      const state = sectionPattern.exec(body ?? '')?.[1];
      return { tag, body, channels: state ? JSON.parse(state).channels : {} };
    })
    .sort((a, b) => compareVersions(parseVersion(b.tag), parseVersion(a.tag)));
}

function highestBuiltRuntime(channel, platform) {
  const runtimes = eas({}, 'build:list', '--platform', platform, '--build-profile', profileNames[channel], '--limit', '50')
    .filter(({ status }) => !unusedBuildStatuses.includes(status))
    .map(build => build.runtime?.version ?? '')
    .filter(version => /^\d+$/.test(version))
    .map(Number);
  return Math.max(0, ...runtimes);
}

function planPlatform({ channel, profile, platform, releases, forceBuild, startingRuntime, testedRuntime = 0 }) {
  const released = releases.find(({ channels }) => channels[channel]?.[platform])?.channels[channel][platform];
  const { hash: fingerprint } = eas(profile.env, 'fingerprint:generate', '--platform', platform, '--build-profile', profile.name);
  if (!fingerprint) throw new Error(`EAS returned no ${platform} fingerprint.`);

  const canUpdate = !forceBuild && released?.fingerprint === fingerprint && released.runtime >= testedRuntime;
  if (canUpdate) {
    const { runtime, buildUrl } = released;
    return { delivery: 'update', runtime, fingerprint, buildUrl };
  }

  const highest = Object.fromEntries(
    channelNames.map(name => [
      name,
      Math.max(
        startingRuntime,
        highestBuiltRuntime(name, platform),
        ...releases.map(({ channels }) => channels[name]?.[platform]?.runtime ?? 0)
      ),
    ])
  );
  const runtime = testedRuntime > highest[channel] ? testedRuntime : Math.max(...Object.values(highest)) + 1;
  return { delivery: 'build', runtime, fingerprint };
}

const platformFlag = platforms => (platforms.length === 2 ? 'all' : platforms[0]);

function deliver({ channel, profile, platforms, releases, version, tag, forceBuild, testedRuntimes = {} }) {
  const { runtimeVersion } = JSON.parse(readFileSync(releaseFile, 'utf8'));
  const plan = {};
  for (const platform of platforms) {
    plan[platform] = planPlatform({
      channel,
      profile,
      platform,
      releases,
      forceBuild,
      startingRuntime: Number(runtimeVersion[platform]),
      testedRuntime: testedRuntimes[platform],
    });
    const { delivery, runtime } = plan[platform];
    console.log(`${tag} ${channel} ${platform}: ${delivery}, runtime ${runtime}`);
  }

  for (const platform of platforms) runtimeVersion[platform] = String(plan[platform].runtime);
  writeFileSync(releaseFile, `${JSON.stringify({ version, runtimeVersion }, null, 2)}\n`);

  const toBuild = platforms.filter(platform => plan[platform].delivery === 'build');
  if (toBuild.length > 0) {
    const builds = eas(profile.env, 'build', '--platform', platformFlag(toBuild), '--profile', profile.name, '--message', tag, '--wait');
    for (const platform of toBuild) {
      const build = builds.find(candidate => candidate?.platform.toLowerCase() === platform);
      if (build?.status !== 'FINISHED') {
        throw new Error(`The ${platform} build ended as ${build?.status ?? 'missing'}.`);
      }
      requireRuntime('build', platform, build.runtime?.version, plan[platform].runtime);
      const { ownerAccount, slug } = build.app;
      plan[platform].buildUrl = `https://expo.dev/accounts/${ownerAccount.name}/projects/${slug}/builds/${build.id}`;
    }
  }

  const toUpdate = platforms.filter(platform => plan[platform].delivery === 'update');
  if (toUpdate.length > 0) {
    const updates = eas(
      profile.env,
      'update',
      '--platform',
      platformFlag(toUpdate),
      '--channel',
      profile.easChannel,
      '--environment',
      profile.environment,
      '--message',
      tag
    );
    for (const platform of toUpdate) {
      const update = updates.find(candidate => candidate.platform === platform);
      requireRuntime('update', platform, update?.runtimeVersion, plan[platform].runtime);
      plan[platform].updateUrl = plan[platform].buildUrl.replace(/\/builds\/.*/, `/updates/${update.group}`);
    }
  }

  return plan;
}

function requireRuntime(kind, platform, actual, expected) {
  if (actual === String(expected)) return;
  throw new Error(
    `The ${platform} ${kind} has runtime ${actual}, expected ${expected}. ` + 'Check that the app config reads mobile-release.json.'
  );
}

function renderSection(channels) {
  const rows = channelNames.flatMap(channel =>
    Object.entries(channels[channel] ?? {}).map(([platform, result]) => {
      const { delivery, runtime, buildUrl, updateUrl } = result;
      const links = [updateUrl && `[Update](${updateUrl})`, `[Build](${buildUrl})`];
      const deliveryName = delivery === 'build' ? 'New build' : 'Over-the-air update';
      return `| ${channel} | ${platformNames[platform]} | ${deliveryName} | ${runtime} | ${links.filter(Boolean).join(', ')} |`;
    })
  );
  return [
    `<!-- mobile-release:start ${JSON.stringify({ channels })} -->`,
    '| Channel | Platform | Delivery | Runtime | Expo |',
    '|---|---|---|---|---|',
    ...rows,
    '<!-- mobile-release:end -->',
  ].join('\n');
}

function summarize(tag, section) {
  if (GITHUB_STEP_SUMMARY) appendFileSync(GITHUB_STEP_SUMMARY, `## ${tag}\n\n${section}\n`);
}

function release() {
  const bump = input('BUMP', ['patch', 'minor', 'major']);
  const forceBuild = input('DELIVERY', ['auto', 'runtime']) === 'runtime';
  const channel = input('CHANNEL', channelNames);
  const platform = input('PLATFORM', ['android', 'ios', 'both']);
  const platforms = platform === 'both' ? ['android', 'ios'] : [platform];

  const commit = git('rev-parse', 'HEAD');
  const previousTag = latestTag();
  if (previousTag && !isAncestor(previousTag, commit)) {
    throw new Error(
      `${previousTag} is not part of this commit's history. Start a new run from the latest main, ` +
        'or set another TAG_PREFIX if that tag belongs to something else.'
    );
  }

  const profile = readProfile(channel, platforms[0]);
  const configVersion = parseVersion(`${TAG_PREFIX}${profile.configVersion}`);
  if (!configVersion) {
    throw new Error(`The app config needs a version such as 1.4.2. Got "${profile.configVersion}".`);
  }
  const currentVersion = [configVersion, previousTag && parseVersion(previousTag)].filter(Boolean).sort(compareVersions).at(-1);
  const version = bumpVersion(currentVersion, bump).join('.');
  const tag = `${TAG_PREFIX}${version}`;

  const result = deliver({
    channel,
    profile,
    platforms,
    releases: listReleases(),
    version,
    tag,
    forceBuild,
  });
  const section = renderSection({ [channel]: result });
  summarize(tag, section);
  gh(
    [
      'release',
      'create',
      tag,
      '--target',
      commit,
      '--title',
      tag,
      '--generate-notes',
      '--notes-file',
      '-',
      ...(previousTag ? ['--notes-start-tag', previousTag] : []),
      channel === 'preview' ? '--prerelease' : '--latest',
    ],
    section
  );
}

function findPromotion() {
  const tag = process.env.TAG ?? '';
  const version = parseVersion(tag);
  if (!version) throw new Error(`TAG must look like ${TAG_PREFIX}1.4.0. Got "${tag}".`);

  const releases = listReleases();
  const promoted = releases.find(candidate => candidate.tag === tag);
  const tested = promoted?.channels.preview;
  if (!tested) throw new Error(`${tag} is not a preview release made by the Mobile release workflow.`);
  if (promoted.channels.production) throw new Error(`${tag} is already in production.`);
  const platforms = Object.keys(tested);

  const newerInProduction = releases.filter(other => other.channels.production && compareVersions(parseVersion(other.tag), version) > 0);
  const blocking = newerInProduction.find(({ channels }) => platforms.some(platform => channels.production[platform]));
  if (blocking) {
    throw new Error(`Production already has ${blocking.tag}. To go back, roll back the update on Expo.`);
  }
  return { tag, version, releases, promoted, tested, platforms, isLatest: newerInProduction.length === 0 };
}

function checkPromotion() {
  const { tag } = findPromotion();
  if (!isAncestor(`refs/tags/${tag}`, 'HEAD')) throw new Error(`${tag} is not part of main's history.`);
  console.log(`${tag} can be promoted.`);
}

function promote() {
  const forceBuild = input('DELIVERY', ['auto', 'runtime']) === 'runtime';
  const { tag, version, releases, promoted, tested, platforms, isLatest } = findPromotion();
  if (git('rev-parse', 'HEAD') !== git('rev-parse', `refs/tags/${tag}^{commit}`)) {
    throw new Error(`Check out ${tag} before promoting it.`);
  }

  const production = deliver({
    channel: 'production',
    profile: readProfile('production', platforms[0]),
    platforms,
    releases,
    version: version.join('.'),
    tag,
    forceBuild,
    testedRuntimes: Object.fromEntries(platforms.map(platform => [platform, tested[platform].runtime])),
  });
  const section = renderSection({ ...promoted.channels, production });
  summarize(tag, section);
  gh(
    ['release', 'edit', tag, '--prerelease=false', '--notes-file', '-', ...(isLatest ? ['--latest'] : [])],
    promoted.body.replace(sectionPattern, () => section)
  );
}

const commands = { release, 'check-promotion': checkPromotion, promote };
const command = commands[process.argv[2]];
if (!command) throw new Error('Usage: mobile-release.mjs <release|check-promotion|promote>');
command();
