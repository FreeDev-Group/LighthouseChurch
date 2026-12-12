/**
 * LightHouse Church: small front-end enhancements (no dependencies).
 *
 * - Header: adds a shadow once the page is scrolled (the header itself is sticky in theme.css).
 * - Reveal: sections and cards below the fold fade in when they come into view.
 * - Back to top: a button appears after scrolling down.
 *
 * Progressive enhancement: without JavaScript every element stays visible. Animations are skipped when the
 * visitor asks for reduced motion.
 *
 * @package LightHouse_Church
 */
( function () {
	'use strict';

	var doc = document.documentElement;
	var reduceMotion = window.matchMedia && window.matchMedia( '(prefers-reduced-motion: reduce)' ).matches;
	var header = document.querySelector( 'header.wp-block-template-part' );

	/* Header shadow and back-to-top visibility, updated once per frame. */
	var backToTop = null;
	var ticking = false;
	function onScroll() {
		if ( ticking ) {
			return;
		}
		ticking = true;
		window.requestAnimationFrame( function () {
			var y = window.scrollY || doc.scrollTop;
			if ( header ) {
				header.classList.toggle( 'is-scrolled', y > 8 );
			}
			if ( backToTop ) {
				backToTop.classList.toggle( 'is-visible', y > 600 );
			}
			ticking = false;
		} );
	}

	/* Back-to-top button. */
	function addBackToTop() {
		backToTop = document.createElement( 'button' );
		backToTop.type = 'button';
		backToTop.className = 'lhc-back-to-top';
		backToTop.setAttribute( 'aria-label', 'Revenir en haut de la page' );
		backToTop.innerHTML = '<svg viewBox="0 0 24 24" width="22" height="22" aria-hidden="true" focusable="false"><path d="M12 5l-7 7 1.4 1.4L11 8.8V20h2V8.8l4.6 4.6L19 12z" fill="currentColor"/></svg>';
		backToTop.addEventListener( 'click', function () {
			window.scrollTo( { top: 0, behavior: reduceMotion ? 'auto' : 'smooth' } );
			var skip = document.querySelector( '.skip-link' ) || document.querySelector( 'header a' );
			if ( skip ) {
				skip.focus( { preventScroll: true } );
			}
		} );
		document.body.appendChild( backToTop );
	}

	/* Reveal on scroll: only elements that start below the fold, so nothing visible ever flickers. */
	function setUpReveal() {
		if ( reduceMotion || ! ( 'IntersectionObserver' in window ) ) {
			return;
		}
		var selector = [
			'main .wp-block-group.alignfull:not(.wp-block-cover) > .wp-block-heading',
			'main .wp-block-group.alignfull:not(.wp-block-cover) > p',
			'main .wp-block-group.alignfull > .wp-block-columns > .wp-block-column',
			'main .wp-block-group.alignfull > .wp-block-quote',
			'main .wp-block-query .wp-block-post',
			'main .wp-block-latest-posts > li'
		].join( ',' );
		var fold = window.innerHeight;
		var items = Array.prototype.filter.call( document.querySelectorAll( selector ), function ( el ) {
			return el.getBoundingClientRect().top > fold;
		} );
		if ( ! items.length ) {
			return;
		}
		var observer = new IntersectionObserver( function ( entries ) {
			entries.forEach( function ( entry ) {
				if ( entry.isIntersecting ) {
					entry.target.classList.add( 'is-revealed' );
					observer.unobserve( entry.target );
				}
			} );
		}, { rootMargin: '0px 0px -8% 0px', threshold: 0.08 } );
		items.forEach( function ( el ) {
			var siblings = el.parentElement ? Array.prototype.indexOf.call( el.parentElement.children, el ) : 0;
			el.style.setProperty( '--lhc-reveal-delay', Math.min( siblings, 3 ) * 90 + 'ms' );
			el.classList.add( 'lhc-reveal' );
			observer.observe( el );
		} );
	}

	function init() {
		doc.classList.add( 'lhc-js' );
		addBackToTop();
		setUpReveal();
		window.addEventListener( 'scroll', onScroll, { passive: true } );
		onScroll();
	}

	if ( document.readyState === 'loading' ) {
		document.addEventListener( 'DOMContentLoaded', init );
	} else {
		init();
	}
}() );
