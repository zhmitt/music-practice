# Dependency Audit Policy and Triage

`npm audit --omit=dev` runs in CI as a report-only check. Every live finding
still requires an owner, an exposure decision, remediation and a review date.
The separate parity check blocks stale, missing or changed advisory inventory.
Audit transport/registry failures are not evidence of zero vulnerabilities.

Current snapshot: 2026-12-28, three affected package entries (one high, two low).
Owner for all entries: ToneTrainer maintainers. Next review: 2027-01-11.
The production-only registry audit matched every documented advisory, severity
and dependency path. The current source still uses the static adapter with
prerendering and no server runtime, enhanced actions, remote functions or
untrusted header and cookie handling. The build-only Tauri smoke uses those
same sources and configuration.

## Remediation and remaining exposure

The December 9 lockfile update moved SvelteKit 2.55.0 to 2.70.4, Svelte 5.55.1 to 5.60.2,
Vite 7.3.1 to 7.3.8 and adapter-static 3.0.10 to 3.0.11. Compatible transitive
updates also fix the reported devalue, esbuild, nanoid, PostCSS, source-map-js
and developer-tool vulnerabilities, including cross-spawn. The full audit after that update
contained four entries (one high, three low): the three below plus the unused
development `@sveltejs/adapter-auto` through its SvelteKit dependency. There is
no remaining critical or moderate entry in either actual audit snapshot.

| Package | Severity | Exposure assessment | Remediation |
| --- | ---: | --- | --- |
| `@sveltejs/kit` | High | The remaining four direct advisories require enhanced form actions, untrusted prerender headers, or experimental remote functions; the concrete absent prerequisites are reviewed below. The packaged application uses static assets and IPC, with no SvelteKit network server. | Keep these surfaces absent. Review SvelteKit 3 migration (including Vite 8, TypeScript 6 and adapter/plugin peer changes) by 2027-01-11; qualify it before enabling any affected surface. |
| `cookie` | Low | Transitive via SvelteKit. The affected serialization requires attacker-controlled cookie name/path/domain. There are no server routes, cookie calls or network-server runtime in this application. | Resolve with the supported SvelteKit migration by the next review; avoid an untested override outside Kit's declared `^0.6.0` range. |
| `@sveltejs/adapter-static` | Low | Its direct prerender-route advisory is fixed in 3.0.11. The remaining entry is inherited from SvelteKit, with the same absent application prerequisites. | Keep 3.0.11 or later; resolve inherited SvelteKit findings through the reviewed framework migration. |

Actual dependency paths are `@sveltejs/adapter-static -> @sveltejs/kit -> cookie`
and the direct development SvelteKit dependency. These are finite exposure
acceptances for the current static architecture, not statements that these
versions are generally safe or that all development servers are harmless.

The registry metadata for Kit 3.1.1 requires Vite 8, TypeScript 6 and
`@sveltejs/vite-plugin-svelte` 7. The current Vite 7 and plugin 6 stack needs
a coordinated migration and verification before bumping Kit.

Reviewed authoritative prerequisites against current source on 2026-12-28:

- [GHSA-pfhg-q3qv-9q6r](https://github.com/advisories/GHSA-pfhg-q3qv-9q6r)
  needs enhanced form actions and an accepted `//` action path. There is no
  `$app/forms`, `use:enhance`, server action or catch-all route in `frontend/src`.
- [GHSA-27mw-82g8-phjj](https://github.com/advisories/GHSA-27mw-82g8-phjj)
  needs untrusted `cache-control` passed to `setHeaders` during prerendering.
  The source has no `setHeaders`, server-load or network-fetch path.
- [GHSA-3r8g-jcqq-3p5j](https://github.com/advisories/GHSA-3r8g-jcqq-3p5j)
  and [GHSA-6cf5-gc4q-fm3x](https://github.com/advisories/GHSA-6cf5-gc4q-fm3x)
  require experimental remote functions; the latter also requires private
  `query.batch`. No experimental flag, `$app/server` import or `.remote` module
  exists. Both fixes require Kit 3.1.1 or later.
- [GHSA-pxg6-pf52-xh8x](https://github.com/advisories/GHSA-pxg6-pf52-xh8x)
  requires untrusted cookie fields. No such application boundary exists; the
  upstream fixed version is 0.7.0.

The binding is the current source/configuration: `frontend/svelte.config.js`
uses adapter-static with `index.html` fallback; `src/routes/+layout.ts` sets
`ssr=false` and `prerender=true`; routes contain only UI pages; the Tauri
configuration consumes `../build` and retains self-only script and IPC-only
connect CSP. The canonical frontend verification builds these static assets,
checks routes/contracts and exercises the existing tests. No packaged native
runtime or deployed acceptance is inferred from a local web build.

A finding becomes blocking if an affected path is exposed, the review date
expires, or a safe supported upgrade is verified. Any server/remote-function,
untrusted-header or enhanced-action introduction needs a fresh exposure review
before use. The audit checker, severity handling, CI requirements and negative
assertions remain unchanged; the self-test now injects its extra advisory into
an actually present package instead of the remediated Vite entry.

<!-- audit-inventory:start -->

```json
{
  "@sveltejs/adapter-static": {
    "advisories": [
      "via:@sveltejs/kit"
    ],
    "paths": [
      "node_modules/@sveltejs/adapter-static"
    ],
    "severity": "low"
  },
  "@sveltejs/kit": {
    "advisories": [
      "https://github.com/advisories/GHSA-27mw-82g8-phjj",
      "https://github.com/advisories/GHSA-3r8g-jcqq-3p5j",
      "https://github.com/advisories/GHSA-6cf5-gc4q-fm3x",
      "https://github.com/advisories/GHSA-pfhg-q3qv-9q6r",
      "via:cookie"
    ],
    "paths": [
      "node_modules/@sveltejs/kit"
    ],
    "severity": "high"
  },
  "cookie": {
    "advisories": [
      "https://github.com/advisories/GHSA-pxg6-pf52-xh8x"
    ],
    "paths": [
      "node_modules/cookie"
    ],
    "severity": "low"
  }
}
```

<!-- audit-inventory:end -->
