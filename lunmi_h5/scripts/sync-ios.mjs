import { spawn } from 'node:child_process'
import { mkdir, rm } from 'node:fs/promises'
import path from 'node:path'
import { fileURLToPath } from 'node:url'
import { directory_fingerprint, registration_directory, source_fingerprint } from './ios-sync-lib.mjs'
import { PACKAGE_NAME, check_package, package_web_bundle, read_package_key } from './lunimcenter-package.mjs'
import { native_info_state, synchronize_native_info } from './ios-native-info.mjs'

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..')
const ios_root = path.resolve(root, '../LunmiBrafer/LunmiBrafer')
const destination = path.join(ios_root, PACKAGE_NAME)
const output = path.join(root, 'dist/build/h5')
const registration_source = path.resolve(root, '..', registration_directory)
const registration_archive_name = registration_directory + '.bundledata'
const registration_destination = path.join(ios_root, 'Lumni_ii', registration_archive_name)
const registration_excluded = ['NATIVE_INTEGRATION.md']
const checking = process.argv.includes('--check')
const force = process.argv.includes('--force')
const separator = process.argv.indexOf('--')
const build_args = separator >= 0 ? process.argv.slice(separator + 1) : ['build']

const run_build = () => new Promise((resolve, reject) => {
  const child = spawn(process.execPath, [path.join(root, 'scripts/run-uni.cjs'), ...build_args], {
    cwd: root, stdio: 'inherit', env: { ...process.env, LUNMI_SKIP_IOS_SYNC: '1' }
  })
  child.on('error', reject)
  child.on('exit', (code) => code === 0 ? resolve() : reject(new Error('H5 build failed; the previous iOS bundle was preserved.')))
  const forward = (signal) => child.kill(signal)
  const on_interrupt = () => forward('SIGINT')
  const on_terminate = () => forward('SIGTERM')
  process.once('SIGINT', on_interrupt)
  process.once('SIGTERM', on_terminate)
  child.once('exit', () => { process.removeListener('SIGINT', on_interrupt); process.removeListener('SIGTERM', on_terminate) })
})

const acquire_lock = async (lock) => {
  const started = Date.now()
  let reported = false
  while (true) {
    try { await mkdir(lock); return } catch (error) {
      if (error.code !== 'EEXIST') throw error
      if (Date.now() - started > 120000) throw new Error('iOS sync lock timed out. Remove .web-sync-lock only after confirming no sync process remains.')
      if (!reported) { console.log('Waiting for the current iOS synchronization to finish...'); reported = true }
      await new Promise((resolve) => setTimeout(resolve, 300))
    }
  }
}

const main = async () => {
  const lock = path.join(ios_root, '.web-sync-lock')
  if (!checking) await acquire_lock(lock)
  try {
    const [fingerprint, registration, key, native_info] = await Promise.all([
      source_fingerprint(root), directory_fingerprint(registration_source, registration_excluded),
      read_package_key(ios_root), native_info_state(ios_root)
    ])
    const main_package = { destination, key, source_sha256: fingerprint }
    const registration_package = {
      source: registration_source, destination: registration_destination, key,
      archive_name: registration_archive_name, source_sha256: registration.sha256,
      content_sha256: registration.sha256, excluded_root_entries: registration_excluded
    }
    const current = await check_package(main_package)
    const current_registration = await check_package(registration_package)
    if (checking) {
      if (!current) throw new Error(PACKAGE_NAME + ' is stale. Run pnpm sync:ios in lunmi_h5.')
      if (!current_registration) throw new Error(registration_archive_name + ' is stale. Run pnpm sync:ios in lunmi_h5.')
      if (!native_info.current) throw new Error('iOS API transport configuration is stale. Run pnpm sync:ios in lunmi_h5.')
      console.log(PACKAGE_NAME + ' matches H5 source and decrypted content (' + current.fileCount + ' files).')
      console.log(registration_archive_name + ' matches H5 source and decrypted content (' + current_registration.fileCount + ' files).')
      console.log('Native Info.plist matches the Swift API configuration.')
      return
    }
    if (!current || force) {
      await run_build()
      if (await source_fingerprint(root) !== fingerprint) throw new Error('H5 source changed during the build. Run sync again.')
      if (!(await read_package_key(ios_root)).equals(key)) throw new Error('Packaging key changed during the build. Run sync again.')
      const result = await package_web_bundle({ source: output, ...main_package })
      console.log('Synchronized ' + result.fileCount + ' H5 files into ' + result.archiveName + '.')
      // 主业务包通过校验后，再清理旧版生成的明文副本。
      await rm(path.join(ios_root, 'Web'), { recursive: true, force: true })
      await rm(path.join(ios_root, 'WebBundleManifest.json'), { force: true })
      await rm(path.join(ios_root, 'lunimcenter'), { recursive: true, force: true })
    }
    if (!current_registration) {
      const result = await package_web_bundle(registration_package)
      console.log('Synchronized ' + result.fileCount + ' H5 files into ' + result.archiveName + '.')
    }
    const [latest, latest_registration, latest_key] = await Promise.all([
      source_fingerprint(root), directory_fingerprint(registration_source, registration_excluded), read_package_key(ios_root)
    ])
    if (latest !== fingerprint || latest_registration.sha256 !== registration.sha256 || !latest_key.equals(key)) {
      throw new Error('H5 source or packaging key changed during synchronization. Run sync again.')
    }
    await synchronize_native_info(ios_root)
    if (current && !force && current_registration) console.log('Both LunmiBrafer encrypted H5 packages are current.')
  } finally {
    if (!checking) await rm(lock, { recursive: true, force: true })
  }
}

main().catch((error) => { console.error(error.message); process.exitCode = 1 })
