<?php
/**
 * Small security hardening, kept in the theme because no plugin is approved for it (D-006, D-028).
 *
 * - Login throttling: after 5 failed logins from one IP address, further attempts are refused for 15 minutes,
 *   even with the right password (wp-login.php and every other path that uses wp_authenticate()).
 * - One neutral message for a wrong user name, e-mail address or password (no hint that an account exists).
 * - User list of the REST API and author archives by ID (?author=N) only for logged-in users.
 * - XML-RPC and application passwords off (nothing uses them); generator meta tag removed.
 *
 * Counters are stored as options (not autoloaded) keyed by a hash of the IP address, with their expiry time;
 * nothing else is recorded. Options rather than transients: an object cache (LiteSpeed Cache on production) can keep
 * transients out of the database and lose them between requests.
 *
 * @package LightHouse_Church
 */

if ( ! defined( 'ABSPATH' ) ) {
	exit;
}

const LIGHTHOUSE_CHURCH_LOGIN_MAX_FAILURES = 5;
const LIGHTHOUSE_CHURCH_LOGIN_LOCK_MINUTES = 15;

/**
 * Option name for the client's IP address. REMOTE_ADDR only: forwarded headers can be forged (behind the
 * Hostinger CDN, REMOTE_ADDR is the visitor's address; checked on 2026-12-10).
 */
function lighthouse_church_login_key() {
	$ip = isset( $_SERVER['REMOTE_ADDR'] ) ? sanitize_text_field( wp_unslash( $_SERVER['REMOTE_ADDR'] ) ) : 'unknown';
	return 'lhc_login_' . md5( $ip );
}

/**
 * Number of recent failed logins from the client's IP address (0 once the lock period is over).
 */
function lighthouse_church_login_failures() {
	$data = get_option( lighthouse_church_login_key() );
	return ( is_array( $data ) && isset( $data['n'], $data['until'] ) && $data['until'] > time() ) ? (int) $data['n'] : 0;
}

/**
 * Refuses the attempt while the IP address is locked, and replaces the errors that reveal whether
 * an account exists by one neutral message. Runs after WordPress's own checks (priority 20).
 *
 * @param WP_User|WP_Error|null $user     Result so far.
 * @param string                $username Submitted user name or e-mail address.
 * @return WP_User|WP_Error|null
 */
function lighthouse_church_authenticate( $user, $username ) {
	if ( '' === (string) $username ) {
		return $user;
	}
	if ( lighthouse_church_login_failures() >= LIGHTHOUSE_CHURCH_LOGIN_MAX_FAILURES ) {
		return new WP_Error(
			'lighthouse_church_locked',
			sprintf(
				/* translators: %d: number of minutes */
				__( '<strong>Erreur :</strong> trop de tentatives de connexion. Veuillez réessayer dans %d minutes.', 'lighthouse-church' ),
				LIGHTHOUSE_CHURCH_LOGIN_LOCK_MINUTES
			)
		);
	}
	if ( is_wp_error( $user ) && array_intersect( $user->get_error_codes(), array( 'invalid_username', 'invalid_email', 'incorrect_password' ) ) ) {
		return new WP_Error(
			'lighthouse_church_invalid',
			__( '<strong>Erreur :</strong> identifiant ou mot de passe incorrect.', 'lighthouse-church' )
		);
	}
	return $user;
}
add_filter( 'authenticate', 'lighthouse_church_authenticate', 99, 2 );

/**
 * Counts a failed login for the client's IP address (the lock lasts 15 minutes after the last failure), and
 * now and then removes the expired counters of other addresses.
 */
function lighthouse_church_login_failed() {
	global $wpdb;
	update_option(
		lighthouse_church_login_key(),
		array(
			'n'     => lighthouse_church_login_failures() + 1,
			'until' => time() + LIGHTHOUSE_CHURCH_LOGIN_LOCK_MINUTES * MINUTE_IN_SECONDS,
		),
		false
	);
	if ( 1 === wp_rand( 1, 20 ) ) {
		$names = $wpdb->get_col( $wpdb->prepare( "SELECT option_name FROM $wpdb->options WHERE option_name LIKE %s", $wpdb->esc_like( 'lhc_login_' ) . '%' ) ); // phpcs:ignore WordPress.DB.DirectDatabaseQuery
		foreach ( $names as $name ) {
			$data = get_option( $name );
			if ( ! is_array( $data ) || empty( $data['until'] ) || $data['until'] <= time() ) {
				delete_option( $name );
			}
		}
	}
}
add_action( 'wp_login_failed', 'lighthouse_church_login_failed' );

/**
 * Clears the counter after a successful login.
 */
function lighthouse_church_login_succeeded() {
	delete_option( lighthouse_church_login_key() );
}
add_action( 'wp_login', 'lighthouse_church_login_succeeded' );

/**
 * REST API user endpoints only for logged-in users (the block editor still uses them).
 *
 * @param array $endpoints Registered REST routes.
 * @return array
 */
function lighthouse_church_rest_endpoints( $endpoints ) {
	if ( ! is_user_logged_in() ) {
		foreach ( array_keys( $endpoints ) as $route ) {
			if ( str_starts_with( $route, '/wp/v2/users' ) ) {
				unset( $endpoints[ $route ] );
			}
		}
	}
	return $endpoints;
}
add_filter( 'rest_endpoints', 'lighthouse_church_rest_endpoints' );

/**
 * ?author=N reveals user names through the redirect to /author/<name>/: send visitors to the home page instead.
 */
function lighthouse_church_block_author_scan() {
	if ( ! is_user_logged_in() && isset( $_GET['author'] ) && ! is_admin() ) { // phpcs:ignore WordPress.Security.NonceVerification.Recommended -- read-only redirect.
		wp_safe_redirect( home_url( '/' ), 301 );
		exit;
	}
}
add_action( 'template_redirect', 'lighthouse_church_block_author_scan', 1 );

add_filter( 'xmlrpc_enabled', '__return_false' );
add_filter( 'wp_is_application_passwords_available', '__return_false' );
remove_action( 'wp_head', 'wp_generator' );
add_filter( 'the_generator', '__return_empty_string' );
