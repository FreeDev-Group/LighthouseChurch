=== LightHouse Church ===
Contributors: FreeDEV
Requires at least: 6.6
Requires PHP: 7.4
Stable tag: 0.1.6
License: GPLv2 or later
License URI: https://www.gnu.org/licenses/gpl-2.0.html

A standalone Full Site Editing block theme for LightHouse Church Bujumbura.

== Description ==

LightHouse Church is a block theme built with native WordPress blocks only.
Colors, typography, spacing and layouts are defined in theme.json and can be
changed in Appearance > Editor > Styles. Templates, template parts and
patterns can be edited in the Site Editor. No page builder or plugin is
required.

The minimum WordPress and PHP versions above are provisional until the
production hosting versions are confirmed.

== Installation ==

1. In WordPress, go to Appearance > Themes > Add New > Upload Theme.
2. Upload lighthouse-church-<version>.zip (built with development/build-theme-zip.sh).
3. Activate the theme.

== Frequently Asked Questions ==

= Where are the design settings? =

In theme.json (palette, fonts, font sizes, spacing, element and block styles)
and in styles/sections/ (section styles: night, sand, card).

== Changelog ==

= 0.1.6 =
* Privacy (inc/privacy.php, D-030): comments never approved are deleted after 30 days (daily task), and the comment form links to the privacy policy.

= 0.1.5 =
* Login limit: failed-login counters are stored as options instead of transients, so an object cache (LiteSpeed Cache on production) cannot lose them.

= 0.1.4 =
* Security hardening (inc/security.php, D-028): login attempts limited to 5 per IP address and 15 minutes, one neutral login error message, REST user list and ?author=N scans only for logged-in users, XML-RPC and application passwords off, no generator meta tag.

= 0.1.3 =
* Clearer clickable items: buttons rise with a shadow and change colour on hover and keyboard focus (navy and gold swap, outline buttons fill in), gold underline on text links, article cards react as a whole, zoom cursor on gallery pictures. Static cards no longer move.

= 0.1.2 =
* Small front-end script (assets/js/theme.js, no dependency, deferred): header shadow on scroll, reveal on scroll for sections and cards, back-to-top button. Works without JavaScript and respects reduced motion.
* Sticky header, gold underline for the current menu item, gentle hero text animation, card hover lift.

= 0.1.1 =
* Colour palette "Navy Blue, Warm Ivory, Soft Gold" (navy #142A35, navy shade #203B47, soft gold #D5AA62, warm ivory #F7F5EF, white, anthracite #30383C, with derived slate, deep gold, mist and line tones checked for WCAG 2.2 AA).
* Thin border on content cards; no hard-coded colour left in the stylesheet.

= 0.1.0 =
* Initial development version. Not released.

== Copyright ==

LightHouse Church WordPress Theme, (C) FreeDEV.
LightHouse Church is distributed under the terms of the GNU GPL v2 or later.

This theme bundles the following third-party resources:

Lora
Copyright 2011 The Lora Project Authors (https://github.com/cyrealtype/Lora-Cyrillic), with Reserved Font Name "Lora".
License: SIL Open Font License, Version 1.1 (assets/fonts/lora/OFL.txt)
Source: Fontsource package @fontsource-variable/lora 5.3.0 (Latin subset of Lora 3.008, variable weight 400-700)

Source Sans 3
© 2023 Adobe (http://www.adobe.com/), with Reserved Font Name 'Source'.
License: SIL Open Font License, Version 1.1 (assets/fonts/source-sans-3/OFL.txt)
Source: Fontsource package @fontsource-variable/source-sans-3 5.3.1 (Latin subset of Source Sans 3 3.052, variable weight 200-900)

Lighthouse mark (assets/images/lighthouse-mark.svg)
Original artwork created for this theme. License: GPLv2 or later.
