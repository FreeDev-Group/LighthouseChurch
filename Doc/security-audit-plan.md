# Security audit plan

Status: **proposed** (2026-12-10), to be approved by the Project Coordinator before any check starts. Tracked in #13.

## 1. Principles

| Environment | What is allowed | Why |
|---|---|---|
| **Staging** (`staging.lighthousechurchbujumbura.org`) | Active tests: scans, failed-login tests, role tests, plugin deactivation, configuration changes, then corrections. A staging backup is taken before the audit starts. | Same WordPress, theme and almost the same configuration; a mistake is undone by restoring the backup. |
| **Production** (`lighthousechurchbujumbura.org`) | **Read-only** checks only: HTTP requests a normal visitor could make, and read-only WP-CLI commands on the server (lists, versions, checksums). Nothing is changed. | CLAUDE.md §10 and D-011. Any intrusive test or change on production needs Salomon's explicit approval, a fresh backup and an agreed time window. |

- Corrections are made on staging first, recorded in Git, reviewed, then carried to production one change at a time, after a production backup (CLAUDE.md §10).
- No third-party scanning service or plugin is installed for the audit (D-006). Tools used: WP-CLI through the existing step script (`development/deploy/lhc-steps.sh`), `curl` and `openssl` from the server, and a browser from the Claude Code session (staging only, with the team login).
- No password, key, e-mail address or personal data is written in the report, in Git or in an issue. Findings that would help an attacker stay out of public places until fixed.
- Each finding gets a severity: **High** (exploitable now, or data at risk), **Medium** (weakens protection), **Low** (hardening, good practice).

Legend for the "Where" column: **S** = staging (active test allowed), **P** = production (read-only), **S+P** = both.

## 2. Checklist

### A. WordPress core, theme and plugins

| ID | Check | Where | How |
|---|---|---|---|
| A1 | Core version up to date, minor automatic updates on | S+P | `wp core version`, `wp core check-update`, `WP_AUTO_UPDATE_CORE` |
| A2 | Core files unmodified | S+P | `wp core verify-checksums` |
| A3 | Plugin list, versions, available updates, inactive plugins | S+P | `wp plugin list --fields=name,status,version,update_version,auto_update` |
| A4 | Every installed plugin approved under D-006 (Hostinger Tools, Hostinger Easy Onboarding, Hostinger Reach, Hostinger AI Assistant, LiteSpeed Cache, must-use plugins) | S+P | compare with `Doc/decisions.md`; for each: keep, deactivate or remove (decision by Salomon) |
| A5 | Plugin files unmodified | S+P | `wp plugin verify-checksums --all` (wordpress.org plugins only) |
| A6 | Unused themes removed or kept updated (Twenty Twenty-Three/Four/Five) | S+P | `wp theme list` |
| A7 | Custom theme: no PHP input handling, escaped output, no secrets, no external scripts | Git | review of `development/lighthouse-church/` (functions.php, patterns, assets/js) |
| A8 | Theme files on the server identical to the reviewed version | S+P | compare with `development/deploy/theme-<version>.sha256` |

### B. Accounts and access

| ID | Check | Where | How |
|---|---|---|---|
| B1 | Each account has the least role it needs; no shared account. Known point: on 2026-11-10 the four production accounts were all Administrators | S+P | `wp user list --fields=ID,user_login,roles` (no e-mail printed) |
| B2 | No account named `admin`, no unused or old account | S+P | same list, last login if available |
| B3 | Strong passwords and two-factor authentication for Administrators (2FA needs a plugin: D-006 decision) | S | policy check; test a weak password on a test account on staging |
| B4 | Login protection against password guessing (Hostinger/LiteSpeed limits, or none) | S | repeated failed logins on staging with a test account, observe blocking |
| B5 | User enumeration: `/?author=1`, `/wp-json/wp/v2/users`, login error messages | S+P | HTTP requests (read-only on production) |
| B6 | Application passwords and XML-RPC: needed or disabled | S+P | `wp option`, request to `/xmlrpc.php` |
| B7 | hPanel and Hostinger accounts: who has access, 2FA on the Hostinger account | — | checked by Salomon in hPanel (not reachable by Claude) |
| B8 | Staging HTTP login: still required on every address, password stored only in `lhc-secrets` | S | existing `check` step (401 without login) |

### C. Server and configuration

| ID | Check | Where | How |
|---|---|---|---|
| C1 | `wp-config.php`: not reachable over HTTP, permissions 400/440/600, `DISALLOW_FILE_EDIT`, `WP_DEBUG` off, unique salts | S+P | `stat`, `wp config get` (names only, never values), HTTP request |
| C2 | Files and folders permissions (no world-writable files, uploads without PHP execution) | S+P | `find -perm`, request to a test `.php` in uploads on staging only |
| C3 | Sensitive files not public: `readme.html`, `license.txt`, `.git`, `.env`, backups, `debug.log`, `.htpasswd`, `lhc-ops` folders | S+P | HTTP requests; listing of the document root |
| C4 | Directory listing disabled | S+P | HTTP requests to `wp-content/uploads/` and theme folders |
| C5 | PHP version supported, dangerous functions disabled | S+P | `php -v`, `php -i` (selected values) |
| C6 | Database: own user per site, table prefix, no remote access | S+P | `wp config get DB_NAME` (no password), hPanel remote MySQL list (Salomon) |
| C7 | Cron jobs: none left from operations | P | `hosting_cron-jobs_list` |

### D. Transport and HTTP headers

| ID | Check | Where | How |
|---|---|---|---|
| D1 | HTTPS everywhere, HTTP redirected, certificate valid and renewed | S+P | `curl -I`, `openssl s_client` |
| D2 | TLS protocols and ciphers (TLS 1.2+ only) | S+P | `openssl s_client -tls1`, `-tls1_1` |
| D3 | Security headers: HSTS, `X-Content-Type-Options`, `Referrer-Policy`, `X-Frame-Options` or CSP `frame-ancestors`, `Permissions-Policy` | S+P | `curl -I` |
| D4 | Content-Security-Policy feasibility (the theme loads no third-party script; Hostinger plugins do) | S | test a report-only policy on staging |
| D5 | Server and version disclosure (`Server`, `X-Powered-By`, generator meta) | S+P | `curl -I`, page source |

### E. Content and privacy

| ID | Check | Where | How |
|---|---|---|---|
| E1 | No personal data, credentials or payment details in pages, media or Git (D-019, CLAUDE.md §9) | S+P+Git | search of pages, Media Library titles, `git log -p` |
| E2 | Media Library: no private files, no executable uploads | S+P | `wp post list --post_type=attachment` mime types |
| E3 | Comments: open or closed, spam protection | S+P | `wp option get default_comment_status` |
| E4 | Third-party requests and cookies (fonts are self-hosted; Hostinger Reach loads `cdn-reach.hostinger.com`) | S+P | browser network list; privacy notice needed or not |
| E5 | Search engines: staging not indexed (`noindex`, HTTP login), production indexed | S+P | headers, `blog_public` |

### F. Backups and recovery

| ID | Check | Where | How |
|---|---|---|---|
| F1 | Server backups present, verified, stored outside the document root, permissions 700/600 | S+P | existing `backups-check` step |
| F2 | Copy outside Hostinger (P-009, still open) | — | decision by Salomon |
| F3 | Restore tested (staging test passed on 2026-11-10; production procedure in `Doc/deployment/backup-and-restore.md`) | S | repeat `restore-full` on staging after corrections |
| F4 | Hostinger automatic backups cover both websites | — | checked by Salomon in hPanel |

### G. Monitoring

| ID | Check | Where | How |
|---|---|---|---|
| G1 | Who receives WordPress and Hostinger alerts (updates, failed logins, malware scan in hPanel) | — | Salomon in hPanel |
| G2 | Hostinger malware scanner result | — | Salomon in hPanel › Security |
| G3 | Uptime check | — | proposal, decision by Salomon |

## 3. Order of work

1. Salomon approves this plan (and, if wanted, adds or removes checks).
2. Staging backup, then the staging audit (all S checks). A new read-only step `audit-staging` in `lhc-steps.sh` gathers the server-side facts in one run.
3. Production read-only checks (all P checks) with a read-only step `audit-prod`, after Salomon's go-ahead. Nothing is changed on production.
4. Report in `Doc/deployment/security-audit-<date>.md`: one line per check (OK, finding with severity, or not checked and why), without secrets.
5. Corrections on staging, one at a time, recorded in Git and in `Doc/decisions.md` when they need a decision (plugins, 2FA, headers).
6. Production: corrections carried over with the next reviewed deployment (theme 0.1.3 and pages), after a production backup.

## 4. Points that need Salomon (Claude cannot check them)

- hPanel access list and two-factor authentication on the Hostinger account (B7).
- Remote MySQL access list (C6), Hostinger automatic backups (F4), malware scanner (G2), alert recipients (G1).
- Decisions: Hostinger plugins (A4), 2FA plugin or not (B3), backup copy outside Hostinger (F2), uptime monitoring (G3).
