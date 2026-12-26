<?php
/**
 * Plugin Name: DevSecOps Hardening
 * Description: Reduit la surface d'attaque de WordPress (enumeration d'utilisateurs, XML-RPC, versions exposees).
 * Version: 1.0.0
 * Requires PHP: 8.1
 * License: GPL-2.0-or-later
 * Text Domain: devsecops-hardening
 *
 * @package devsecops-hardening
 */

if ( ! defined( 'ABSPATH' ) ) {
	exit;
}

/**
 * Desactive XML-RPC.
 */
add_filter( 'xmlrpc_enabled', '__return_false' );

/**
 * Retire les informations de version exposees dans le HTML et les flux.
 */
remove_action( 'wp_head', 'wp_generator' );
add_filter( 'the_generator', '__return_empty_string' );

/**
 * Masque les utilisateurs dans l'API REST pour les visiteurs non authentifies.
 *
 * @param array $endpoints Points de terminaison REST enregistres.
 * @return array
 */
function devsecops_hardening_rest_endpoints( array $endpoints ): array {
	if ( ! is_user_logged_in() ) {
		unset( $endpoints['/wp/v2/users'], $endpoints['/wp/v2/users/(?P<id>[\d]+)'] );
	}
	return $endpoints;
}
add_filter( 'rest_endpoints', 'devsecops_hardening_rest_endpoints' );

/**
 * Bloque l'enumeration par ?author=N.
 *
 * @return void
 */
function devsecops_hardening_block_author_enumeration(): void {
	if ( is_admin() || ! isset( $_GET['author'] ) ) { // phpcs:ignore WordPress.Security.NonceVerification.Recommended
		return;
	}
	status_header( 404 );
	nocache_headers();
	include get_query_template( '404' );
	exit;
}
add_action( 'template_redirect', 'devsecops_hardening_block_author_enumeration', 1 );

/**
 * Message de connexion generique (n'indique pas si l'utilisateur existe).
 *
 * @return string
 */
function devsecops_hardening_login_error(): string {
	return esc_html__( 'Identifiants invalides.', 'devsecops-hardening' );
}
add_filter( 'login_errors', 'devsecops_hardening_login_error' );
