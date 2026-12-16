import { execFileSync, spawnSync } from 'node:child_process';
import { randomUUID } from 'node:crypto';
import { appendFileSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, relative } from 'node:path';
import { setTimeout as sleep } from 'node:timers/promises';
import { parseArgs } from 'node:util';

const usage = `Usage:
  mobile:release [--bump patch|minor|major] [--delivery auto|runtime]
                 [--channel preview|production] [--platform android|ios|both]
  mobile:promote <tag> [--delivery auto|runtime]`;

const readJson = (file) => JSON.parse(readFileSync(file, 'utf8'));

const appDir = join(import.meta.dirname, '..');
const settings = {
  tagPrefix: 'v',
  profiles: { preview: 'preview', production: 'production' },
  versionFiles: ['package.json'],
  install: 'pnpm install --frozen-lockfile',
  eas: 'pnpm dlx eas-cli@28.3.1',
  ...readJson(join(appDir, 'mobile-release.config.json')),
};
const releaseFileName = 'mobile-release.json';
const channelNames = ['preview', 'production'];
const platformNames = { android: 'Android', ios: 'iOS' };
const defaults = { bump: 'patch', delivery: 'auto', channel: 'preview', platform: 'android' };
const choices = {
  bump: ['patch', 'minor', 'major'],
  delivery: ['auto', 'runtime'],
  channel: channelNames,
  platform: ['android', 'ios', 'both'],
};
const lockRef = 'refs/mobile-release/lock';
const pollInterval = 30_000;
const stoppedBuildStatuses = ['ERRORED', 'CANCELED', 'PENDING_CANCEL'];
const sectionPattern =
  /<!-- mobile-release:start (\{.*\}) -->[\s\S]*?<!-- mobile-release:end -->/;
const systemVariables =
  /^(PATH|HOME|USER|LOGNAME|SHELL|TERM|LANG|LC_.*|TZ|TMPDIR|TEMP|TMP|XDG_.*|PNPM_HOME|COREPACK_.*|CI|EXPO_TOKEN|NODE_EXTRA_CA_CERTS|SSL_CERT_.*|https?_proxy|no_proxy)$/i;

const interruption = new AbortController();
for (const signal of ['SIGINT', 'SIGTERM', 'SIGHUP']) process.on(signal, () => interruption.abort());

async function pause(milliseconds) {
  try {
    await sleep(milliseconds, undefined, { signal: interruption.signal });
  } catch {
    throw new Error('Interrupted. Builds that already started continue on Expo. Run the same command to continue.');
  }
}

async function step(message) {
  await pause(1);
  console.log(message);
}

function run(command, args, options = {}) {
  try {
    return execFileSync(command, args, {
      encoding: 'utf8',
      stdio: [options.input === undefined ? 'inherit' : 'pipe', 'pipe', 'inherit'],
      maxBuffer: 64 * 1024 * 1024,
      ...options,
    });
  } catch ({ message }) {
    // Node prints the original error with the command's output, and EAS output contains download links.
    throw new Error(message.trim());
  }
}

const repoRoot = run('git', ['-C', appDir, 'rev-parse', '--show-toplevel']).trim();
const appPath = relative(repoRoot, appDir);
const releasePath = join(appPath, releaseFileName);
const versionPaths = settings.versionFiles.map((file) => join(appPath, file));
const git = (...args) => run('git', args, { cwd: repoRoot }).trim();
const gitSucceeds = (...args) =>
  spawnSync('git', args, { cwd: repoRoot, stdio: 'ignore' }).status === 0;
const isAncestor = (commit, descendant) =>
  gitSucceeds('merge-base', '--is-ancestor', commit, descendant);

function gh(args, input) {
  const repository = /[:/]([^/:]+\/[^/]+?)(\.git)?\/?$/.exec(git('remote', 'get-url', 'origin'))?.[1];
  return run('gh', args, { cwd: repoRoot, input, env: { ...process.env, GH_REPO: repository } });
}

function easEnvironment(profileEnv) {
  const system = Object.entries(process.env).filter(([name]) => systemVariables.test(name));
  return { ...Object.fromEntries(system), ...profileEnv, EXPO_NO_DOTENV: '1' };
}

function eas(dir, profileEnv, ...args) {
  const [command, ...commandArgs] = settings.eas.split(' ');
  const output = run(command, [...commandArgs, ...args, '--json'], {
    cwd: dir,
    env: easEnvironment(profileEnv),
  });
  return JSON.parse(output);
}

function requireExpoAccount() {
  const [command, ...commandArgs] = settings.eas.split(' ');
  const { status } = spawnSync(command, [...commandArgs, 'whoami'], {
    cwd: appDir,
    env: easEnvironment({}),
    stdio: ['ignore', 'ignore', 'inherit'],
  });
  if (status !== 0) {
    throw new Error(`Expo refused the request. Run "${settings.eas} login", or set EXPO_TOKEN in CI.`);
  }
}

function installDependencies(root) {
  const { GH_TOKEN, GITHUB_TOKEN, EXPO_TOKEN, ...env } = process.env;
  execFileSync(settings.install, { cwd: root, env, shell: true, stdio: 'inherit' });
}

function parseVersion(tag) {
  if (!tag.startsWith(settings.tagPrefix)) return null;
  const match = /^(\d+)\.(\d+)\.(\d+)$/.exec(tag.slice(settings.tagPrefix.length));
  return match && match.slice(1).map(Number);
}

const compareVersions = (a, b) => a[0] - b[0] || a[1] - b[1] || a[2] - b[2];

function bumpVersion([major, minor, patch], bump) {
  if (bump === 'major') return [major + 1, 0, 0];
  if (bump === 'minor') return [major, minor + 1, 0];
  return [major, minor, patch + 1];
}

function setVersion(file, version) {
  const text = readFileSync(file, 'utf8');
  const { version: current } = JSON.parse(text);
  let remaining = JSON.parse(text).packages?.['']?.version ? 2 : 1;
  const updated = text.replace(/("version"\s*:\s*)"([^"]*)"/g, (match, key, value) =>
    value === current && remaining-- > 0 ? `${key}"${version}"` : match,
  );
  if (JSON.parse(updated).version !== version) throw new Error(`Could not set the version in ${file}.`);
  writeFileSync(file, updated);
}

const writeRelease = (dir, state) =>
  writeFileSync(join(dir, releaseFileName), `${JSON.stringify(state, null, 2)}\n`);

function acquireLock(command) {
  const holder = process.env.GITHUB_RUN_ID
    ? `GitHub Actions run ${process.env.GITHUB_RUN_ID}`
    : git('config', '--default', 'someone', 'user.name');
  const emptyTree = run('git', ['hash-object', '-t', 'tree', '-w', '--stdin'], { cwd: repoRoot, input: '' }).trim();
  const identity = { NAME: 'mobile-release', EMAIL: 'mobile-release@localhost' };
  const lock = run(
    'git',
    ['commit-tree', emptyTree, '-m', `${command}, started by ${holder} at ${new Date().toISOString()}`, '-m', randomUUID()],
    {
      cwd: repoRoot,
      env: {
        ...process.env,
        GIT_AUTHOR_NAME: identity.NAME,
        GIT_AUTHOR_EMAIL: identity.EMAIL,
        GIT_COMMITTER_NAME: identity.NAME,
        GIT_COMMITTER_EMAIL: identity.EMAIL,
      },
    },
  ).trim();
  const push = ['push', '--quiet', '--no-verify', `--force-with-lease=${lockRef}:`, 'origin', `${lock}:${lockRef}`];
  if (gitSucceeds(...push)) return lock;

  const existing = git('ls-remote', 'origin', lockRef).split('\t')[0];
  if (existing === lock) return lock;
  if (!existing) throw new Error('GitHub refused the release lock. Check that you can push to this repository.');
  git('fetch', '--quiet', '--no-tags', 'origin', lockRef);
  throw new Error(
    `Another release is running: ${git('log', '-1', '--format=%s', existing)}.\n` +
      `If it is no longer running, remove its lock and try again:\n  git push origin --delete ${lockRef}`,
  );
}

function releaseLock(lock) {
  const push = ['push', '--quiet', '--no-verify', `--force-with-lease=${lockRef}:${lock}`, 'origin', `:${lockRef}`];
  if (gitSucceeds(...push)) return;
  console.error(`Could not remove the release lock. Remove it with: git push origin --delete ${lockRef}`);
}

function fetchRemote() {
  git('fetch', '--quiet', '--no-tags', 'origin', '+refs/heads/main:refs/remotes/origin/main');
  const tags = new Map();
  // Annotated tags are listed twice, and the second line, with ^{}, holds the commit.
  for (const line of git('ls-remote', '--tags', 'origin').split('\n').filter(Boolean)) {
    const [commit, ref] = line.split('\t');
    tags.set(ref.replace(/^refs\/tags\//, '').replace(/\^\{\}$/, ''), commit);
  }
  return { main: git('rev-parse', 'refs/remotes/origin/main'), tags };
}

function requireCleanMain() {
  if (git('branch', '--show-current') !== 'main') throw new Error('Switch to main before releasing.');
  if (git('status', '--porcelain')) throw new Error('Commit or remove your local changes before releasing.');
}

function listReleases() {
  const output = gh([
    'api', '--paginate', 'repos/{owner}/{repo}/releases?per_page=100',
    '--jq', '.[] | select(.draft | not) | {tag: .tag_name, body} | @json',
  ]);
  return output
    .split('\n')
    .filter(Boolean)
    .map((line) => JSON.parse(line))
    .filter(({ tag }) => parseVersion(tag))
    .map(({ tag, body }) => {
      const state = sectionPattern.exec(body ?? '')?.[1];
      return { tag, body: body ?? '', channels: {}, ...(state && JSON.parse(state)) };
    })
    .sort((a, b) => compareVersions(parseVersion(b.tag), parseVersion(a.tag)));
}

async function withCheckout(commit, action) {
  const root = mkdtempSync(join(tmpdir(), 'mobile-release-'));
  try {
    git('clone', '--quiet', '--shared', '--no-checkout', repoRoot, root);
    run('git', ['checkout', '--quiet', '--detach', commit], { cwd: root });
    installDependencies(root);
    return await action(join(root, appPath));
  } finally {
    rmSync(root, { recursive: true, force: true });
  }
}

function readProfile(dir, channel, platform) {
  const name = settings.profiles[channel];
  const { buildProfile } = eas(dir, {}, 'config', '--platform', platform, '--profile', name);
  const { channel: easChannel, environment, env = {} } = buildProfile;
  if (!easChannel || !environment) {
    throw new Error(`The ${name} profile in eas.json needs both a channel and an environment.`);
  }
  return { name, easChannel, environment, env };
}

function highestBuiltRuntime(dir, channel, platform) {
  const runtimes = eas(
    dir, {}, 'build:list', '--platform', platform, '--build-profile', settings.profiles[channel], '--limit', '50',
  )
    .filter(({ status }) => !['ERRORED', 'CANCELED'].includes(status))
    .map((build) => build.runtime?.version ?? '')
    .filter((version) => /^\d+$/.test(version))
    .map(Number);
  return Math.max(0, ...runtimes);
}

function planPlatform({ dir, channel, profile, platform, releases, forceBuild, lastRuntime, testedRuntime = 0 }) {
  const released = releases.find(({ channels }) => channels[channel]?.[platform])?.channels[channel][platform];
  const { hash: fingerprint } = eas(
    dir, profile.env, 'fingerprint:generate', '--platform', platform, '--build-profile', profile.name,
  );
  if (!fingerprint) throw new Error(`EAS returned no ${platform} fingerprint.`);

  const canUpdate =
    !forceBuild && released?.fingerprint === fingerprint && released.runtime >= testedRuntime;
  if (canUpdate) {
    const { runtime, buildUrl } = released;
    return { delivery: 'update', runtime, fingerprint, buildUrl };
  }

  const highest = Object.fromEntries(
    channelNames.map((name) => [
      name,
      Math.max(
        highestBuiltRuntime(dir, name, platform),
        ...releases.map(({ channels }) => channels[name]?.[platform]?.runtime ?? 0),
      ),
    ]),
  );
  const runtime =
    testedRuntime > highest[channel] ? testedRuntime : Math.max(lastRuntime, ...Object.values(highest)) + 1;
  return { delivery: 'build', runtime, fingerprint };
}

const platformFlag = (platforms) => (platforms.length === 2 ? 'all' : platforms[0]);
const deliveryMessage = (tag, channel, commit) => `${tag} ${channel} ${commit.slice(0, 12)}`;

function findDelivered({ dir, channel, plan, commit, tag }) {
  const delivered = {};
  for (const [platform, { delivery, runtime }] of Object.entries(plan)) {
    if (delivery === 'build') {
      const build = eas(
        dir, {}, 'build:list', '--platform', platform, '--build-profile', settings.profiles[channel],
        '--git-commit-hash', commit, '--limit', '50',
      ).find(
        (candidate) =>
          !stoppedBuildStatuses.includes(candidate.status) &&
          (candidate.runtime?.version ?? String(runtime)) === String(runtime),
      );
      if (build) delivered[platform] = { buildId: build.id };
    } else {
      const { currentPage } = eas(
        dir, {}, 'update:list', '--all', '--platform', platform, '--runtime-version', String(runtime), '--limit', '50',
      );
      const update = currentPage.find(
        ({ message, platforms, runtimeVersion }) =>
          message.startsWith(`"${deliveryMessage(tag, channel, commit)}" `) &&
          platforms.split(', ').includes(platform) &&
          runtimeVersion === String(runtime),
      );
      if (update) delivered[platform] = { updateGroup: update.group };
    }
  }
  return delivered;
}

async function waitForBuild(dir, platform, id) {
  let lastStatus;
  let failures = 0;
  for (;;) {
    try {
      const build = eas(dir, {}, 'build:view', id);
      failures = 0;
      if (build.status !== lastStatus) await step(`${platformNames[platform]} build: ${build.status}`);
      lastStatus = build.status;
      if (['FINISHED', 'ERRORED', 'CANCELED'].includes(build.status)) return build;
    } catch (error) {
      failures += 1;
      if (interruption.signal.aborted || failures === 5) throw error;
    }
    await pause(pollInterval);
  }
}

const buildPage = ({ id, app }) =>
  `https://expo.dev/accounts/${app.ownerAccount.name}/projects/${app.slug}/builds/${id}`;

function requireRuntime(kind, platform, actual, expected) {
  if (actual === String(expected)) return;
  throw new Error(
    `The ${platform} ${kind} has runtime ${actual}, expected ${expected}. ` +
      `Check that the app config reads ${releaseFileName}.`,
  );
}

async function deliver({ dir, channel, profile, plan, delivered, commit, tag }) {
  const results = structuredClone(plan);
  const message = deliveryMessage(tag, channel, commit);
  const platformsFor = (delivery) =>
    Object.keys(plan).filter((platform) => plan[platform].delivery === delivery);
  const missing = (platforms) => platforms.filter((platform) => !delivered[platform]);

  for (const platform of Object.keys(delivered)) {
    await step(`${platformNames[platform]}: continuing with what an earlier run already sent to Expo`);
  }

  const buildIds = Object.fromEntries(
    platformsFor('build').map((platform) => [platform, delivered[platform]?.buildId]),
  );
  const toBuild = missing(platformsFor('build'));
  if (toBuild.length > 0) {
    await step(`Building ${toBuild.map((platform) => platformNames[platform]).join(' and ')}`);
    const builds = eas(
      dir, profile.env, 'build', '--platform', platformFlag(toBuild), '--profile', profile.name,
      '--message', message, '--no-wait',
    );
    for (const platform of toBuild) {
      const build = builds.find((candidate) => candidate.platform.toLowerCase() === platform);
      if (!build) throw new Error(`EAS did not start the ${platform} build.`);
      buildIds[platform] = build.id;
      console.log(buildPage(build));
    }
  }

  const stopped = [];
  for (const [platform, id] of Object.entries(buildIds)) {
    const build = await waitForBuild(dir, platform, id);
    if (build.status !== 'FINISHED') {
      stopped.push(`The ${platform} build ended as ${build.status}: ${buildPage(build)}`);
      continue;
    }
    requireRuntime('build', platform, build.runtime?.version, plan[platform].runtime);
    results[platform].buildUrl = buildPage(build);
  }
  if (stopped.length > 0) {
    throw new Error(
      `${stopped.join('\n')}\nRunning the same command again builds the same commit, without newer fixes from main. ` +
        'If its code is broken, see how to give up a version in the mobile release docs.',
    );
  }

  const updateGroups = Object.fromEntries(
    platformsFor('update').map((platform) => [platform, delivered[platform]?.updateGroup]),
  );
  const toUpdate = missing(platformsFor('update'));
  if (toUpdate.length > 0) {
    await step(`Publishing an update for ${toUpdate.map((platform) => platformNames[platform]).join(' and ')}`);
    const bundle = mkdtempSync(join(tmpdir(), 'mobile-update-'));
    try {
      const updates = eas(
        dir, profile.env, 'update', '--platform', platformFlag(toUpdate), '--channel', profile.easChannel,
        '--environment', profile.environment, '--message', message, '--input-dir', bundle,
      );
      for (const platform of toUpdate) {
        const update = updates.find((candidate) => candidate.platform === platform);
        requireRuntime('update', platform, update?.runtimeVersion, plan[platform].runtime);
        updateGroups[platform] = update.group;
      }
    } finally {
      rmSync(bundle, { recursive: true, force: true });
    }
  }
  for (const [platform, group] of Object.entries(updateGroups)) {
    results[platform].updateUrl = plan[platform].buildUrl.replace(/\/builds\/.*/, `/updates/${group}`);
  }
  return results;
}

function renderSection(state) {
  const rows = channelNames.flatMap((channel) =>
    Object.entries(state.channels[channel] ?? {}).map(([platform, result]) => {
      const { delivery, runtime, buildUrl, updateUrl } = result;
      const links = [updateUrl && `[Update](${updateUrl})`, `[Build](${buildUrl})`];
      const deliveryName = delivery === 'build' ? 'New build' : 'Over-the-air update';
      return `| ${channel} | ${platformNames[platform]} | ${deliveryName} | ${runtime} | ${links.filter(Boolean).join(', ')} |`;
    }),
  );
  return [
    `<!-- mobile-release:start ${JSON.stringify(state)} -->`,
    '| Channel | Platform | Delivery | Runtime | Expo |',
    '|---|---|---|---|---|',
    ...rows,
    '<!-- mobile-release:end -->',
  ].join('\n');
}

function summarize(tag, section) {
  const { GITHUB_STEP_SUMMARY } = process.env;
  if (GITHUB_STEP_SUMMARY) appendFileSync(GITHUB_STEP_SUMMARY, `## ${tag}\n\n${section}\n`);
}

function requireSameIntent(tag, command, options, intent) {
  const different = Object.entries(options).filter(([name, value]) => value !== intent[name]);
  if (different.length === 0) return;
  const unfinished = Object.entries(intent).map(([name, value]) => `--${name} ${value}`).join(' ');
  throw new Error(
    `${tag} is unfinished and was started with ${unfinished}. ` +
      `Run ${command} without other options to finish it first.`,
  );
}

function findPending(state, releases) {
  if (!state.release) return null;
  const tag = `${settings.tagPrefix}${state.version}`;
  const { plan, ...intent } = state.release;
  const existing = releases.find((release) => release.tag === tag);
  if (!existing) return { tag, plan, intent };
  if (existing.channels[intent.channel]) return null;
  throw new Error(
    `The GitHub Release ${tag} lost its hidden mobile-release comment, so nothing was sent to Expo. ` +
      'Restore it from a copy of the old notes, or see the mobile release docs.',
  );
}

function findReleaseCommit(version) {
  let releaseCommit;
  for (const commit of git('log', '--format=%H', '--', releasePath).split('\n')) {
    const state = JSON.parse(git('show', `${commit}:${releasePath}`));
    if (state.version !== version || !state.release) break;
    releaseCommit = commit;
  }
  return releaseCommit;
}

function nextVersion(state, tags, bump) {
  const versions = [state.version, ...versionPaths.map((path) => readVersion(join(repoRoot, path)))].map(
    (version) => {
      const parsed = parseVersion(`${settings.tagPrefix}${version}`);
      if (!parsed) throw new Error(`"${version}" is not a version such as 1.4.2.`);
      return parsed;
    },
  );
  const tagged = [...tags.keys()].map(parseVersion).filter(Boolean);
  return bumpVersion([...versions, ...tagged].sort(compareVersions).at(-1), bump).join('.');
}

function readVersion(file) {
  const { version } = readJson(file);
  if (!version) throw new Error(`${file} has no version. Add one, or take the file out of versionFiles.`);
  return version;
}

function latestTag(tags) {
  return [...tags.keys()]
    .filter(parseVersion)
    .sort((a, b) => compareVersions(parseVersion(a), parseVersion(b)))
    .at(-1);
}

async function commitRelease({ tag, version, intent, plan, runtimeVersion }) {
  const files = [releasePath, ...versionPaths];
  const before = git('rev-parse', 'HEAD');
  await step(`Committing ${tag} to main`);
  try {
    writeRelease(appDir, { version, runtimeVersion, release: { ...intent, plan } });
    for (const path of versionPaths) setVersion(join(repoRoot, path), version);
    git('commit', '--quiet', '--message', `chore(release): ${tag}`, '--', ...files);
  } catch (error) {
    git('restore', '--source=HEAD', '--staged', '--worktree', '--', ...files);
    throw new Error(`Could not commit ${tag}, so nothing was released. ${error.message}`);
  }

  const commit = git('rev-parse', 'HEAD');
  if (!gitSucceeds('push', '--quiet', 'origin', `${commit}:refs/heads/main`)) {
    const isOnRemote = gitSucceeds('fetch', '--quiet', '--no-tags', 'origin', 'main') &&
      git('rev-parse', 'FETCH_HEAD') === commit;
    if (!isOnRemote) {
      git('reset', '--quiet', '--keep', before);
      throw new Error(
        `GitHub refused the push to main, so nothing was released. Either main changed meanwhile, ` +
          'or a rule protects it. Run "git push" with a commit of your own to see the reason.',
      );
    }
  }
  return commit;
}

function recordRelease({ tag, commit, channel, results, previousTag }) {
  const section = renderSection({ channels: { [channel]: results } });
  summarize(tag, section);
  gh(
    [
      'release', 'create', tag, '--target', commit, '--title', tag, '--generate-notes',
      '--notes-file', '-',
      ...(previousTag ? ['--notes-start-tag', previousTag] : []),
      channel === 'preview' ? '--prerelease' : '--latest',
    ],
    section,
  );
  console.log(`Released ${tag} to ${channel}.`);
}

async function release(options) {
  requireCleanMain();
  const { main, tags } = fetchRemote();
  const head = git('rev-parse', 'HEAD');
  if (head !== main) throw new Error('Your main differs from GitHub. Run "git pull", and push your own commits.');

  const releases = listReleases();
  const state = readJson(join(appDir, releaseFileName));
  const pending = findPending(state, releases);
  if (pending) requireSameIntent(pending.tag, 'mobile:release', options, pending.intent);

  const earlierTags = new Map([...tags].filter(([tag]) => tag !== pending?.tag));
  const previousTag = latestTag(earlierTags);
  if (previousTag && !isAncestor(tags.get(previousTag), head)) {
    throw new Error(
      `${previousTag} is not part of main's history. If that tag belongs to something else, ` +
        'set another tagPrefix in mobile-release.config.json.',
    );
  }

  const intent = pending?.intent ?? { ...defaults, ...options };
  const { channel } = intent;
  const platforms = intent.platform === 'both' ? ['android', 'ios'] : [intent.platform];
  const finish = async ({ dir, commit, profile, plan, delivered, tag }) => {
    const results = await deliver({ dir, channel, profile, plan, delivered, commit, tag });
    recordRelease({ tag, commit, channel, results, previousTag });
  };

  if (pending) {
    const { tag, plan } = pending;
    const commit = findReleaseCommit(state.version);
    if (tags.has(tag) && tags.get(tag) !== commit) {
      throw new Error(`The tag ${tag} exists on another commit than its release.`);
    }
    const resume = (dir) =>
      finish({
        dir, commit, plan, tag,
        profile: readProfile(dir, channel, platforms[0]),
        delivered: findDelivered({ dir, channel, plan, commit, tag }),
      });
    await step(`Continuing ${tag} from its commit ${commit.slice(0, 12)}`);
    if (commit !== head) {
      await step('Newer commits on main are not part of it. Preparing its commit in a temporary folder');
      return withCheckout(commit, resume);
    }
    installDependencies(repoRoot);
    return resume(appDir);
  }

  await step('Installing the locked dependencies');
  installDependencies(repoRoot);
  requireCleanMain();

  const version = nextVersion(state, tags, intent.bump);
  const tag = `${settings.tagPrefix}${version}`;
  const profile = readProfile(appDir, channel, platforms[0]);
  const plan = {};
  for (const platform of platforms) {
    plan[platform] = planPlatform({
      dir: appDir, channel, profile, platform, releases,
      forceBuild: intent.delivery === 'runtime',
      lastRuntime: Number(state.runtimeVersion[platform]),
    });
    await step(`${tag} ${channel} ${platform}: ${plan[platform].delivery}, runtime ${plan[platform].runtime}`);
  }
  const runtimeVersion = { ...state.runtimeVersion, ...plannedRuntimes(plan) };
  const commit = await commitRelease({ tag, version, intent, plan, runtimeVersion });
  return finish({ dir: appDir, commit, profile, plan, delivered: {}, tag });
}

const plannedRuntimes = (plan) =>
  Object.fromEntries(Object.entries(plan).map(([platform, { runtime }]) => [platform, String(runtime)]));

async function promote(options, tag = '') {
  const version = parseVersion(tag);
  if (!version) throw new Error(`Give a tag such as ${settings.tagPrefix}1.4.0. Got "${tag}".`);

  const { main, tags } = fetchRemote();
  const commit = tags.get(tag);
  const releases = listReleases();
  const mainState = JSON.parse(git('show', `${main}:${releasePath}`));
  const pending = findPending(mainState, releases);
  const promoted = releases.find((candidate) => candidate.tag === tag);
  const tested = promoted?.channels.preview;
  if (!commit || !tested) throw new Error(`${tag} is not a finished preview release.`);
  if (promoted.channels.production) throw new Error(`${tag} is already in production.`);
  if (!isAncestor(commit, main)) throw new Error(`${tag} is not part of main's history.`);
  const platforms = Object.keys(tested);

  const newerInProduction = releases.filter(
    (other) => other.channels.production && compareVersions(parseVersion(other.tag), version) > 0,
  );
  const blocking = newerInProduction.find(({ channels }) =>
    platforms.some((platform) => channels.production[platform]),
  );
  if (blocking) {
    throw new Error(`Production already has ${blocking.tag}. To go back, roll back the update on Expo.`);
  }
  if (pending?.intent.channel === 'production') {
    throw new Error(`${pending.tag} is an unfinished production release. Finish it with mobile:release first.`);
  }

  const unfinished = promoted.promoting;
  if (unfinished) requireSameIntent(tag, 'mobile:promote', options, { delivery: unfinished.delivery });
  const delivery = unfinished?.delivery ?? options.delivery ?? defaults.delivery;

  await step(`Preparing ${tag} in a temporary folder`);
  await withCheckout(commit, async (dir) => {
    const taggedState = readJson(join(dir, releaseFileName));
    if (`${settings.tagPrefix}${taggedState.version}` !== tag) {
      throw new Error(`${releaseFileName} in ${tag} says ${taggedState.version}.`);
    }
    const channel = 'production';
    const profile = readProfile(dir, channel, platforms[0]);
    const delivered = findDelivered({ dir, channel, plan: unfinished?.plan ?? {}, commit, tag });
    const plan = {};
    for (const platform of platforms) {
      plan[platform] = delivered[platform]
        ? unfinished.plan[platform]
        : planPlatform({
            dir, channel, profile, platform, releases,
            forceBuild: delivery === 'runtime',
            lastRuntime: Number(mainState.runtimeVersion[platform]),
            testedRuntime: tested[platform].runtime,
          });
      await step(`${tag} ${channel} ${platform}: ${plan[platform].delivery}, runtime ${plan[platform].runtime}`);
    }
    writeRelease(dir, {
      ...taggedState, runtimeVersion: { ...taggedState.runtimeVersion, ...plannedRuntimes(plan) },
    });

    const saveState = (state, ...flags) => {
      const section = renderSection(state);
      gh(
        ['release', 'edit', tag, ...flags, '--notes-file', '-'],
        promoted.body.replace(sectionPattern, () => section),
      );
      return section;
    };
    // Saved before EAS starts, so that a retry finds the same plan.
    saveState({ channels: promoted.channels, promoting: { delivery, plan } });
    const production = await deliver({ dir, channel, profile, plan, delivered, commit, tag });
    const section = saveState(
      { channels: { ...promoted.channels, production } },
      '--prerelease=false',
      ...(newerInProduction.length === 0 ? ['--latest'] : []),
    );
    summarize(tag, section);
  });
  console.log(`Promoted ${tag} to production.`);
}

function parseOptions(args, names) {
  const { values, positionals } = parseArgs({
    args: args.filter((arg) => arg !== '--'),
    options: Object.fromEntries([...names, 'help'].map((name) => [name, { type: name === 'help' ? 'boolean' : 'string' }])),
    allowPositionals: true,
  });
  for (const name of names) {
    if (values[name] !== undefined && !choices[name].includes(values[name])) {
      throw new Error(`--${name} must be one of ${choices[name].join(', ')}. Got "${values[name]}".`);
    }
  }
  return { values: { ...values }, positionals };
}

async function main() {
  const [command, ...args] = process.argv.slice(2);
  const commands = {
    release: { action: release, names: Object.keys(choices), positionalCount: 0 },
    promote: { action: promote, names: ['delivery'], positionalCount: 1 },
  };
  if (!commands[command]) throw new Error(usage);
  const { action, names, positionalCount } = commands[command];
  const swallowed = names.find((name) => process.env[`npm_config_${name}`] !== undefined);
  if (swallowed) {
    throw new Error(`npm kept --${swallowed} for itself. Put -- before the options: npm run mobile:${command} -- --${swallowed} ...`);
  }
  const { values, positionals } = parseOptions(args, names);
  if (values.help) return console.log(usage);
  if (positionals.length !== positionalCount) throw new Error(usage);

  requireExpoAccount();
  const lock = acquireLock(`mobile:${command}`);
  try {
    await action(values, ...positionals);
  } finally {
    releaseLock(lock);
  }
}

try {
  await main();
} catch (error) {
  console.error(`Error: ${error.message}`);
  process.exitCode = 1;
}
