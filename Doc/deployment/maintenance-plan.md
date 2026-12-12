# Maintenance plan: open points of issue #13

Status on 2026-12-12. Each point lists what is prepared and what the Project Coordinator decides. Nothing in this document has been applied to a site yet. Server steps need the Hostinger connector, which must be signed in again from the claude.ai connector settings, and each one runs on staging first, then on production after a backup (`CLAUDE.md` §10).

| # | Point | Prepared | Decision (proposed entry) |
|---|---|---|---|
| 1 | Production accounts | Step `prod-roles` in `lhc-steps.sh` | P-014 |
| 2 | Theme Check plugin on production | Existing step `plugin-remove` | P-014 |
| 3 | Two-factor authentication | Evaluation below | P-015 |
| 4 | Backup copy outside Hostinger | Options below | P-009 |
| 5 | WordPress 7.2 | Procedure below | none (routine update) |
| 6 | Checks only possible in hPanel | Checklist below | none (to do and report in #13) |

## 1. Production accounts

**Found on 2026-12-10 (`audit-prod`).** The four production accounts are all Administrators:

- `admin`: the shared installation account;
- `Alain Pierre`, `David Mumeme`, `YUSSE CELESTIN`.

The staging site already follows the right model: one Administrator (Salomon), the three others Editors.

**Proposal.**

1. Alain, David and Yusse become **Editors**. Editors can manage all pages, posts, media and comments, but cannot install anything, change settings or manage users.
2. Salomon keeps one Administrator account, used only for administration, with a long unique password and two-factor authentication (point 3).
3. `admin` is the most guessed login name. WordPress cannot rename a login. Two options:
   - keep `admin` with a new long password. Simplest: the login limit (D-028) already blocks guessing.
   - create a personal Administrator account for Salomon with another e-mail address, move the content of `admin` to it, then delete `admin`. Safer, but WordPress needs a different e-mail address for each account.

**Prepared step.** `prod-roles` (production only, `LHC_GO=D-031` once the decision is recorded):

- it runs only after a production backup;
- it changes the role of the three team accounts to Editor;
- it prints the user list (no e-mail addresses);
- it changes nothing else.

The `admin` option is applied by Salomon in the dashboard (Users), because it involves his own password.

## 2. Theme Check

Theme Check is a development tool (it tests a theme against the wordpress.org rules). It is active on production only and has no use there. **Proposal:** remove it with the existing step:

`env LHC_SITE=prod LHC_GO=… LHC_PLUGINS=theme-check bash lhc-steps.sh plugin-remove.3`

The theme checks keep running in GitHub on every push.

## 3. Two-factor authentication

Two-factor authentication needs a plugin, and D-006 requires an evaluation first.

**Proposed plugin: "Two Factor"** (`https://wordpress.org/plugins/two-factor/`).

- It is maintained by WordPress contributors.
- It supports the last two major WordPress versions.
- It offers:
  - codes from an authenticator app (TOTP: Google Authenticator, Microsoft Authenticator, Aegis…);
  - codes sent by e-mail;
  - single-use backup codes.
- Security keys (FIDO/WebAuthn) need a separate add-on, which is not proposed.
- Each user turns it on in their own profile. It is free, with no account or external service, so no personal data leaves the site.

**Points to check on the plugin page before installing:**

- the current version;
- the last update (it must be recent);
- compatibility with WordPress 7.x;
- the number of active installations and open support topics.

Search and fetch tools could not reach wordpress.org from this session on 2026-12-12, so these figures are not given here.

**Proposed use.**

- It is required for every Administrator. Recommended for Editors.
- Method: an authenticator app, plus backup codes stored offline.
- E-mail codes are only a fallback: the church mailbox is a shared Gmail address.
- Installation: on staging first; test login, lost-phone recovery with a backup code, and the login limit together. Then on production after a backup.
- If a phone is lost and the backup codes are also lost, an Administrator can turn 2FA off for that account. Without any Administrator, the plugin can be disabled by renaming its folder through hPanel.

**Alternatives considered.** WP 2FA and miniOrange are larger plugins with commercial upsells and more features than needed.

## 4. Backup copy outside Hostinger (P-009)

**Today.** Backups are on the same Hostinger account as the sites (`~/lhc-backups`, `~/lhc-backups-staging`), plus Hostinger's own automatic backups. If the Hostinger account itself is lost or compromised, there is no copy elsewhere.

| Option | How | Cost | Advantages | Limits |
|---|---|---|---|---|
| A. Manual download each month | Salomon downloads the newest `db.sql.gz` and `files.tar.gz` from hPanel's File Manager and keeps them on an encrypted drive or computer | Free | No new service, no credentials stored anywhere | Depends on someone remembering it; about 300 MB each time |
| B. Google Drive of the church account | Same files, uploaded by hand to a private folder of the church Google account | Free up to 15 GB | Off-site, easy | The archive contains personal data (accounts, comments): the folder must stay private. The church Gmail account needs 2FA. |
| C. Automatic copy to a storage service (for example Backblaze B2 or Amazon S3) | A small step on the server sends each new backup to a private bucket | A few cents per month | Automatic, versioned | An access key must be stored on the server (outside the site folder), and the storage service account must be protected. |

**Proposal.** Start with **A**, once a month and before every production deployment: no new service and no stored credentials. Consider **C** later if the site starts changing often.

Whatever the option, record each copy in #13. Test a restore from it at least once (procedure in `Doc/deployment/backup-and-restore.md`).

## 5. WordPress 7.2

**Situation.** WordPress 7.1.5 runs on both sites. Minor (security) updates install automatically (`WP_AUTO_UPDATE_CORE=minor`); 7.2 is a major version.

**Procedure.**

1. Staging backup, then update the core on staging, then the database.
2. Checks on staging:
   - all pages and the block editor;
   - the Site Editor (header, footer);
   - the login limit and the comment form;
   - `harden-check`, axe-core and the behaviour checks.
3. Wait about a week for the first 7.2.x fixes.
4. Production backup, the same update, the same checks, then clear the Hostinger cache.

The theme declares its minimum WordPress and PHP versions (D-015/D-017 notes); no theme change is expected. A new major version can be held back if a check fails.

## 6. Checks to do in hPanel (Salomon)

These checks need the Hostinger account, which Claude cannot reach. Report each result in #13. Do not post passwords or personal data.

- [ ] **B7: account access.** hPanel › Account › Security: two-factor authentication is on for the Hostinger account. Account sharing / access list: only the people who need it.
- [ ] **C6: database remote access.** Websites › each site › Databases › Remote MySQL: the list is empty (no remote access).
- [ ] **F4: automatic backups.** Websites › each site › Files › Backups: daily or weekly automatic backups exist for both sites. Note the date of the latest one and how long they are kept.
- [ ] **G1: alerts.** The e-mail address that receives Hostinger alerts (security, renewals, resource limits) is one that someone reads.
- [ ] **G2: malware scanner.** Websites › each site › Security › Malware scanner: result "no malware". Note the date of the last scan.
- [ ] **Renewals.** The domain `lighthousechurchbujumbura.org` and the hosting plan have automatic renewal on, and their expiry dates are noted.
