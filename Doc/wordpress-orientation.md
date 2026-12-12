# WordPress orientation for mentees

A short, practical introduction to WordPress as it is used on the LightHouse Church website (issue #5). Read it once, then do the exercise in §3 on the **staging** site.

- **Practice site (staging):** `https://staging.lighthousechurchbujumbura.org/`. It is protected by a team login that Salomon gives you, and each mentee has a personal **Editor** account. Everything there can be changed and restored.
- **Live site (production):** `https://lighthousechurchbujumbura.org/`. **Never practise on it.** Changes reach it only after review and a backup (`CLAUDE.md` §10).

## 1. Main concepts

| Concept | What it is | On our site |
|---|---|---|
| **Dashboard** | The admin area at `/wp-admin/`. The left menu leads to everything below. | Editors see Posts, Media, Pages and Comments; Administrators also see Appearance, Plugins, Users and Settings. |
| **Pages** | Fixed content that does not depend on a date. | The nine menu pages (Accueil … Contact), plus Mentions légales and Politique de confidentialité. The source of each page is kept in Git in `Doc/content/pages/`. |
| **Posts** | Dated articles, sorted by category and shown in lists. | Actualités shows every post. The Ressources and Événements pages list the posts of their categories (`ressources`, `evenements`). |
| **Media Library** | All uploaded images and files. | Photos are free-licence illustrations. Their source and licence are in each image's description and in `Doc/content/media/credits.tsv`. Always fill in the **alternative text**. |
| **Menus** | The navigation links. In a block theme they are *Navigation* blocks, edited in Appearance › Editor › Navigation. | "Menu principal" holds 8 links (D-018); "Donner" is a button in the header (D-022). Changing the menu needs the coordinator's approval. |
| **Themes** | The design: layout, colours, fonts. | Our own block theme **LightHouse Church** (`development/lighthouse-church/`). Colours and fonts live in `theme.json` (D-026); do not change them in the Site Editor without approval. |
| **Plugins** | Extensions that add features. | No plugin may be installed without an evaluation and approval (D-006). |
| **Users and roles** | Each person has their own account. A role sets what the account may do: Subscriber < Contributor < Author < **Editor** < **Administrator**. | Mentees are Editors. Never share an account, and never share or write down a password in GitHub. |
| **Block Editor** | The editor for pages and posts. Each paragraph, heading, image or button is a *block*. Add one with **+** or by typing `/` (e.g. `/image`). | Use the theme's patterns (inserter › Patterns › "LightHouse: …") rather than building sections from scratch. |
| **Site Editor** | Appearance › Editor. It edits templates, the header and footer, and global styles. | Reserved for the coordinator: a change there affects every page. |

### Responsive design (mobile, tablet, desktop)

- The theme adapts layouts automatically. Columns stack on mobile, and the menu becomes a "hamburger" button under 1,200 px.
- Before saving, preview at three sizes: in the editor, use the **Preview** button and choose Desktop / Tablet / Mobile. Then check the real page on your phone.
- Keep text short in buttons and headings. Do not force widths or font sizes in pixels.
- Every image needs a meaningful alternative text. Do not put text inside images.

### Basic security practices

- Use a long, unique password and log out on shared computers.
- Do not install plugins or themes, and do not edit code in WordPress: theme code lives in Git (`CLAUDE.md` §7).
- Never publish unverified information. Mark it `[À CONFIRMER]` in your draft and ask the content referent (Yusse): address, phone numbers, names, times, payment details and doctrinal texts are never invented (`CLAUDE.md` §8).
- Comments wait for moderation. Approve only real messages; spam is deleted automatically after 30 days (D-030).
- After 5 failed logins, an address is blocked for 15 minutes (D-028). Wait, or ask the coordinator.

## 2. Our way of working

1. Take a task (GitHub issue) assigned to you. Only one person edits a page at a time.
2. Work on **staging**. Save as **draft** or use **Preview** until the content referent has validated the text and images.
3. Tell the coordinator in the issue when it is ready. He copies the validated page into Git, reviews it and deploys it to production after a backup.

## 3. Practical exercise (on staging, about one hour)

Do every step on staging with your Editor account, then delete your test page.

1. **Create a test page:** Pages › Add New. Title "Test – *your first name*". Keep it as a draft.
2. **Headings and paragraphs:** add one heading level 2 ("Notre semaine"), two short paragraphs, and one heading level 3 with a list of three items. Check the heading order: H2 before H3, never skip a level.
3. **Add an image:** insert an Image block and choose a photo from the Media Library (do not upload new photos). Write an alternative text that describes the picture in French, e.g. « Une Bible ouverte sur une table ».
4. **Add a link:** select a word in a paragraph and add a link to the Contact page (`/contact/`). The link text must say where it goes, e.g. « écrivez-nous », not « cliquez ici ».
5. **Create a simple menu:** Editors cannot create site menus (Navigation menus need the Administrator role), so build an in-page menu instead: add a **List** block with three links, to Accueil (`/`), Galerie (`/galerie/`) and Contact (`/contact/`), or a **Buttons** block with the same three links. Then watch the coordinator show how "Menu principal" is edited in Appearance › Editor › Navigation.
6. **Preview on different screen sizes:** use Preview › Desktop / Tablet / Mobile, then open the preview link on your phone. Check that nothing overflows and the image is readable.
7. **Clean up:** move your test page to the trash.

**Done when** you can do steps 1–6 without help, and you can explain the difference between a page and a post, and between an Editor and an Administrator.
